import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shonchoy/l10n.dart';
import 'package:shonchoy/main.dart';
import 'package:shonchoy/screens/home.dart';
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

  testWidgets('language switches to English', (tester) async {
    lang.value = 'en';
    await tester.pumpWidget(const ShonchoyApp(home: Scaffold(body: HomeScreen())));
    await tester.pumpAndSettle();
    expect(find.text('Money in'), findsOneWidget);
    expect(find.textContaining('৳ 0'), findsWidgets);
  });
}
