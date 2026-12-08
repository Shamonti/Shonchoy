import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shonchoy/data/backup.dart';
import 'package:shonchoy/l10n.dart';
import 'package:shonchoy/main.dart';
import 'package:shonchoy/screens/add_entry.dart';
import 'package:shonchoy/screens/home.dart';
import 'package:shonchoy/screens/rent.dart';
import 'package:shonchoy/screens/savings.dart';
import 'package:shonchoy/state.dart';

import 'helpers.dart';

Future<void> tapText(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text));
  await tester.tap(find.text(text));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() async {
    await initializeDateFormatting();
    SharedPreferences.setMockInitialValues({});
    backup = Backup(await SharedPreferences.getInstance()); // never started: not signed in, no network
    repo = await memRepo();
    lang.value = 'bn';
  });
  tearDown(() => repo.db.close());

  testWidgets('add money in: validation, save, home total updates (Bangla)', (tester) async {
    await tester.pumpWidget(const ShonchoyApp(home: Scaffold(body: HomeScreen())));
    await tester.pumpAndSettle();
    expect(find.textContaining('৳ ০'), findsWidgets);

    await tapText(tester, 'টাকা এলো');
    await tapText(tester, 'সংরক্ষণ করুন');
    expect(find.text('টাকার পরিমাণ লিখুন'), findsOneWidget, reason: 'amount is required');

    await tester.enterText(find.byType(TextField).first, '৫০০০০'); // Bangla digits typed
    await tapText(tester, 'সংরক্ষণ করুন');
    expect(find.text('একটি ঘর বেছে নিন'), findsOneWidget, reason: 'category is required');

    await tapText(tester, 'পেনশন');
    await tapText(tester, 'সংরক্ষণ করুন');

    expect(find.text('টাকা এলো'), findsOneWidget, reason: 'back on Home');
    expect(find.textContaining('৳ ৫০,০০০'), findsWidgets);
    expect((await repo.monthTotals(DateTime.now())).income, 5000000);
  });

  testWidgets('a double tap on Save stores the entry once', (tester) async {
    await tester.pumpWidget(const ShonchoyApp(home: AddEntryScreen(kind: 'out')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '120');
    await tapText(tester, 'বাজার');
    final save = find.text('সংরক্ষণ করুন');
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.tap(save, warnIfMissed: false);
    await tester.pumpAndSettle();
    expect((await repo.entries(DateTime.now())).length, 1);
  });

  testWidgets('rent and savings amount fields accept only digits', (tester) async {
    await tester.pumpWidget(const ShonchoyApp(home: TenantForm()));
    await tester.enterText(find.byType(TextField).at(2), 'abc১২,০০-');
    expect(tester.widget<TextField>(find.byType(TextField).at(2)).controller!.text, '১২০০');

    await tester.pumpWidget(const ShonchoyApp(home: SavingForm()));
    await tester.enterText(find.byType(TextField).at(2), 'Infinity5');
    await tester.enterText(find.byType(TextField).at(3), '11.5%');
    expect(tester.widget<TextField>(find.byType(TextField).at(2)).controller!.text, '5');
    expect(tester.widget<TextField>(find.byType(TextField).at(3)).controller!.text, '11.5');
  });

  testWidgets('language switches to English', (tester) async {
    lang.value = 'en';
    await tester.pumpWidget(const ShonchoyApp(home: Scaffold(body: HomeScreen())));
    await tester.pumpAndSettle();
    expect(find.text('Money in'), findsOneWidget);
    expect(find.textContaining('৳ 0'), findsWidgets);
  });
}
