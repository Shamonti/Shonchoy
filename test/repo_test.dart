import 'package:flutter_test/flutter_test.dart';
import 'package:shonchoy/data/repo.dart';

import 'helpers.dart';

void main() {
  late Repo repo;
  setUp(() async => repo = await memRepo());
  tearDown(() => repo.db.close());

  test('month totals only count entries inside the month (boundaries included)', () async {
    await repo.saveEntry(categoryId: 1, amount: 5000000, date: '2026-12-01'); // pension, 1st
    await repo.saveEntry(categoryId: 11, amount: 120050, date: '2026-12-31'); // bazar, 31st
    await repo.saveEntry(categoryId: 11, amount: 99900, date: '2026-11-30'); // previous month
    await repo.saveEntry(categoryId: 1, amount: 100, date: '2027-01-01'); // next month

    final t = await repo.monthTotals(DateTime(2026, 12, 15));
    expect(t.income, 5000000);
    expect(t.expense, 120050);
    expect((await repo.entries(DateTime(2026, 12))).length, 2);
  });

  test('empty month totals are zero', () async {
    final t = await repo.monthTotals(DateTime(2026, 2));
    expect((t.income, t.expense), (0, 0));
  });

  test('zero or negative amounts are rejected', () async {
    expect(() => repo.saveEntry(categoryId: 1, amount: 0, date: '2026-12-01'), throwsArgumentError);
    expect(() => repo.saveEntry(categoryId: 1, amount: -5, date: '2026-12-01'), throwsArgumentError);
    expect(await repo.isEmpty(), isTrue);
  });

  test('edit and delete an entry', () async {
    final id = await repo.saveEntry(categoryId: 11, amount: 100, date: '2026-12-05');
    await repo.saveEntry(id: id, categoryId: 12, amount: 250, date: '2026-12-05', note: ' gas ');
    final rows = await repo.entries(DateTime(2026, 12));
    expect(rows.single['amount'], 250);
    expect(rows.single['note'], 'gas');
    await repo.deleteEntry(id);
    expect(await repo.entries(DateTime(2026, 12)), isEmpty);
  });

  test('rent is due until marked paid, per month', () async {
    await repo.saveTenant(name: 'Karim', flat: '2B', rent: 1500000);
    var tn = (await repo.tenants(DateTime(2026, 12))).single;
    expect(tn['paid'], 0);

    await repo.markRentPaid(tn, DateTime(2026, 12, 3));
    tn = (await repo.tenants(DateTime(2026, 12))).single;
    expect(tn['paid'], 1);
    expect((await repo.tenants(DateTime(2027, 1))).single['paid'], 0);
    expect((await repo.monthTotals(DateTime(2026, 12))).income, 1500000);

    await repo.removeTenant(tn['id'] as int);
    expect(await repo.tenants(DateTime(2026, 12)), isEmpty);
    expect((await repo.monthTotals(DateTime(2026, 12))).income, 1500000, reason: 'history kept');
  });

  test('next maturity is the earliest one not yet passed', () async {
    await repo.saveSaving(name: 'Old', amount: 100, maturityDate: '2026-01-01');
    await repo.saveSaving(name: 'Later', amount: 100, maturityDate: '2028-06-01');
    await repo.saveSaving(name: 'Soon', amount: 100, maturityDate: '2027-03-01');
    await repo.saveSaving(name: 'No date', amount: 100);
    expect((await repo.nextMaturity(DateTime(2026, 12, 8)))!['name'], 'Soon');
    expect((await repo.savings()).map((s) => s['name']), ['Old', 'Soon', 'Later', 'No date']);
  });

  test('rent received twice in a month (double tap) records it once', () async {
    await repo.saveTenant(name: 'Karim', rent: 1500000);
    final tn = (await repo.tenants(DateTime(2026, 12))).single;
    await Future.wait([repo.markRentPaid(tn, DateTime(2026, 12, 3)), repo.markRentPaid(tn, DateTime(2026, 12, 3))]);
    await repo.markRentPaid(tn, DateTime(2026, 12, 20));
    expect((await repo.entries(DateTime(2026, 12))).length, 1);
    await repo.markRentPaid(tn, DateTime(2027, 1, 2));
    expect((await repo.entries(DateTime(2027, 1))).length, 1, reason: 'next month is separate');
  });

  test('refresh reloads screens without triggering a backup', () async {
    var notified = 0, written = 0;
    repo.addListener(() => notified++);
    repo.onWrite = () => written++;
    repo.refresh();
    expect((notified, written), (1, 0));
  });

  test('writes notify listeners and trigger onWrite', () async {
    var notified = 0, written = 0;
    repo.addListener(() => notified++);
    repo.onWrite = () => written++;
    await repo.saveEntry(categoryId: 1, amount: 1, date: '2026-12-01');
    expect((notified, written), (1, 1));
  });
}
