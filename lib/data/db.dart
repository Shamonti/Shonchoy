import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Fixed category ids. Rent (2) is used by "Mark paid" on the Rent screen.
const rentCategoryId = 2;

const _schema = [
  '''CREATE TABLE category (id INTEGER PRIMARY KEY, kind TEXT NOT NULL CHECK(kind IN ('in','out')),
     name_bn TEXT NOT NULL, name_en TEXT NOT NULL, icon TEXT NOT NULL)''',
  '''CREATE TABLE tenant (id INTEGER PRIMARY KEY, name TEXT NOT NULL, flat TEXT,
     rent INTEGER NOT NULL CHECK(rent > 0), active INTEGER NOT NULL DEFAULT 1)''',
  '''CREATE TABLE entry (id INTEGER PRIMARY KEY, category_id INTEGER NOT NULL REFERENCES category(id),
     amount INTEGER NOT NULL CHECK(amount > 0), date TEXT NOT NULL, note TEXT,
     tenant_id INTEGER REFERENCES tenant(id), updated_at TEXT NOT NULL)''',
  'CREATE INDEX entry_date ON entry(date)',
  '''CREATE TABLE saving (id INTEGER PRIMARY KEY, name TEXT NOT NULL, bank TEXT,
     amount INTEGER NOT NULL CHECK(amount > 0), rate_bp INTEGER, maturity_date TEXT, note TEXT)''',
];

const _categories = [
  [1, 'in', 'পেনশন', 'Pension', 'pension'],
  [2, 'in', 'বাড়ি ভাড়া', 'Rent', 'rent'],
  [3, 'in', 'সঞ্চয়ের মুনাফা', 'Savings profit', 'profit'],
  [4, 'in', 'অন্যান্য', 'Other', 'other'],
  [11, 'out', 'বাজার', 'Bazar', 'bazar'],
  [12, 'out', 'বিল (বিদ্যুৎ/গ্যাস/পানি)', 'Utility bills', 'bills'],
  [13, 'out', 'ওষুধ/ডাক্তার', 'Medicine/Doctor', 'medicine'],
  [14, 'out', 'কাজের লোক', 'Helpers', 'helpers'],
  [15, 'out', 'বাড়ি মেরামত', 'Home repair', 'repair'],
  [16, 'out', 'পরিবার/উপহার', 'Family/Gifts', 'family'],
  [17, 'out', 'অন্যান্য', 'Other', 'other'],
];

/// Money is stored as integer poisha (1 taka = 100), dates as 'YYYY-MM-DD'.
Future<Database> openDb({DatabaseFactory? factory, String? path}) async {
  factory ??= databaseFactory;
  path ??= p.join(await factory.getDatabasesPath(), 'shonchoy.db');
  return factory.openDatabase(
    path,
    options: OpenDatabaseOptions(
      version: 1,
      singleInstance: false, // opened once by the app; lets tests open separate in-memory DBs
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: (db, _) async {
        for (final sql in _schema) {
          await db.execute(sql);
        }
        for (final c in _categories) {
          await db.insert('category', {'id': c[0], 'kind': c[1], 'name_bn': c[2], 'name_en': c[3], 'icon': c[4]});
        }
      },
    ),
  );
}
