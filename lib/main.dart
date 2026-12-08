import 'package:material_ui/material_ui.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data/backup.dart';
import 'data/db.dart';
import 'data/repo.dart';
import 'l10n.dart';
import 'screens/history.dart';
import 'screens/home.dart';
import 'screens/rent.dart';
import 'screens/savings.dart';
import 'state.dart';
import 'ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting();
  final prefs = await SharedPreferences.getInstance();
  lang.value = prefs.getString('lang') ?? 'bn';
  repo = Repo(await openDb());
  backup = Backup(prefs);
  repo.onWrite = backup.schedule;
  runApp(const ShonchoyApp());
  backup.start(); // silent sign-in + auto-restore on a fresh install; runs after first frame
}

class ShonchoyApp extends StatelessWidget {
  const ShonchoyApp({super.key, this.home = const Shell()});
  final Widget home;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: lang,
    builder: (context, l, _) => MaterialApp(
      title: t('app'),
      debugShowCheckedModeBanner: false,
      theme: appTheme,
      locale: Locale(l),
      supportedLocales: const [Locale('bn'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: home,
    ),
  );
}

class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _tab = 0;
  late final AppLifecycleListener _life;
  bool _asking = false;

  @override
  void initState() {
    super.initState();
    _life = AppLifecycleListener(
      onPause: backup.flush, // upload pending changes when backgrounded
      onResume: repo.refresh, // the month may have changed while away
    );
    backup.addListener(_askChoice);
  }

  @override
  void dispose() {
    _life.dispose();
    backup.removeListener(_askChoice);
    super.dispose();
  }

  /// Phone and Google both hold records: she decides which one wins; closing the dialog doesn't count.
  Future<void> _askChoice() async {
    if (!backup.needsChoice || _asking) return;
    _asking = true;
    final useGoogle = await confirm(context, t('useGoogleBackup'), dismissible: false);
    _asking = false;
    await backup.choose(useGoogle);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: backup,
    builder: (context, _) => backup.askSignIn
        ? const _SignInPage()
        : Scaffold(
            body: IndexedStack(
              index: _tab,
              children: const [HomeScreen(), HistoryScreen(), RentScreen(), SavingsScreen()],
            ),
            bottomNavigationBar: NavigationBar(
              selectedIndex: _tab,
              onDestinationSelected: (i) => setState(() => _tab = i),
              destinations: [
                NavigationDestination(icon: const Icon(Icons.home), label: t('home')),
                NavigationDestination(icon: const Icon(Icons.receipt_long), label: t('history')),
                NavigationDestination(icon: const Icon(Icons.home_work), label: t('rent')),
                NavigationDestination(icon: const Icon(Icons.savings), label: t('savings')),
              ],
            ),
          ),
  );
}

/// First-launch screen asking to connect Google for backup.
class _SignInPage extends StatelessWidget {
  const _SignInPage();

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.cloud_done, size: 96, color: kBlue),
            const SizedBox(height: 24),
            Text(t('signInTitle'), textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            Text(t('signInBody'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, height: 1.5)),
            const SizedBox(height: 32),
            if (backup.failed) ...[
              Text(t('signInFailed'), textAlign: TextAlign.center, style: const TextStyle(color: kOut, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
            ],
            FilledButton.icon(
              icon: const Icon(Icons.login),
              label: Text(t('signIn')),
              onPressed: backup.busy ? null : backup.signIn,
            ),
            const SizedBox(height: 12),
            TextButton(onPressed: backup.skip, child: Text(t('later'))),
          ],
        ),
      ),
    ),
  );
}
