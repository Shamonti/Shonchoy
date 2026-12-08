import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'l10n.dart';
import 'state.dart';

// Dokterian-style palette: one royal blue, light blue-grey background, white cards.
const kBlue = Color(0xFF2F5BEA);
const kBg = Color(0xFFF5F7FB);
const kIn = Color(0xFF1E8E5A);
const kOut = Color(0xFFD93838);
const kMuted = Color(0xFF6B7280);

final appTheme = ThemeData(
  useMaterial3: true,
  colorScheme: ColorScheme.fromSeed(seedColor: kBlue, primary: kBlue, surface: kBg),
  scaffoldBackgroundColor: kBg,
  // 18sp base text; the system font-size setting still scales on top of this.
  textTheme: const TextTheme(
    bodyLarge: TextStyle(fontSize: 18),
    bodyMedium: TextStyle(fontSize: 18),
    titleMedium: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
    titleLarge: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
    labelLarge: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
  ),
  appBarTheme: const AppBarTheme(backgroundColor: kBg, scrolledUnderElevation: 0, centerTitle: false),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: Colors.white,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      minimumSize: const Size.fromHeight(60),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
  ),
  outlinedButtonTheme: OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      minimumSize: const Size(56, 56),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
  ),
  textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(minimumSize: const Size(56, 56))),
  navigationBarTheme: const NavigationBarThemeData(
    height: 76,
    backgroundColor: Colors.white,
    labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
    labelTextStyle: WidgetStatePropertyAll(TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
  ),
);

const _icons = {
  'pension': Icons.account_balance,
  'rent': Icons.home_work,
  'profit': Icons.savings,
  'bazar': Icons.shopping_basket,
  'bills': Icons.bolt,
  'medicine': Icons.medical_services,
  'helpers': Icons.cleaning_services,
  'repair': Icons.handyman,
  'family': Icons.family_restroom,
};

IconData iconFor(Object? name) => _icons[name] ?? Icons.more_horiz;

/// Money / rate fields: Latin or Bangla digits and a decimal point only.
final takaInput = [FilteringTextInputFormatter.allow(RegExp(r'[0-9০-৯.]'))];

/// White rounded card with a soft shadow.
class AppCard extends StatelessWidget {
  const AppCard({super.key, required this.child, this.onTap, this.color = Colors.white});
  final Widget child;
  final VoidCallback? onTap;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(20),
      boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 16, offset: Offset(0, 6))],
    ),
    child: Material(
      type: MaterialType.transparency,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(padding: const EdgeInsets.all(16), child: child),
      ),
    ),
  );
}

/// Re-runs [load] whenever data or language changes, keeping old data on screen meanwhile.
class Loader<T> extends StatefulWidget {
  const Loader({super.key, required this.load, required this.builder});
  final Future<T> Function() load;
  final Widget Function(BuildContext, T) builder;

  @override
  State<Loader<T>> createState() => _LoaderState<T>();
}

class _LoaderState<T> extends State<Loader<T>> {
  late Future<T> _future = widget.load();
  late final _listen = Listenable.merge([repo, lang]);

  void _reload() => setState(() {
        _future = widget.load();
      });

  @override
  void initState() {
    super.initState();
    _listen.addListener(_reload);
  }

  @override
  void didUpdateWidget(covariant Loader<T> old) {
    super.didUpdateWidget(old);
    _future = widget.load();
  }

  @override
  void dispose() {
    _listen.removeListener(_reload);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<T>(
    future: _future,
    builder: (context, snap) {
      if (snap.hasError) return Center(child: Text(t('error')));
      if (!snap.hasData) return const Center(child: CircularProgressIndicator());
      return widget.builder(context, snap.data as T);
    },
  );
}

/// Yes/No dialog. With [dismissible] false, only the two buttons close it (back/outside tap don't).
Future<bool> confirm(BuildContext context, String message, {bool dismissible = true}) async =>
    await showDialog<bool>(
      context: context,
      barrierDismissible: dismissible,
      builder: (c) => AlertDialog(
        content: PopScope(canPop: dismissible, child: Text(message, style: const TextStyle(fontSize: 20))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(t('cancel'))),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(96, 56)),
            onPressed: () => Navigator.pop(c, true),
            child: Text(t('yes')),
          ),
        ],
      ),
    ) ??
    false;

void toast(BuildContext context, String message) => ScaffoldMessenger.of(context)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(message, style: const TextStyle(fontSize: 18))));

/// Simple form page: fields, an error line, Save, and Delete when editing.
/// Save is disabled while [onSave] runs, so a double tap can't store a record twice.
class FormPage extends StatefulWidget {
  const FormPage({
    super.key,
    required this.title,
    required this.fields,
    required this.onSave,
    this.onDelete,
    this.error,
  });
  final String title;
  final List<Widget> fields;
  final Future<void> Function() onSave;
  final VoidCallback? onDelete;
  final String? error;

  @override
  State<FormPage> createState() => _FormPageState();
}

class _FormPageState extends State<FormPage> {
  bool _saving = false;

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await widget.onSave();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.title)),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        for (final f in widget.fields) Padding(padding: const EdgeInsets.only(bottom: 16), child: f),
        if (widget.error != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              widget.error!,
              style: const TextStyle(color: kOut, fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ),
        FilledButton.icon(
          icon: const Icon(Icons.check),
          label: Text(t('save')),
          onPressed: _saving ? null : _save,
        ),
        if (widget.onDelete != null) ...[
          const SizedBox(height: 12),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(foregroundColor: kOut, minimumSize: const Size.fromHeight(56)),
            icon: const Icon(Icons.delete),
            label: Text(t('delete')),
            onPressed: widget.onDelete,
          ),
        ],
      ],
    ),
  );
}

/// Shows a date with a labeled "Change" button that opens the date picker.
class DateRow extends StatelessWidget {
  const DateRow({super.key, required this.label, required this.value, required this.onChanged});
  final String label;
  final DateTime? value;
  final ValueChanged<DateTime> onChanged;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(child: Text('$label: ${value == null ? '—' : dayLabel(value!)}', style: const TextStyle(fontSize: 18))),
      OutlinedButton.icon(
        icon: const Icon(Icons.calendar_month),
        label: Text(value == null ? t('pickDate') : t('change')),
        onPressed: () async {
          final d = await showDatePicker(
            context: context,
            initialDate: value ?? DateTime.now(),
            firstDate: DateTime(2000),
            lastDate: DateTime(2100),
          );
          if (d != null) onChanged(d);
        },
      ),
    ],
  );
}
