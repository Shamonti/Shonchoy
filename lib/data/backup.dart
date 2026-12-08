import 'dart:async';
import 'dart:convert';

import 'package:extension_google_sign_in_as_googleapis_auth/extension_google_sign_in_as_googleapis_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:shared_preferences/shared_preferences.dart';

import '../state.dart';

/// Backs up the whole database as one JSON file in the user's hidden Google Drive app folder.
/// Local data is never deleted because of a backup error; failures just set [failed].
class Backup extends ChangeNotifier {
  Backup(this._prefs);
  final SharedPreferences _prefs;

  static const _scopes = [drive.DriveApi.driveAppdataScope];
  static const _fileName = 'shonchoy_backup.json';
  static const _serverClientId = String.fromEnvironment('GOOGLE_SERVER_CLIENT_ID');
  final _google = GoogleSignIn.instance;

  GoogleSignInAccount? _user;
  bool _ready = false;
  bool failed = false;
  bool busy = false;
  Timer? _debounce;
  Future<bool>? _uploading;
  String? _fileId;

  String? get email => _user?.email;
  DateTime? get last => DateTime.tryParse(_prefs.getString('lastBackup') ?? '');

  /// Show the first-launch sign-in page: not connected and the user hasn't chosen "Later".
  bool get askSignIn => _ready && _user == null && !(_prefs.getBool('signInSkipped') ?? false);

  /// Called once at launch: silent sign-in, then auto-restore if this is a fresh install.
  Future<void> start() async {
    try {
      await _google.initialize(serverClientId: _serverClientId.isEmpty ? null : _serverClientId);
      _user = await _google.attemptLightweightAuthentication();
    } catch (e) {
      debugPrint('Google silent sign-in failed: $e');
    }
    _ready = true;
    notifyListeners();
    if (_user != null && await repo.isEmpty()) await restore();
  }

  /// Interactive sign-in from the first-launch page or Settings.
  Future<void> signIn() async {
    try {
      _user = await _google.authenticate(scopeHint: _scopes);
      await _user!.authorizationClient.authorizeScopes(_scopes); // consent UI if needed
    } on GoogleSignInException catch (e) {
      debugPrint('Google sign-in: $e');
      _user = null;
      failed = e.code != GoogleSignInExceptionCode.canceled;
    }
    notifyListeners();
    if (_user == null) return;
    // New phone / reinstall: bring data back. Otherwise push what's on the phone.
    if (await repo.isEmpty()) {
      await restore();
    } else {
      await upload();
    }
  }

  Future<void> skip() async {
    await _prefs.setBool('signInSkipped', true);
    notifyListeners();
  }

  /// Called after every data change; uploads once edits pause for 5 seconds.
  void schedule() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(seconds: 5), upload);
  }

  /// App going to background: upload now if a change is still waiting.
  Future<void> flush() async {
    if (_debounce?.isActive ?? false) {
      _debounce!.cancel();
      await upload();
    }
  }

  /// Uploads now. Concurrent calls share one upload so the file is never created twice.
  Future<bool> upload() => _uploading ??= _upload().whenComplete(() => _uploading = null);

  Future<bool> _upload() async {
    if (_user == null) return false;
    _setBusy(true);
    try {
      final api = await _api();
      final bytes = utf8.encode(jsonEncode(await repo.exportData()));
      final media = drive.Media(Stream.value(bytes), bytes.length, contentType: 'application/json');
      final id = await _findFile(api);
      if (id == null) {
        _fileId = (await api.files.create(
          drive.File(name: _fileName, parents: ['appDataFolder']),
          uploadMedia: media,
        )).id;
      } else {
        await api.files.update(drive.File(), id, uploadMedia: media);
      }
      await _prefs.setString('lastBackup', DateTime.now().toIso8601String());
      failed = false;
      return true;
    } catch (e) {
      debugPrint('Backup upload failed: $e');
      failed = true;
      _fileId = null; // re-look it up next time, in case the file was removed
      return false;
    } finally {
      _setBusy(false);
    }
  }

  /// Replaces local data with the Drive backup. Returns null if there is no backup, false on error.
  Future<bool?> restore() async {
    if (_user == null) return false;
    _setBusy(true);
    try {
      final api = await _api();
      final id = await _findFile(api);
      if (id == null) return null;
      final media = await api.files.get(id, downloadOptions: drive.DownloadOptions.fullMedia) as drive.Media;
      final bytes = await media.stream.expand((chunk) => chunk).toList();
      await repo.importData(jsonDecode(utf8.decode(bytes)) as Map<String, Object?>);
      return true;
    } catch (e) {
      debugPrint('Backup restore failed: $e');
      return false;
    } finally {
      _setBusy(false);
    }
  }

  Future<drive.DriveApi> _api() async {
    final auth =
        await _user!.authorizationClient.authorizationForScopes(_scopes) ??
        (throw StateError('Drive access not granted'));
    return drive.DriveApi(auth.authClient(scopes: _scopes));
  }

  Future<String?> _findFile(drive.DriveApi api) async {
    if (_fileId != null) return _fileId;
    final list = await api.files.list(spaces: 'appDataFolder', q: "name = '$_fileName'", $fields: 'files(id)');
    return _fileId = list.files?.firstOrNull?.id;
  }

  void _setBusy(bool v) {
    busy = v;
    notifyListeners();
  }
}
