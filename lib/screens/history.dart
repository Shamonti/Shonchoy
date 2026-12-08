import 'package:material_ui/material_ui.dart';

import '../data/repo.dart';
import '../l10n.dart';
import '../state.dart';
import '../ui.dart';
import 'add_entry.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);

  void _shift(int by) => setState(() => _month = DateTime(_month.year, _month.month + by));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(t('history'))),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                TextButton.icon(
                  icon: const Icon(Icons.chevron_left),
                  label: Text(t('prev')),
                  onPressed: () => _shift(-1),
                ),
                Expanded(
                  child: Text(
                    monthLabel(_month),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                TextButton.icon(
                  icon: const Icon(Icons.chevron_right),
                  label: Text(t('next')),
                  iconAlignment: IconAlignment.end,
                  onPressed: () => _shift(1),
                ),
              ],
            ),
          ),
          Expanded(
            child: Loader(
              load: () => repo.entries(_month),
              builder: (context, rows) {
                if (rows.isEmpty)
                  return Center(
                    child: Text(t('noEntries'), style: const TextStyle(color: kMuted)),
                  );
                final children = <Widget>[];
                for (var i = 0; i < rows.length; i++) {
                  final day = rows[i]['date'] as String;
                  if (i == 0 || rows[i - 1]['date'] != day) {
                    children.add(
                      Padding(
                        padding: const EdgeInsets.fromLTRB(4, 12, 4, 8),
                        child: Text(dayLabel(DateTime.parse(day)), style: const TextStyle(color: kMuted)),
                      ),
                    );
                  }
                  children.add(_EntryTile(rows[i]));
                }
                return ListView(padding: const EdgeInsets.fromLTRB(20, 0, 20, 24), children: children);
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _EntryTile extends StatelessWidget {
  const _EntryTile(this.e);
  final Rec e;

  @override
  Widget build(BuildContext context) {
    final isIn = e['kind'] == 'in';
    final color = isIn ? kIn : kOut;
    return AppCard(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => AddEntryScreen(kind: e['kind'] as String, entry: e),
        ),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: color.withValues(alpha: 0.12),
            child: Icon(iconFor(e['icon']), color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(nameOf(e), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                if (e['note'] != null) Text(e['note'] as String, style: const TextStyle(color: kMuted)),
              ],
            ),
          ),
          Text(
            '${isIn ? '+' : '−'} ${money(e['amount'] as int)}',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: color),
          ),
        ],
      ),
    );
  }
}
