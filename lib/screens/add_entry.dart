import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../data/repo.dart';
import '../l10n.dart';
import '../state.dart';
import '../ui.dart';

/// Add a new entry of [kind] ('in' / 'out'), or edit [entry] when given.
class AddEntryScreen extends StatefulWidget {
  const AddEntryScreen({super.key, required this.kind, this.entry});
  final String kind;
  final Rec? entry;

  @override
  State<AddEntryScreen> createState() => _AddEntryScreenState();
}

class _AddEntryScreenState extends State<AddEntryScreen> {
  late final _amount = TextEditingController(
    text: widget.entry == null ? '' : digits((widget.entry!['amount'] as int) / 100),
  );
  late final _note = TextEditingController(text: widget.entry?['note'] as String?);
  late int? _category = widget.entry?['category_id'] as int?;
  late DateTime _date = widget.entry == null ? DateTime.now() : DateTime.parse(widget.entry!['date'] as String);
  late final _categories = repo.categories(widget.kind);
  String? _error;

  Future<void> _save() async {
    final amount = parseTaka(_amount.text);
    if (amount == null || amount <= 0) return setState(() => _error = t('needAmount'));
    if (_category == null) return setState(() => _error = t('needCategory'));
    await repo.saveEntry(
      id: widget.entry?['id'] as int?,
      categoryId: _category!,
      amount: amount,
      date: ymd(_date),
      note: _note.text,
      tenantId: widget.entry?['tenant_id'] as int?,
    );
    if (!mounted) return;
    toast(context, t('saved'));
    Navigator.pop(context);
  }

  Future<void> _delete() async {
    if (!await confirm(context, t('deleteConfirm'))) return;
    await repo.deleteEntry(widget.entry!['id'] as int);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final isIn = widget.kind == 'in';
    final color = isIn ? kIn : kOut;
    final heading = Theme.of(context).textTheme.titleMedium;
    return FormPage(
      title: widget.entry != null ? t('edit') : t(isIn ? 'moneyIn' : 'moneyOut'),
      error: _error,
      onSave: _save,
      onDelete: widget.entry == null ? null : _delete,
      fields: [
        Text(t('amount'), style: heading),
        TextField(
          controller: _amount,
          autofocus: widget.entry == null,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9০-৯.]'))],
          style: TextStyle(fontSize: 36, fontWeight: FontWeight.bold, color: color),
          decoration: const InputDecoration(prefixText: '৳ ', hintText: '0'),
        ),
        Text(t('category'), style: heading),
        FutureBuilder(
          future: _categories,
          builder: (context, snap) => Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final c in snap.data ?? <Rec>[])
                ChoiceChip(
                  avatar: Icon(iconFor(c['icon']), color: _category == c['id'] ? Colors.white : color),
                  label: Text(nameOf(c)),
                  labelStyle: TextStyle(fontSize: 18, color: _category == c['id'] ? Colors.white : null),
                  selected: _category == c['id'],
                  selectedColor: color,
                  showCheckmark: false,
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                  onSelected: (_) => setState(() => _category = c['id'] as int),
                ),
            ],
          ),
        ),
        DateRow(label: t('date'), value: _date, onChanged: (d) => setState(() => _date = d)),
        TextField(
          controller: _note,
          decoration: InputDecoration(labelText: t('note')),
        ),
      ],
    );
  }
}
