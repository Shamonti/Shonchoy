import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';

import 'db.dart';

typedef Rec = Map<String, Object?>;

const backupSchema = 1;
const _tables = ['category', 'tenant', 'entry', 'saving']; // insert order (FK-safe)

String ymd(DateTime t) =>
    '${t.year.toString().padLeft(4, '0')}-${t.month.toString().padLeft(2, '0')}-${t.day.toString().padLeft(2, '0')}';

/// First and last day of [m]'s month as 'YYYY-MM-DD'.
List<String> monthRange(DateTime m) => [ymd(DateTime(m.year, m.month, 1)), ymd(DateTime(m.year, m.month + 1, 0))];

/// All SQL lives here. Listeners are told after every change; [onWrite] triggers a backup.
class Repo extends ChangeNotifier {
  Repo(this.db);
  final Database db;
  VoidCallback? onWrite;

  void _changed() {
    notifyListeners();
    onWrite?.call();
  }

  /// Screens reload (e.g. a new month began while the app sat in the background). No upload.
  void refresh() => notifyListeners();

  Future<List<Rec>> categories(String kind) =>
      db.query('category', where: 'kind = ?', whereArgs: [kind], orderBy: 'id');

  // ---- entries ----

  Future<({int income, int expense})> monthTotals(DateTime m) async {
    final rows = await db.rawQuery(
      'SELECT c.kind, SUM(e.amount) AS total FROM entry e JOIN category c ON c.id = e.category_id '
      'WHERE e.date BETWEEN ? AND ? GROUP BY c.kind',
      monthRange(m),
    );
    int sum(String k) => rows.where((r) => r['kind'] == k).fold(0, (a, r) => a + (r['total'] as int));
    return (income: sum('in'), expense: sum('out'));
  }

  Future<List<Rec>> entries(DateTime m) => db.rawQuery(
    'SELECT e.*, c.kind, c.name_bn, c.name_en, c.icon FROM entry e JOIN category c ON c.id = e.category_id '
    'WHERE e.date BETWEEN ? AND ? ORDER BY e.date DESC, e.id DESC',
    monthRange(m),
  );

  Future<int> saveEntry({
    int? id,
    required int categoryId,
    required int amount,
    required String date,
    String? note,
    int? tenantId,
  }) async {
    if (amount <= 0) throw ArgumentError.value(amount, 'amount', 'must be positive');
    final row = {
      'category_id': categoryId,
      'amount': amount,
      'date': date,
      'note': (note?.trim().isEmpty ?? true) ? null : note!.trim(),
      'tenant_id': tenantId,
      'updated_at': DateTime.now().toIso8601String(),
    };
    final result = id == null
        ? await db.insert('entry', row)
        : await db.update('entry', row, where: 'id = ?', whereArgs: [id]);
    _changed();
    return id ?? result;
  }

  Future<void> deleteEntry(int id) async {
    await db.delete('entry', where: 'id = ?', whereArgs: [id]);
    _changed();
  }

  // ---- tenants / rent ----

  /// Active tenants with `paid` = 1 if a rent entry exists for them in [m]'s month.
  Future<List<Rec>> tenants(DateTime m) => db.rawQuery(
    'SELECT t.*, EXISTS(SELECT 1 FROM entry e WHERE e.tenant_id = t.id AND e.date BETWEEN ? AND ?) AS paid '
    'FROM tenant t WHERE t.active = 1 ORDER BY t.name',
    monthRange(m),
  );

  Future<void> saveTenant({int? id, required String name, String? flat, required int rent}) async {
    if (rent <= 0) throw ArgumentError.value(rent, 'rent', 'must be positive');
    final row = {'name': name.trim(), 'flat': flat?.trim(), 'rent': rent};
    id == null ? await db.insert('tenant', row) : await db.update('tenant', row, where: 'id = ?', whereArgs: [id]);
    _changed();
  }

  /// Soft delete: past rent entries still point at the tenant.
  Future<void> removeTenant(int id) async {
    await db.update('tenant', {'active': 0}, where: 'id = ?', whereArgs: [id]);
    _changed();
  }

  /// Records the month's rent once; a second tap in the same month does nothing.
  /// Check and insert share one transaction, so two quick taps can't both pass the check.
  Future<void> markRentPaid(Rec tenant, DateTime day) async {
    final added = await db.transaction((tx) async {
      final paid = Sqflite.firstIntValue(
        await tx.rawQuery(
          'SELECT EXISTS(SELECT 1 FROM entry WHERE tenant_id = ? AND date BETWEEN ? AND ?)',
          [tenant['id'], ...monthRange(day)],
        ),
      );
      if (paid == 1) return false;
      await tx.insert('entry', {
        'category_id': rentCategoryId,
        'amount': tenant['rent'],
        'date': ymd(day),
        'note': tenant['name'],
        'tenant_id': tenant['id'],
        'updated_at': DateTime.now().toIso8601String(),
      });
      return true;
    });
    if (added) _changed();
  }

  // ---- savings ----

  Future<List<Rec>> savings() => db.query('saving', orderBy: 'maturity_date IS NULL, maturity_date');

  Future<Rec?> nextMaturity(DateTime today) async {
    final rows = await db.query(
      'saving',
      where: 'maturity_date >= ?',
      whereArgs: [ymd(today)],
      orderBy: 'maturity_date',
      limit: 1,
    );
    return rows.firstOrNull;
  }

  Future<void> saveSaving({
    int? id,
    required String name,
    String? bank,
    required int amount,
    int? rateBp,
    String? maturityDate,
    String? note,
  }) async {
    if (amount <= 0) throw ArgumentError.value(amount, 'amount', 'must be positive');
    final row = {
      'name': name.trim(),
      'bank': bank?.trim(),
      'amount': amount,
      'rate_bp': rateBp,
      'maturity_date': maturityDate,
      'note': note?.trim(),
    };
    id == null ? await db.insert('saving', row) : await db.update('saving', row, where: 'id = ?', whereArgs: [id]);
    _changed();
  }

  Future<void> deleteSaving(int id) async {
    await db.delete('saving', where: 'id = ?', whereArgs: [id]);
    _changed();
  }

  // ---- backup ----

  /// True when the user has entered nothing yet (fresh install / new phone).
  Future<bool> isEmpty() async {
    final r = await db.rawQuery(
      'SELECT (SELECT COUNT(*) FROM entry) + (SELECT COUNT(*) FROM tenant) + (SELECT COUNT(*) FROM saving) AS n',
    );
    return r.first['n'] == 0;
  }

  Future<Map<String, Object?>> exportData() async => {
    'schema': backupSchema,
    'exported_at': DateTime.now().toIso8601String(),
    for (final t in _tables) t: await db.query(t),
  };

  /// Replaces all local data with [data]. Validates first and runs in one
  /// transaction, so bad input or a mid-way failure leaves local data untouched.
  Future<void> importData(Map<String, Object?> data) async {
    if (data['schema'] != backupSchema) throw FormatException('Unsupported backup schema: ${data['schema']}');
    for (final t in _tables) {
      if (data[t] is! List) throw FormatException('Backup is missing "$t"');
    }
    await db.transaction((tx) async {
      for (final t in _tables.reversed) {
        await tx.delete(t);
      }
      for (final t in _tables) {
        for (final row in data[t] as List) {
          await tx.insert(t, Map<String, Object?>.from(row as Map));
        }
      }
    });
    notifyListeners(); // not onWrite: data came from the backup, no need to upload it back
  }
}
