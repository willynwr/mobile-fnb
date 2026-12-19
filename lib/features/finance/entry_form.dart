import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../app/widgets.dart';
import '../../core/api_client.dart';
import '../../core/format.dart';
import '../access/access_controller.dart';
import 'finance_controller.dart';
import 'models.dart';

/// Formulir satu catatan: pengeluaran, pemasukan, modal, prive, atau pindah uang.
class EntryForm extends ConsumerStatefulWidget {
  const EntryForm({super.key, required this.type});

  final FinanceType type;

  @override
  ConsumerState<EntryForm> createState() => _EntryFormState();
}

class _EntryFormState extends ConsumerState<EntryForm> {
  final _amount = TextEditingController();
  final _description = TextEditingController();
  MoneyAccount _account = MoneyAccount.cash;
  String? _category;
  DateTime _date = DateUtils.dateOnly(DateTime.now());
  String _requestId = newRequestId();
  bool _busy = false;
  String? _error;

  FinanceType get type => widget.type;

  @override
  void dispose() {
    _amount.dispose();
    _description.dispose();
    super.dispose();
  }

  /// Isian berubah berarti catatan lain, jadi tandanya juga baru.
  void _changed([VoidCallback? change]) => setState(() {
    change?.call();
    _requestId = newRequestId();
    _error = null;
  });

  String? get _missing {
    if ((int.tryParse(_amount.text) ?? 0) <= 0) return 'Isi jumlah dulu.';
    if (type == FinanceType.expense && _category == null) {
      return 'Pilih kategori dulu.';
    }
    final needsNote = type == FinanceType.expense || type == FinanceType.income;
    if (needsNote && _description.text.trim().isEmpty) {
      return 'Isi keterangan dulu.';
    }
    return null;
  }

  Future<void> _save() async {
    final state = ref.read(accessProvider).value;
    final token = state is SignedIn ? state.employee.token : null;
    final missing = _missing;
    if (missing != null || token == null) {
      setState(
        () => _error = missing ?? financeError(const ApiFailure.network()),
      );
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(apiClientProvider)
          .addFinanceEntry(
            token,
            NewEntry(
              requestId: _requestId,
              type: type,
              amount: int.parse(_amount.text),
              account: _account,
              date: _date,
              category: type == FinanceType.expense ? _category : null,
              description: _description.text.trim(),
            ),
          );
      ref.invalidate(financeProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('${type.label} tersimpan')));
      Navigator.of(context).pop();
    } on ApiFailure catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = financeError(e);
        });
      }
    }
  }

  Future<void> _pickDate() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(today.year - 2),
      lastDate: today,
      helpText: 'Pilih tanggal',
      cancelText: 'Batal',
      confirmText: 'Pilih',
    );
    if (picked != null) _changed(() => _date = picked);
  }

  @override
  Widget build(BuildContext context) {
    final finance = ref.watch(financeProvider);
    final categories = finance.value?.categories ?? const <ExpenseCategory>[];
    final (noteLabel, noteHint) = switch (type) {
      FinanceType.expense => ('Keterangan', 'Misal: listrik Desember'),
      FinanceType.income => ('Keterangan', 'Misal: sewa rak titipan'),
      _ => ('Catatan (boleh kosong)', null),
    };
    final accountTitle = switch (type) {
      FinanceType.expense || FinanceType.ownerDraw => 'Dibayar dari',
      FinanceType.transfer => 'Pindahkan dari',
      _ => 'Masuk ke',
    };

    return Scaffold(
      appBar: AppBar(title: Text(type.label)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Panel(
                children: [
                  MoneyField(
                    controller: _amount,
                    label: 'Jumlah',
                    onChanged: (_) => _changed(),
                  ),
                  const SizedBox(height: 16),
                  Text(accountTitle, style: sectionTitle),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final account in MoneyAccount.values)
                        ChoiceChip(
                          label: Text(account.label),
                          selected: _account == account,
                          showCheckmark: false,
                          onSelected: (_) => _changed(() => _account = account),
                        ),
                    ],
                  ),
                  if (type == FinanceType.transfer)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        'Ke ${_account == MoneyAccount.cash ? MoneyAccount.bank.label : MoneyAccount.cash.label}',
                        style: const TextStyle(color: redup),
                      ),
                    ),
                  if (type == FinanceType.expense) ...[
                    const SizedBox(height: 16),
                    const Text('Kategori', style: sectionTitle),
                    const SizedBox(height: 8),
                    if (categories.isEmpty)
                      Text(
                        finance.hasError
                            ? financeError(finance.error!)
                            : 'Memuat kategori...',
                        style: const TextStyle(color: redup),
                      ),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final c in categories)
                          ChoiceChip(
                            label: Text(c.name),
                            selected: _category == c.code,
                            showCheckmark: false,
                            onSelected: (_) =>
                                _changed(() => _category = c.code),
                          ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 16),
                  TextField(
                    key: const ValueKey('entry-description'),
                    controller: _description,
                    maxLength: 200,
                    onChanged: (_) => _changed(),
                    decoration: InputDecoration(
                      labelText: noteLabel,
                      hintText: noteHint,
                      counterText: '',
                    ),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: _pickDate,
                    icon: const Icon(Icons.event),
                    label: Text('Tanggal ${dayLabel(_date)}'),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: _busy ? null : _save,
                    child: Text(_busy ? 'Menyimpan...' : 'Simpan'),
                  ),
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(
                        _error!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: merah,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
