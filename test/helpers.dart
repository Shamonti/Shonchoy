import 'package:shonchoy/data/db.dart';
import 'package:shonchoy/data/repo.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Fresh in-memory database. No-isolate factory so futures also complete inside widget tests.
Future<Repo> memRepo() async {
  sqfliteFfiInit();
  return Repo(await openDb(factory: databaseFactoryFfiNoIsolate, path: inMemoryDatabasePath));
}
