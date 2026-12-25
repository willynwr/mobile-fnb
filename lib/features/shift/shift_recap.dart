import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../app/widgets.dart';
import '../../core/format.dart';
import '../home/widgets.dart';
import '../pos/payment_screen.dart';
import '../pos/register.dart';

class ShiftSummary extends StatelessWidget {
  const ShiftSummary({super.key, required this.state});

  final RegisterState state;

  @override
  Widget build(BuildContext context) {
    final cash = state.salesBy(PaymentMethod.cash);
    final total = state.shiftSales.fold(0, (sum, s) => sum + s.totals.total);
    final open = state.shift != null;

    return Container(
      decoration: cardDecoration(),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AccentBar(),
          Padding(
            padding: const EdgeInsets.all(18),
            child: _figures(total, cash, open),
          ),
        ],
      ),
    );
  }

  Widget _figures(int total, int cash, bool open) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const DotLabel('Penjualan shift ini', color: biru),
                const SizedBox(height: 4),
                BigAmount(total, height: 34),
              ],
            ),
          ),
          const SizedBox(width: 12),
          StatBox(
            color: biruMuda,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                const Text(
                  'Transaksi',
                  style: TextStyle(color: redup, fontSize: 13),
                ),
                Text(
                  '${state.shiftSales.length}',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    fontFeatures: figures,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      const SizedBox(height: 14),
      Row(
        children: [
          Expanded(child: StatTile('Tunai', cash, biru)),
          const SizedBox(width: 12),
          Expanded(
            child: StatTile('Non-tunai', total - cash, const Color(0xFF9B93F5)),
          ),
        ],
      ),
      const Divider(height: 28),
      Row(
        children: [
          const Icon(Icons.account_balance_wallet_outlined, color: biru),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              open
                  ? 'Kas di laci: ${rupiah(state.expectedCash)}'
                  : 'Shift belum dibuka',
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontFeatures: figures,
              ),
            ),
          ),
        ],
      ),
    ],
  );
}

class RecentSales extends StatelessWidget {
  const RecentSales({super.key, required this.sales});

  final List<Sale> sales;

  @override
  Widget build(BuildContext context) => Container(
    decoration: cardDecoration(),
    padding: const EdgeInsets.all(18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Transaksi terakhir', style: sectionTitle),
        const SizedBox(height: 10),
        if (sales.isEmpty)
          const Text('Belum ada transaksi.', style: TextStyle(color: redup)),
        for (final sale in sales)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                Icon(paymentIcon(sale.method), color: biru),
                const SizedBox(width: 12),
                Expanded(
                  child: Text('${sale.method.label}, ${clock(sale.time)}'),
                ),
                Text(
                  rupiah(sale.totals.total),
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontFeatures: figures,
                  ),
                ),
              ],
            ),
          ),
      ],
    ),
  );
}
