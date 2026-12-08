import 'package:material_ui/material_ui.dart';

import '../data/repo.dart';
import '../l10n.dart';
import '../state.dart';
import '../ui.dart';

class RentScreen extends StatelessWidget {
  const RentScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('${t('rent')} · ${monthLabel(DateTime.now())}')),
      body: Loader(
        load: () => repo.tenants(DateTime.now()),
        builder: (context, tenants) => ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            if (tenants.isEmpty)
              Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  t('noTenants'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: kMuted),
                ),
              ),
            for (final tn in tenants) _TenantCard(tn),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              icon: const Icon(Icons.person_add),
              label: Text(t('addTenant')),
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TenantForm())),
            ),
          ],
        ),
      ),
    );
  }
}

class _TenantCard extends StatelessWidget {
  const _TenantCard(this.tn);
  final Rec tn;

  @override
  Widget build(BuildContext context) {
    final paid = tn['paid'] == 1;
    return AppCard(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => TenantForm(tenant: tn))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.home_work, color: kBlue, size: 32),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(tn['name'] as String, style: Theme.of(context).textTheme.titleMedium),
                    if ((tn['flat'] as String?)?.isNotEmpty ?? false)
                      Text(tn['flat'] as String, style: const TextStyle(color: kMuted)),
                  ],
                ),
              ),
              Text(money(tn['rent'] as int), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 12),
          paid
              ? Text(
                  t('paid'),
                  style: const TextStyle(color: kIn, fontSize: 18, fontWeight: FontWeight.bold),
                )
              : FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: kIn),
                  icon: const Icon(Icons.payments),
                  label: Text(t('markPaid')),
                  onPressed: () async {
                    await repo.markRentPaid(tn, DateTime.now());
                    if (context.mounted) toast(context, t('saved'));
                  },
                ),
        ],
      ),
    );
  }
}

class TenantForm extends StatefulWidget {
  const TenantForm({super.key, this.tenant});
  final Rec? tenant;

  @override
  State<TenantForm> createState() => _TenantFormState();
}

class _TenantFormState extends State<TenantForm> {
  late final _name = TextEditingController(text: widget.tenant?['name'] as String?);
  late final _flat = TextEditingController(text: widget.tenant?['flat'] as String?);
  late final _rent = TextEditingController(
    text: widget.tenant == null ? '' : digits((widget.tenant!['rent'] as int) / 100),
  );
  String? _error;

  Future<void> _save() async {
    final rent = parseTaka(_rent.text);
    if (_name.text.trim().isEmpty) return setState(() => _error = t('needName'));
    if (rent == null || rent <= 0) return setState(() => _error = t('needAmount'));
    await repo.saveTenant(id: widget.tenant?['id'] as int?, name: _name.text, flat: _flat.text, rent: rent);
    if (!mounted) return;
    toast(context, t('saved'));
    Navigator.pop(context);
  }

  Future<void> _delete() async {
    if (!await confirm(context, t('deleteConfirm'))) return;
    await repo.removeTenant(widget.tenant!['id'] as int);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => FormPage(
    title: widget.tenant == null ? t('addTenant') : t('edit'),
    error: _error,
    onSave: _save,
    onDelete: widget.tenant == null ? null : _delete,
    fields: [
      TextField(
        controller: _name,
        decoration: InputDecoration(labelText: t('name')),
      ),
      TextField(
        controller: _flat,
        decoration: InputDecoration(labelText: t('flat')),
      ),
      TextField(
        controller: _rent,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: takaInput,
        decoration: InputDecoration(labelText: t('monthlyRent'), prefixText: '৳ '),
      ),
    ],
  );
}
