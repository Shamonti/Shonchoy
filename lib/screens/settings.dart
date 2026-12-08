import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n.dart';
import '../state.dart';
import '../ui.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _setLang(String l) async {
    lang.value = l;
    await (await SharedPreferences.getInstance()).setString('lang', l);
  }

  Future<void> _restore(BuildContext context) async {
    if (!await confirm(context, t('restoreConfirm'))) return;
    final ok = await backup.restore(ask: true);
    if (context.mounted)
      toast(
        context,
        t(
          ok == null
              ? 'noBackup'
              : ok
              ? 'restored'
              : 'error',
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(t('settings'))),
      body: ListenableBuilder(
        listenable: Listenable.merge([backup, lang]),
        builder: (context, _) {
          final last = backup.last;
          final warn = backup.failed || last == null;
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(t('language'), style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 12),
                    SegmentedButton<String>(
                      style: SegmentedButton.styleFrom(
                        minimumSize: const Size(0, 56),
                        textStyle: const TextStyle(fontSize: 18),
                      ),
                      segments: const [
                        ButtonSegment(value: 'bn', label: Text('বাংলা')),
                        ButtonSegment(value: 'en', label: Text('English')),
                      ],
                      selected: {lang.value},
                      onSelectionChanged: (s) => _setLang(s.first),
                    ),
                  ],
                ),
              ),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(t('google'), style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 8),
                    if (backup.email == null) ...[
                      if (backup.failed) Text(t('signInFailed'), style: const TextStyle(color: kOut, fontWeight: FontWeight.bold)),
                      FilledButton.icon(
                        icon: const Icon(Icons.login),
                        label: Text(t('signIn')),
                        onPressed: backup.busy ? null : backup.signIn,
                      ),
                    ] else ...[
                      Text('${t('signedInAs')} ${backup.email}'),
                      const SizedBox(height: 4),
                      Text(
                        backup.failed
                            ? t('notBackedUp')
                            : '${t('lastBackup')} ${last == null ? t('never') : DateFormat.yMMMd(lang.value).add_jm().format(last)}',
                        style: TextStyle(color: warn ? kOut : kIn, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        icon: backup.busy
                            ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))
                            : const Icon(Icons.cloud_upload),
                        label: Text(t('backupNow')),
                        onPressed: backup.busy
                            ? null
                            : () async {
                                final ok = await backup.upload(ask: true);
                                if (context.mounted) toast(context, t(ok ? 'backupDone' : 'notBackedUp'));
                              },
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        icon: const Icon(Icons.cloud_download),
                        label: Text(t('restore')),
                        onPressed: backup.busy ? null : () => _restore(context),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
