import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shonchoy/data/repo.dart';

import 'helpers.dart';

/// Tests the backup payload (export/import). The Google Drive transfer itself is verified on a device.
void main() {
  late Repo repo;
  setUp(() async {
    repo = await memRepo();
    await repo.saveEntry(categoryId: 1, amount: 4500000, date: '2026-12-01', note: 'ডিসেম্বর পেনশন');
    await repo.saveTenant(name: 'রহিম', flat: '3A', rent: 1200000);
    final tn = (await repo.tenants(DateTime(2026, 12))).single;
    await repo.markRentPaid(tn, DateTime(2026, 12, 5));
    await repo.saveSaving(
      name: 'Sanchayapatra',
      bank: 'Sonali',
      amount: 50000000,
      rateBp: 1128,
      maturityDate: '2028-01-01',
    );
  });
  tearDown(() => repo.db.close());

  Future<Map<String, Object?>> snapshot() async {
    final d = await repo.exportData();
    return d..remove('exported_at');
  }

  test('export → wipe → import gives identical data, through JSON', () async {
    final before = await snapshot();
    final json = jsonEncode(await repo.exportData());

    final fresh = await memRepo();
    expect(await fresh.isEmpty(), isTrue);
    await fresh.importData(jsonDecode(json) as Map<String, Object?>);
    final after = await fresh.exportData()
      ..remove('exported_at');
    expect(after, before);
    expect(await fresh.isEmpty(), isFalse);
    await fresh.db.close();
  });

  test('import does not trigger an upload', () async {
    var written = 0;
    repo.onWrite = () => written++;
    await repo.importData(await repo.exportData());
    expect(written, 0);
  });

  test('unknown schema or missing tables are rejected without touching data', () async {
    final before = await snapshot();
    final bad = await repo.exportData();
    await expectLater(repo.importData({...bad, 'schema': 99}), throwsFormatException);
    await expectLater(repo.importData({...bad}..remove('entry')), throwsFormatException);
    expect(await snapshot(), before);
  });

  test('a failure mid-import rolls back to the old data', () async {
    final before = await snapshot();
    final data = await repo.exportData();
    final entries = [
      ...data['entry'] as List,
      {'id': 999, 'category_id': 1, 'amount': 0, 'date': '2026-12-02', 'updated_at': 'x'},
    ];
    await expectLater(repo.importData({...data, 'entry': entries}), throwsA(anything)); // amount CHECK fails
    expect(await snapshot(), before);
  });
}
