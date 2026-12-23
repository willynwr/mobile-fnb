import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/api_client.dart';
import '../access/access_controller.dart';
import '../finance/finance_controller.dart';
import 'inventory.dart';

enum MovementType {
  purchase('Belanja bahan', 'Jumlah dibeli'),
  waste('Barang terbuang', 'Jumlah dibuang'),
  opname('Stok opname', 'Jumlah hasil hitung');

  const MovementType(this.label, this.quantityLabel);

  final String label;
  final String quantityLabel;
}

/// Mencatat belanja, barang terbuang, atau hasil hitung stok satu bahan.
class MovementForm extends ConsumerStatefulWidget {
  const MovementForm({super.key, required this.type});

  final MovementType type;

  @override
  ConsumerState<MovementForm> createState() => _MovementFormState();
}

class _MovementFormState extends ConsumerState<MovementForm> {
  // Satu id per formulir, supaya kirim ulang tidak tercatat dua kali.
  final _id = newRequestId();
  final _quantity = TextEditingController();
  final _total = TextEditingController();
  final _note = TextEditingController();
  String? _ingredient;
  String _account = 'cash';
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _quantity.dispose();
    _total.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final quantity = parseAmount(_quantity.text);
    final total = int.tryParse(_total.text);
    final purchase = widget.type == MovementType.purchase;
    final problem = _ingredient == null
        ? 'Pilih bahan dulu.'
        : quantity == null ||
              quantity < 0 ||
              (quantity == 0 && widget.type != MovementType.opname)
        ? 'Isi jumlahnya.'
        : purchase && (total == null || total <= 0)
        ? 'Isi total belanja.'
        : widget.type == MovementType.waste && _note.text.trim().isEmpty
        ? 'Isi alasan barang dibuang.'
        : null;
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }
    final state = ref.read(accessProvider).value;
    final token = state is SignedIn ? state.employee.token : null;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (token == null) throw const ApiFailure.network();
      await ref.read(apiClientProvider).moveStock(token, {
        'id': _id,
        'ingredient_id': _ingredient,
        'type': widget.type.name,
        'quantity': quantity,
        if (purchase) 'total': total,
        if (purchase) 'account': _account,
        if (_note.text.trim().isNotEmpty) 'note': _note.text.trim(),
      });
      ref.invalidate(inventoryProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${widget.type.label} tersimpan.')),
      );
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

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.type.label)),
    body: InventoryView(
      builder: (context, data) {
        final items = rows(
          data,
          'ingredients',
        ).where((i) => i['is_active'] == true).toList();
        final selected = items.where((i) => i['id'] == _ingredient).firstOrNull;
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                DropdownButtonFormField<String>(
                  key: const ValueKey('ingredient'),
                  initialValue: _ingredient,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Bahan'),
                  items: [
                    for (final i in items)
                      DropdownMenuItem(
                        value: i['id'] as String,
                        child: Text(i['name'] as String),
                      ),
                  ],
                  onChanged: (value) => setState(() => _ingredient = value),
                ),
                if (selected != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      'Stok sekarang ${amountText(selected['stock'] as num)} '
                      '${selected['unit']}',
                      style: const TextStyle(color: redup),
                    ),
                  ),
                const SizedBox(height: 12),
                TextField(
                  key: const ValueKey('quantity'),
                  controller: _quantity,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: widget.type.quantityLabel,
                    suffixText: selected?['unit'] as String?,
                  ),
                ),
                if (widget.type == MovementType.purchase) ...[
                  const SizedBox(height: 12),
                  TextField(
                    key: const ValueKey('total'),
                    controller: _total,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(
                      labelText: 'Total bayar',
                      prefixText: 'Rp ',
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final (value, label) in const [
                        ('cash', 'Dari kas'),
                        ('bank', 'Dari bank'),
                      ])
                        ChoiceChip(
                          label: Text(label),
                          selected: _account == value,
                          onSelected: (_) => setState(() => _account = value),
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 12),
                TextField(
                  key: const ValueKey('note'),
                  controller: _note,
                  maxLength: 200,
                  decoration: InputDecoration(
                    labelText: widget.type == MovementType.waste
                        ? 'Alasan'
                        : 'Catatan (boleh kosong)',
                  ),
                ),
                if (_error != null)
                  Text(_error!, style: const TextStyle(color: merah)),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: _busy ? null : _save,
                  child: const Text('Simpan'),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}
