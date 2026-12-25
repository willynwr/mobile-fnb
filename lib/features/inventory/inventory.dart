import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/api_client.dart';
import '../../core/format.dart';
import '../access/access_controller.dart';
import '../finance/finance_controller.dart';

/// Data stok dari server: `ingredients` dan `movements`.
final inventoryProvider = FutureProvider.autoDispose<Map<String, dynamic>>((
  ref,
) {
  final state = ref.watch(accessProvider).value;
  final token = state is SignedIn ? state.employee.token : null;
  if (token == null) throw const ApiFailure.network();
  return ref.watch(apiClientProvider).inventory(token);
}, retry: (_, _) => null);

List<Map<String, dynamic>> rows(Map<String, dynamic> data, String key) =>
    (data[key] as List).cast<Map<String, dynamic>>();

/// Jumlah tanpa nol berlebih: 6 atau 3,5.
String amountText(num value) => value
    .toStringAsFixed(3)
    .replaceFirst(RegExp(r'\.?0+$'), '')
    .replaceAll('.', ',');

double? parseAmount(String text) =>
    double.tryParse(text.trim().replaceAll(',', '.'));

const movementLabels = {
  'purchase': 'Belanja',
  'waste': 'Terbuang',
  'opname': 'Opname',
  'sale': 'Terjual',
  'cancel': 'Batal',
};

/// Memuat data stok lalu menampilkannya; gagal bisa dicoba lagi.
class InventoryView extends ConsumerWidget {
  const InventoryView({super.key, required this.builder});

  final Widget Function(BuildContext, Map<String, dynamic>) builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) => ref
      .watch(inventoryProvider)
      .when(
        skipLoadingOnReload: true,
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(financeError(error), textAlign: TextAlign.center),
              TextButton(
                onPressed: () => ref.invalidate(inventoryProvider),
                child: const Text('Coba lagi'),
              ),
            ],
          ),
        ),
        data: (data) => builder(context, data),
      );
}

class IngredientTile extends StatelessWidget {
  const IngredientTile(this.item, {super.key, this.onTap});

  final Map<String, dynamic> item;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final low = item['low'] as bool;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      onTap: onTap,
      title: Text(item['name'] as String),
      subtitle: Text(
        [
          'Minimum ${amountText(item['min_stock'] as num)} ${item['unit']}',
          if (item['is_active'] == false) 'nonaktif',
        ].join(' · '),
      ),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            '${amountText(item['stock'] as num)} ${item['unit']}',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: low ? merah : biruTua,
            ),
          ),
          Text(
            low ? 'Menipis' : rupiah(item['value'] as int),
            style: TextStyle(fontSize: 12, color: low ? merah : redup),
          ),
        ],
      ),
    );
  }
}
