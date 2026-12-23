import 'package:material_ui/material_ui.dart';

import '../../app/widgets.dart';
import 'inventory.dart';
import 'stock_home.dart';

/// Seratus pergerakan stok terakhir.
class StockHistoryScreen extends StatelessWidget {
  const StockHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Riwayat stok')),
    body: InventoryView(
      builder: (context, data) {
        final movements = rows(data, 'movements');
        return movements.isEmpty
            ? const EmptyState('Belum ada catatan.', icon: Icons.history)
            : ListView(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [for (final m in movements) MovementTile(m)],
              );
      },
    ),
  );
}
