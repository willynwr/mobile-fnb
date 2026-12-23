import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/shell.dart';
import '../../app/theme.dart';
import '../../app/widgets.dart';
import '../../core/format.dart';
import '../access/access_controller.dart';
import '../access/owner_admin_screen.dart';
import '../finance/owner_home.dart';
import '../inventory/stock_home.dart';
import '../pos/payment_screen.dart';
import '../pos/register.dart';
import '../status/status_screen.dart';
import 'widgets.dart';

/// Ringkasan shift dan jalan pintas ke semua pekerjaan kasir.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(registerProvider);
    final access = ref.watch(accessProvider).value;
    final signedIn = access is SignedIn ? access : null;
    // Yang boleh melihat keuangan mendapat Beranda pembukuan.
    if (signedIn?.employee.can('report.financial') ?? false) {
      return OwnerHome(session: signedIn!);
    }

    if (signedIn?.employee.managesStock ?? false) return const StockHome();

    return Scaffold(
      body: UnderHeader(
        header: TopBar(
          business: signedIn?.device.businessName ?? 'CASIER',
          name: signedIn?.employee.displayName ?? 'Kasir',
        ),
        body: Backdrop(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  16,
                  16 + headerRadius,
                  16,
                  16,
                ),
                children: [
                  _Summary(state: state),
                  const SizedBox(height: 14),
                  const _Menu(),
                  const SizedBox(height: 14),
                  _RecentSales(sales: state.sales.take(3).toList()),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.state});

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

/// Grid ikon: empat per baris, mudah dijangkau jempol.
class _Menu extends ConsumerWidget {
  const _Menu();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void tab(int index) => ref.read(tabProvider.notifier).select(index);
    void open(Widget screen) =>
        Navigator.of(context)
            .push(MaterialPageRoute<void>(builder: (_) => screen));

    final items = [
      Shortcut(Icons.add, 'Pesan baru', () => tab(tabPos), primary: true),
      Shortcut(Icons.receipt_long_outlined, 'Order', () => tab(tabOrders)),
      Shortcut(Icons.schedule, 'Shift', () => tab(tabShift)),
      Shortcut(
        Icons.group_outlined,
        'Karyawan',
        () => open(const OwnerAdminScreen()),
      ),
      Shortcut(
        Icons.cloud_done_outlined,
        'Server',
        () => open(const StatusScreen()),
      ),
      Shortcut(
        Icons.lock_outline,
        'Kunci',
        () => ref.read(accessProvider.notifier).lock(),
      ),
    ];

    return ShortcutGrid(items: items);
  }
}

class _RecentSales extends StatelessWidget {
  const _RecentSales({required this.sales});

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
          const Text(
            'Belum ada transaksi. Tekan Pesan baru untuk mulai.',
            style: TextStyle(color: redup),
          ),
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
