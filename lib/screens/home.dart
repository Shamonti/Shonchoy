import 'package:material_ui/material_ui.dart';

import '../data/repo.dart';
import '../l10n.dart';
import '../state.dart';
import '../ui.dart';
import 'add_entry.dart';
import 'settings.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  static Future<({({int income, int expense}) totals, List<Rec> tenants, Rec? maturity})> _load() async {
    final now = DateTime.now();
    return (
      totals: await repo.monthTotals(now),
      tenants: await repo.tenants(now),
      maturity: await repo.nextMaturity(now),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Loader(
        load: _load,
        builder: (context, d) => ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(t('welcome'), style: const TextStyle(fontSize: 18, color: kMuted)),
                      Text(t('app'), style: Theme.of(context).textTheme.titleLarge),
                    ],
                  ),
                ),
                TextButton.icon(
                  icon: const Icon(Icons.settings),
                  label: Text(t('settings')),
                  onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen())),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ListenableBuilder(
              listenable: backup,
              builder: (context, _) => !backup.ready || (backup.email != null && !backup.failed)
                  ? const SizedBox.shrink()
                  : AppCard(
                      color: const Color(0xFFFDECEC),
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen())),
                      child: Row(
                        children: [
                          const Icon(Icons.cloud_off, color: kOut),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              t(backup.email == null ? 'backupOff' : 'notBackedUp'),
                              style: const TextStyle(color: kOut, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                    ),
            ),
            _MonthCard(income: d.totals.income, expense: d.totals.expense),
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(child: _BigAction(kind: 'in')),
                const SizedBox(width: 12),
                Expanded(child: _BigAction(kind: 'out')),
              ],
            ),
            const SizedBox(height: 16),
            if (d.tenants.isNotEmpty)
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(t('rentThisMonth'), style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 8),
                    for (final tn in d.tenants)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: [
                            Expanded(child: Text(tn['name'] as String)),
                            Text(
                              tn['paid'] == 1 ? t('paid') : t('due'),
                              style: TextStyle(fontWeight: FontWeight.bold, color: tn['paid'] == 1 ? kIn : kOut),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            if (d.maturity != null)
              AppCard(
                child: Row(
                  children: [
                    const Icon(Icons.event, color: kBlue, size: 32),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(t('nextMaturity'), style: const TextStyle(color: kMuted)),
                          Text(
                            '${d.maturity!['name']} — ${money(d.maturity!['amount'] as int)}',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          Text(dayLabel(DateTime.parse(d.maturity!['maturity_date'] as String))),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _MonthCard extends StatelessWidget {
  const _MonthCard({required this.income, required this.expense});
  final int income, expense;

  @override
  Widget build(BuildContext context) {
    const white = TextStyle(color: Colors.white, fontSize: 18);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [kBlue, Color(0xFF5B7FF5)]),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${t('thisMonth')} · ${monthLabel(DateTime.now())}', style: white),
          const SizedBox(height: 8),
          Text(t('left'), style: white.copyWith(color: Colors.white70)),
          Text(
            money(income - expense),
            style: const TextStyle(color: Colors.white, fontSize: 40, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: Text('${t('income')}\n+ ${money(income)}', style: white)),
              Expanded(child: Text('${t('expense')}\n− ${money(expense)}', style: white)),
            ],
          ),
        ],
      ),
    );
  }
}

class _BigAction extends StatelessWidget {
  const _BigAction({required this.kind});
  final String kind;

  @override
  Widget build(BuildContext context) {
    final isIn = kind == 'in';
    return FilledButton.icon(
      style: FilledButton.styleFrom(
        backgroundColor: isIn ? kIn : kOut,
        minimumSize: const Size.fromHeight(72),
        textStyle: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
      ),
      icon: Icon(isIn ? Icons.add_circle : Icons.remove_circle, size: 28),
      label: Text(t(isIn ? 'moneyIn' : 'moneyOut')),
      onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AddEntryScreen(kind: kind))),
    );
  }
}
