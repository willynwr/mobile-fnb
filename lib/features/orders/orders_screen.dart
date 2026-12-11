import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/shell.dart';
import '../../app/theme.dart';
import '../../app/widgets.dart';
import '../../core/format.dart';
import '../pos/payment_screen.dart';
import '../pos/register.dart';

class OrdersScreen extends ConsumerWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(registerProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Order')),
      body: state.sales.isEmpty && state.openBills.isEmpty
          ? const EmptyState('Belum ada order. Transaksi akan muncul di sini.')
          : ListView(
              padding: const EdgeInsets.all(14),
              children: [
                if (state.openBills.isNotEmpty) ...[
                  const Text('Belum dibayar', style: sectionTitle),
                  const SizedBox(height: 8),
                  for (final bill in state.openBills)
                    _OrderTile(
                      icon: Icons.pause,
                      iconBackground: gula,
                      iconColor: ink,
                      title: bill.label,
                      subtitle: '${bill.lines.length} baris item',
                      trailing: 'Lanjutkan',
                      onTap: () {
                        final resumed = ref
                            .read(registerProvider.notifier)
                            .resumeBill(bill);
                        if (resumed) {
                          ref.read(tabProvider.notifier).select(0);
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Tahan atau selesaikan pesanan aktif lebih dulu.',
                              ),
                            ),
                          );
                        }
                      },
                    ),
                  const SizedBox(height: 12),
                ],
                if (state.sales.isNotEmpty) ...[
                  const Text('Sudah dibayar', style: sectionTitle),
                  const SizedBox(height: 8),
                ],
                for (final sale in state.sales)
                  _OrderTile(
                    icon: paymentIcon(sale.method),
                    iconBackground: pandan,
                    iconColor: paper,
                    title: rupiah(sale.totals.total),
                    subtitle:
                        '${sale.number}\nPukul ${clock(sale.time)}, ${sale.method.label}',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => Scaffold(
                          appBar: AppBar(title: const Text('Struk')),
                          body: ListView(
                            padding: const EdgeInsets.all(20),
                            children: [Receipt(sale: sale)],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}

class _OrderTile extends StatelessWidget {
  const _OrderTile({
    required this.icon,
    required this.iconBackground,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.trailing,
  });

  final IconData icon;
  final Color iconBackground;
  final Color iconColor;
  final String title;
  final String subtitle;
  final String? trailing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Material(
      color: paper,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        leading: CircleAvatar(
          radius: 22,
          backgroundColor: iconBackground,
          foregroundColor: iconColor,
          child: Icon(icon),
        ),
        title: Text(
          title,
          style: sectionTitle.copyWith(
            fontFamily: fontFamily,
            fontFeatures: figures,
          ),
        ),
        subtitle: Text(subtitle),
        trailing: trailing == null
            ? const Icon(Icons.chevron_right)
            : Text(
                trailing!,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
        onTap: onTap,
      ),
    ),
  );
}
