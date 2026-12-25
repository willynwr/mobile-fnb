import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../app/widgets.dart';
import '../../core/api_client.dart';
import '../../core/format.dart';
import '../access/access_controller.dart';
import '../finance/finance_controller.dart';
import 'inventory.dart';

/// Produk, resep, dan HPP dari server.
final hppProvider = FutureProvider.autoDispose<Map<String, dynamic>>((ref) {
  final state = ref.watch(accessProvider).value;
  final token = state is SignedIn ? state.employee.token : null;
  if (token == null) throw const ApiFailure.network();
  return ref.watch(apiClientProvider).hpp(token);
}, retry: (_, _) => null);

/// Margin dalam persen dari harga jual.
double _percent(int price, int cost) =>
    price == 0 ? 0 : (price - cost) * 100 / price;

/// HPP dan margin tiap produk, dari margin paling tipis.
class HppScreen extends ConsumerWidget {
  const HppScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    appBar: AppBar(title: const Text('HPP produk')),
    body: ref
        .watch(hppProvider)
        .when(
          skipLoadingOnReload: true,
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(financeError(error), textAlign: TextAlign.center),
                TextButton(
                  onPressed: () => ref.invalidate(hppProvider),
                  child: const Text('Coba lagi'),
                ),
              ],
            ),
          ),
          data: (data) => _list(context, ref, data),
        ),
  );

  Widget _list(BuildContext context, WidgetRef ref, Map<String, dynamic> data) {
    final products = [...rows(data, 'products')]
      ..sort(
        (a, b) => _percent(
          a['price'] as int,
          a['cost_price'] as int,
        ).compareTo(_percent(b['price'] as int, b['cost_price'] as int)),
      );
    if (products.isEmpty) {
      return const EmptyState('Belum ada produk.', icon: Icons.restaurant_menu);
    }
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            for (final p in products)
              Card(
                child: ListTile(
                  title: Text(p['name'] as String),
                  subtitle: Text(
                    'Jual ${rupiah(p['price'] as int)} · '
                    'HPP ${rupiah(p['cost_price'] as int)}'
                    '${(p['recipe'] as List).isEmpty ? ' · belum ada resep' : ''}',
                  ),
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        rupiah((p['price'] as int) - (p['cost_price'] as int)),
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: (p['price'] as int) < (p['cost_price'] as int)
                              ? merah
                              : biruTua,
                        ),
                      ),
                      Text(
                        'margin ${_percent(p['price'] as int, p['cost_price'] as int).round()}%',
                        style: const TextStyle(fontSize: 12, color: redup),
                      ),
                    ],
                  ),
                  onTap: () async {
                    final saved = await showDialog<bool>(
                      context: context,
                      builder: (_) => _RecipeForm(
                        product: p,
                        ingredients: rows(data, 'ingredients'),
                      ),
                    );
                    if (saved == true) {
                      ref.invalidate(hppProvider);
                      ref.invalidate(inventoryProvider);
                    }
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Takaran diisi dalam gram/ml walau bahan disimpan per kg/liter.
String _inputUnit(String unit) => switch (unit) {
  'kg' => 'g',
  'liter' => 'ml',
  _ => unit,
};

int _factor(String unit) => unit == 'kg' || unit == 'liter' ? 1000 : 1;

class _Line {
  _Line(this.ingredientId, String text)
    : quantity = TextEditingController(text: text);

  final String ingredientId;
  final TextEditingController quantity;
}

class _RecipeForm extends ConsumerStatefulWidget {
  const _RecipeForm({required this.product, required this.ingredients});

  final Map<String, dynamic> product;
  final List<Map<String, dynamic>> ingredients;

  @override
  ConsumerState<_RecipeForm> createState() => _RecipeFormState();
}

class _RecipeFormState extends ConsumerState<_RecipeForm> {
  late final _byId = {for (final i in widget.ingredients) i['id'] as String: i};
  late final _lines = [
    for (final r in (widget.product['recipe'] as List).cast<Map>())
      _Line(
        r['ingredient_id'] as String,
        amountText(
          (r['quantity'] as num) *
              _factor(_byId[r['ingredient_id']]!['unit'] as String),
        ),
      ),
  ];
  late final _manual = TextEditingController(
    text: '${widget.product['cost_price']}',
  );
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _manual.dispose();
    for (final line in _lines) {
      line.quantity.dispose();
    }
    super.dispose();
  }

  double _cost(_Line line) {
    final ingredient = _byId[line.ingredientId]!;
    return (parseAmount(line.quantity.text) ?? 0) /
        _factor(ingredient['unit'] as String) *
        (ingredient['unit_cost'] as num);
  }

  int get _hpp => _lines.isEmpty
      ? int.tryParse(_manual.text) ?? 0
      : _lines.fold<double>(0, (sum, line) => sum + _cost(line)).round();

  Future<void> _save() async {
    final items = <Map<String, dynamic>>[];
    for (final line in _lines) {
      final quantity = parseAmount(line.quantity.text);
      if (quantity == null || quantity <= 0) {
        setState(() => _error = 'Isi takaran semua bahan.');
        return;
      }
      final unit = _byId[line.ingredientId]!['unit'] as String;
      items.add({
        'ingredient_id': line.ingredientId,
        'quantity': quantity / _factor(unit),
      });
    }
    final state = ref.read(accessProvider).value;
    final token = state is SignedIn ? state.employee.token : null;
    setState(() => _busy = true);
    try {
      if (token == null) throw const ApiFailure.network();
      await ref.read(apiClientProvider).saveRecipe(
        token,
        widget.product['id'] as String,
        {'items': items, if (items.isEmpty) 'cost_price': _hpp},
      );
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
  Widget build(BuildContext context) {
    final price = widget.product['price'] as int;
    final used = {for (final line in _lines) line.ingredientId};
    final available = [
      for (final i in widget.ingredients)
        if (i['is_active'] == true && !used.contains(i['id'])) i,
    ];
    return AlertDialog(
      title: Text(widget.product['name'] as String),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Takaran untuk satu porsi',
                style: TextStyle(color: redup),
              ),
              for (final line in _lines)
                Padding(
                  key: ValueKey(line.ingredientId),
                  padding: const EdgeInsets.only(top: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(_byId[line.ingredientId]!['name'] as String),
                            Text(
                              rupiah(_cost(line).round()),
                              style: const TextStyle(
                                fontSize: 12,
                                color: redup,
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(
                        width: 120,
                        child: TextField(
                          controller: line.quantity,
                          onChanged: (_) => setState(() {}),
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: InputDecoration(
                            suffixText: _inputUnit(
                              _byId[line.ingredientId]!['unit'] as String,
                            ),
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Hapus bahan',
                        icon: const Icon(Icons.close),
                        onPressed: () => setState(() => _lines.remove(line)),
                      ),
                    ],
                  ),
                ),
              if (available.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: DropdownButtonFormField<String>(
                    // Kosong lagi setiap kali satu bahan ditambahkan.
                    key: ValueKey(_lines.length),
                    decoration: const InputDecoration(
                      labelText: 'Tambah bahan',
                    ),
                    items: [
                      for (final i in available)
                        DropdownMenuItem(
                          value: i['id'] as String,
                          child: Text(i['name'] as String),
                        ),
                    ],
                    onChanged: (id) {
                      if (id != null) setState(() => _lines.add(_Line(id, '')));
                    },
                  ),
                ),
              if (_lines.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: TextField(
                    controller: _manual,
                    onChanged: (_) => setState(() {}),
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Harga modal manual (tanpa resep)',
                    ),
                  ),
                ),
              const Divider(height: 24),
              Text('Harga jual ${rupiah(price)} · HPP ${rupiah(_hpp)}'),
              Text(
                'Margin ${rupiah(price - _hpp)} (${_percent(price, _hpp).round()}%)',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: price < _hpp ? merah : biruTua,
                ),
              ),
              if (_error != null)
                Text(_error!, style: const TextStyle(color: merah)),
            ],
          ),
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
}
