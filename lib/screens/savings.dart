import 'package:material_ui/material_ui.dart';

import '../data/repo.dart';
import '../l10n.dart';
import '../state.dart';
import '../ui.dart';

class SavingsScreen extends StatelessWidget {
  const SavingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(t('savings'))),
      body: Loader(
        load: repo.savings,
        builder: (context, rows) => ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            if (rows.isEmpty)
              Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  t('noSavings'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: kMuted),
                ),
              ),
            for (final s in rows) _SavingCard(s),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              icon: const Icon(Icons.add),
              label: Text(t('addSaving')),
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SavingForm())),
            ),
          ],
        ),
      ),
    );
  }
}

class _SavingCard extends StatelessWidget {
  const _SavingCard(this.s);
  final Rec s;

  @override
  Widget build(BuildContext context) {
    final maturity = s['maturity_date'] == null ? null : DateTime.parse(s['maturity_date'] as String);
    final today = DateTime.now();
    final daysLeft = maturity?.difference(DateTime(today.year, today.month, today.day)).inDays;
    return AppCard(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SavingForm(saving: s))),
      child: Row(
        children: [
          const Icon(Icons.savings, color: kBlue, size: 32),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s['name'] as String, style: Theme.of(context).textTheme.titleMedium),
                Text(money(s['amount'] as int), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                if (s['bank'] != null || s['rate_bp'] != null)
                  Text(
                    [
                      if ((s['bank'] as String?)?.isNotEmpty ?? false) s['bank'],
                      if (s['rate_bp'] != null) '${digits((s['rate_bp'] as int) / 100)}%',
                    ].join(' · '),
                    style: const TextStyle(color: kMuted),
                  ),
                if (maturity != null)
                  Text(
                    '${t('maturity')}: ${dayLabel(maturity)}'
                    '${daysLeft! >= 0 ? ' (${digits(daysLeft)} ${t('daysLeft')})' : ''}',
                    style: TextStyle(color: daysLeft >= 0 && daysLeft <= 30 ? kOut : null),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class SavingForm extends StatefulWidget {
  const SavingForm({super.key, this.saving});
  final Rec? saving;

  @override
  State<SavingForm> createState() => _SavingFormState();
}

class _SavingFormState extends State<SavingForm> {
  late final _s = widget.saving;
  late final _name = TextEditingController(text: _s?['name'] as String?);
  late final _bank = TextEditingController(text: _s?['bank'] as String?);
  late final _amount = TextEditingController(text: _s == null ? '' : digits((_s['amount'] as int) / 100));
  late final _rate = TextEditingController(text: _s?['rate_bp'] == null ? '' : digits((_s!['rate_bp'] as int) / 100));
  late DateTime? _maturity = _s?['maturity_date'] == null ? null : DateTime.parse(_s!['maturity_date'] as String);
  String? _error;

  Future<void> _save() async {
    final amount = parseTaka(_amount.text);
    if (_name.text.trim().isEmpty) return setState(() => _error = t('needName'));
    if (amount == null || amount <= 0) return setState(() => _error = t('needAmount'));
    await repo.saveSaving(
      id: _s?['id'] as int?,
      name: _name.text,
      bank: _bank.text,
      amount: amount,
      rateBp: parseTaka(_rate.text), // same ×100 conversion: 11.28% -> 1128 basis points
      maturityDate: _maturity == null ? null : ymd(_maturity!),
    );
    if (!mounted) return;
    toast(context, t('saved'));
    Navigator.pop(context);
  }

  Future<void> _delete() async {
    if (!await confirm(context, t('deleteConfirm'))) return;
    await repo.deleteSaving(_s!['id'] as int);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => FormPage(
    title: _s == null ? t('addSaving') : t('edit'),
    error: _error,
    onSave: _save,
    onDelete: _s == null ? null : _delete,
    fields: [
      TextField(
        controller: _name,
        decoration: InputDecoration(labelText: t('savingName')),
      ),
      TextField(
        controller: _bank,
        decoration: InputDecoration(labelText: t('bank')),
      ),
      TextField(
        controller: _amount,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: takaInput,
        decoration: InputDecoration(labelText: t('savingAmount'), prefixText: '৳ '),
      ),
      TextField(
        controller: _rate,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: takaInput,
        decoration: InputDecoration(labelText: t('rate')),
      ),
      DateRow(label: t('maturity'), value: _maturity, onChanged: (d) => setState(() => _maturity = d)),
    ],
  );
}
