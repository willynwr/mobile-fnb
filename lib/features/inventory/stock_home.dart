import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../app/widgets.dart';
import '../../core/format.dart';
import '../finance/finance_widgets.dart';
import '../home/widgets.dart';
import 'inventory.dart';

/// Beranda Manager: nilai stok, yang perlu dibeli, dan pergerakan terakhir.
/// Header dan sidebar digambar oleh kerangka aplikasi.
class StockHome extends ConsumerWidget {
  const StockHome({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    body: Backdrop(
      child: RefreshIndicator(
        onRefresh: () => ref.refresh(inventoryProvider.future),
        child: InventoryView(builder: (context, data) => _body(data)),
      ),
    ),
  );

  Widget _body(Map<String, dynamic> data) {
    final active = rows(
      data,
      'ingredients',
    ).where((i) => i['is_active'] == true).toList();
    final low = active.where((i) => i['low'] == true).toList();
    final total = active.fold<int>(0, (sum, i) => sum + (i['value'] as int));
    final recent = rows(data, 'movements').take(5).toList();

    final toBuy = SectionCard(
      title: 'Perlu dibeli',
      children: [
        if (low.isEmpty)
          const Text('Semua stok aman.', style: TextStyle(color: redup)),
        for (final item in low) IngredientTile(item),
      ],
    );
    final movements = SectionCard(
      title: 'Pergerakan terakhir',
      children: [
        if (recent.isEmpty)
          const Text('Belum ada catatan.', style: TextStyle(color: redup)),
        for (final m in recent) MovementTile(m),
      ],
    );

    return LayoutBuilder(
      builder: (context, constraints) => ListView(
        padding: const EdgeInsets.fromLTRB(16, 16 + headerRadius, 16, 16),
        children: [
          SectionCard(
            title: 'Nilai stok sekarang',
            children: [
              Text(
                rupiah(total),
                style: headline.copyWith(fontSize: 26, color: biruTua),
              ),
              Text(
                '${active.length} bahan · ${low.length} menipis',
                style: const TextStyle(color: redup),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (constraints.maxWidth >= 640)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: toBuy),
                const SizedBox(width: 14),
                Expanded(child: movements),
              ],
            )
          else ...[
            toBuy,
            const SizedBox(height: 14),
            movements,
          ],
        ],
      ),
    );
  }
}

class MovementTile extends StatelessWidget {
  const MovementTile(this.movement, {super.key});

  final Map<String, dynamic> movement;

  @override
  Widget build(BuildContext context) {
    final quantity = movement['quantity'] as num;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(movement['ingredient'] as String),
      subtitle: Text(
        [
          movementLabels[movement['type']] ?? movement['type'] as String,
          movement['date'] as String,
          ?movement['note'] as String?,
        ].join(' · '),
      ),
      trailing: Text(
        '${quantity > 0 ? '+' : ''}${amountText(quantity)} ${movement['unit']}',
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: quantity < 0 ? merah : biruTua,
        ),
      ),
    );
  }
}
