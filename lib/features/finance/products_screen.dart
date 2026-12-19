import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../app/widgets.dart';
import '../../core/api_client.dart';
import '../../core/format.dart';
import '../access/access_controller.dart';
import 'finance_controller.dart';

String? _token(Ref ref) {
  final state = ref.watch(accessProvider).value;
  return state is SignedIn ? state.employee.token : null;
}

final _productsProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) {
      final token = _token(ref);
      if (token == null) throw const ApiFailure.network();
      return ref.watch(apiClientProvider).products(token);
    }, retry: (_, _) => null);

/// Daftar produk Owner: harga jual dan harga modal yang dipakai kasir.
class ProductsScreen extends ConsumerWidget {
  const ProductsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(_productsProvider);

    Future<void> edit([Map<String, dynamic>? product]) async {
      final saved = await showDialog<bool>(
        context: context,
        builder: (_) => _ProductForm(product: product),
      );
      if (saved == true) ref.invalidate(_productsProvider);
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Produk')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: edit,
        icon: const Icon(Icons.add),
        label: const Text('Tambah produk'),
      ),
      body: data.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(child: Text(financeError(error))),
        data: (products) => products.isEmpty
            ? const EmptyState(
                'Belum ada produk. Tambahkan supaya muncul di kasir.',
                icon: Icons.inventory_2_outlined,
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                children: [
                  for (final p in products)
                    Card(
                      child: ListTile(
                        title: Text(p['name'] as String),
                        subtitle: Text(
                          [
                            p['category'] as String,
                            'modal ${rupiah(p['cost_price'] as int? ?? 0)}',
                            if (p['is_active'] == false) 'tidak dijual',
                          ].join(' · '),
                          style: const TextStyle(color: redup),
                        ),
                        trailing: Text(
                          rupiah(p['price'] as int),
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontFeatures: figures,
                          ),
                        ),
                        onTap: () => edit(p),
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}

class _ProductForm extends ConsumerStatefulWidget {
  const _ProductForm({this.product});

  final Map<String, dynamic>? product;

  @override
  ConsumerState<_ProductForm> createState() => _ProductFormState();
}

class _ProductFormState extends ConsumerState<_ProductForm> {
  late final _name = TextEditingController(
    text: widget.product?['name'] as String?,
  );
  late final _category = TextEditingController(
    text: widget.product?['category'] as String?,
  );
  late final _price = TextEditingController(
    text: widget.product?['price']?.toString(),
  );
  late final _cost = TextEditingController(
    text: widget.product?['cost_price']?.toString(),
  );
  late bool _active = widget.product?['is_active'] as bool? ?? true;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _category.dispose();
    _price.dispose();
    _cost.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final price = int.tryParse(_price.text);
    if (_name.text.trim().isEmpty ||
        _category.text.trim().isEmpty ||
        price == null) {
      setState(() => _error = 'Isi nama, kategori, dan harga jual.');
      return;
    }
    final access = ref.read(accessProvider).value;
    final token = access is SignedIn ? access.employee.token : null;
    if (token == null) return;
    setState(() => _saving = true);
    try {
      await ref.read(apiClientProvider).saveProduct(token, {
        'name': _name.text.trim(),
        'category': _category.text.trim(),
        'price': price,
        'cost_price': int.tryParse(_cost.text) ?? 0,
        if (widget.product != null) 'is_active': _active,
      }, id: widget.product?['id'] as String?);
      if (mounted) Navigator.of(context).pop(true);
    } on ApiFailure catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = financeError(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.product == null ? 'Tambah produk' : 'Ubah produk'),
    scrollable: true,
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TextField(
          controller: _name,
          decoration: const InputDecoration(labelText: 'Nama'),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _category,
          decoration: const InputDecoration(labelText: 'Kategori'),
        ),
        const SizedBox(height: 10),
        MoneyField(controller: _price, label: 'Harga jual', onChanged: (_) {}),
        const SizedBox(height: 10),
        MoneyField(controller: _cost, label: 'Harga modal', onChanged: (_) {}),
        if (widget.product != null)
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: const Text('Dijual di kasir'),
            value: _active,
            onChanged: (v) => setState(() => _active = v),
          ),
        if (_error != null)
          Text(
            _error!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Batal'),
      ),
      FilledButton(
        onPressed: _saving ? null : _save,
        child: const Text('Simpan'),
      ),
    ],
  );
}
