import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/widgets.dart';
import '../../core/api_client.dart';
import '../access/access_controller.dart';
import '../finance/finance_controller.dart';
import 'inventory.dart';

const _units = ['g', 'kg', 'ml', 'liter', 'pcs', 'pack'];

/// Daftar bahan baku: tambah, ubah nama, satuan, dan batas minimum.
class IngredientsScreen extends ConsumerWidget {
  const IngredientsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    Future<void> edit([Map<String, dynamic>? item]) async {
      final saved = await showDialog<bool>(
        context: context,
        builder: (_) => _IngredientForm(item: item),
      );
      if (saved == true) ref.invalidate(inventoryProvider);
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Bahan baku')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: edit,
        icon: const Icon(Icons.add),
        label: const Text('Tambah bahan'),
      ),
      body: InventoryView(
        builder: (context, data) {
          final items = rows(data, 'ingredients');
          if (items.isEmpty) {
            return const EmptyState(
              'Belum ada bahan baku.',
              icon: Icons.kitchen_outlined,
            );
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
            children: [
              for (final item in items)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: IngredientTile(item, onTap: () => edit(item)),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _IngredientForm extends ConsumerStatefulWidget {
  const _IngredientForm({this.item});

  final Map<String, dynamic>? item;

  @override
  ConsumerState<_IngredientForm> createState() => _IngredientFormState();
}

class _IngredientFormState extends ConsumerState<_IngredientForm> {
  late final _name = TextEditingController(
    text: widget.item?['name'] as String? ?? '',
  );
  late final _min = TextEditingController(
    text: widget.item == null
        ? ''
        : amountText(widget.item!['min_stock'] as num),
  );
  late String _unit = widget.item?['unit'] as String? ?? _units.first;
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _min.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final min = _min.text.trim().isEmpty ? 0.0 : parseAmount(_min.text);
    if (_name.text.trim().isEmpty || min == null || min < 0) {
      setState(() => _error = 'Isi nama dan batas minimum dengan benar.');
      return;
    }
    final state = ref.read(accessProvider).value;
    final token = state is SignedIn ? state.employee.token : null;
    setState(() => _busy = true);
    try {
      if (token == null) throw const ApiFailure.network();
      await ref.read(apiClientProvider).saveIngredient(token, {
        'name': _name.text.trim(),
        'unit': _unit,
        'min_stock': min,
      }, id: widget.item?['id'] as String?);
      if (mounted) Navigator.of(context).pop(true);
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
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.item == null ? 'Tambah bahan' : 'Ubah bahan'),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _name,
            decoration: const InputDecoration(labelText: 'Nama bahan'),
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            initialValue: _unit,
            decoration: const InputDecoration(labelText: 'Satuan'),
            items: [
              for (final unit in _units)
                DropdownMenuItem(value: unit, child: Text(unit)),
            ],
            onChanged: (value) => _unit = value ?? _unit,
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _min,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: 'Batas minimum',
              errorText: _error,
              errorMaxLines: 3,
            ),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Batal'),
      ),
      FilledButton(
        onPressed: _busy ? null : _save,
        child: const Text('Simpan'),
      ),
    ],
  );
}
