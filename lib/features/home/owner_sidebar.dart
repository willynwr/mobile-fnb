import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/shell.dart';
import '../../app/theme.dart';
import '../access/access_controller.dart';
import '../access/owner_admin_screen.dart';
import '../finance/products_screen.dart';
import '../finance/profit_screen.dart';
import '../finance/sales_screen.dart';
import '../finance/settings_screen.dart';
import '../finance/shifts_screen.dart';
import '../finance/cashflow_screen.dart';
import '../finance/entry_form.dart';
import '../finance/models.dart';
import '../inventory/history_screen.dart';
import '../inventory/hpp_screen.dart';
import '../inventory/ingredients_screen.dart';
import '../inventory/movement_form.dart';
import 'owner_content.dart';

/// Menu samping. Owner: pembukuan, laporan, dan usaha (tanpa kasir).
/// Manager: stok dan kasir.
class OwnerSidebar extends ConsumerWidget {
  const OwnerSidebar({
    super.key,
    required this.session,
    required this.tab,
    required this.inDrawer,
  });

  final SignedIn session;

  /// Layar yang sedang tampil.
  final int tab;

  /// Sebagai laci yang harus ditutup setelah memilih, atau menempel di kiri.
  final bool inDrawer;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void run(VoidCallback action) {
      if (inDrawer) Scaffold.of(context).closeDrawer();
      action();
    }

    final nav = ref.watch(ownerNavProvider);

    void select(int index) => run(() {
      nav.closeAll();
      ref.read(tabProvider.notifier).select(index);
    });

    Widget highlight(Widget Function(String? open) builder) =>
        ValueListenableBuilder<String?>(
          valueListenable: nav.menu,
          builder: (_, open, _) => builder(open),
        );

    Widget tabItem(IconData icon, String label, int index) => highlight(
      (open) => _Item(
        icon,
        label,
        selected: open == null && tab == index,
        onTap: () => select(index),
      ),
    );

    Widget screenItem(IconData icon, String label, Widget screen) => highlight(
      (open) => _Item(
        icon,
        label,
        selected: open == label,
        onTap: () => run(() => nav.open(label, screen)),
      ),
    );

    Widget entryItem(IconData icon, FinanceType type) =>
        screenItem(icon, type.label, EntryForm(type: type));

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Akun yang sedang masuk; ketuk untuk membuka profil.
            ListTile(
              key: const ValueKey('account'),
              contentPadding: const EdgeInsets.symmetric(horizontal: 12),
              shape: rounded(12),
              selected: tab == tabProfile,
              selectedTileColor: biruMuda,
              leading: CircleAvatar(
                backgroundColor: biru,
                foregroundColor: putih,
                child: Text(
                  session.employee.displayName.characters.first.toUpperCase(),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              title: Text(
                session.employee.displayName,
                style: const TextStyle(
                  color: teks,
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: Text(
                session.employee.roleName,
                style: const TextStyle(color: redup),
              ),
              trailing: const Icon(Icons.chevron_right, color: redup),
              onTap: () => select(tabProfile),
            ),
            const Divider(height: 12),
            tabItem(Icons.dashboard_outlined, 'Beranda', tabHome),
            if (session.employee.managesStock) ...[
              const _Group('Stok'),
              screenItem(
                Icons.kitchen_outlined,
                'Bahan baku',
                const IngredientsScreen(),
              ),
              screenItem(
                Icons.inventory_2_outlined,
                'Produk',
                const ProductsScreen(),
              ),
              screenItem(
                Icons.calculate_outlined,
                'HPP produk',
                const HppScreen(),
              ),
              for (final (icon, type) in const [
                (Icons.shopping_cart_outlined, MovementType.purchase),
                (Icons.delete_outline, MovementType.waste),
                (Icons.fact_check_outlined, MovementType.opname),
              ])
                screenItem(icon, type.label, MovementForm(type: type)),
              screenItem(
                Icons.history,
                'Riwayat stok',
                const StockHistoryScreen(),
              ),
              const _Group('Kasir'),
              tabItem(Icons.point_of_sale, 'Kasir', tabPos),
              tabItem(Icons.receipt_long, 'Order', tabOrders),
              tabItem(Icons.schedule, 'Shift', tabShift),
            ] else ...[
              const _Group('Pembukuan'),
              entryItem(Icons.payments_outlined, FinanceType.expense),
              entryItem(Icons.add_card, FinanceType.income),
              entryItem(Icons.savings_outlined, FinanceType.capitalIn),
              entryItem(Icons.person_remove_outlined, FinanceType.ownerDraw),
              entryItem(Icons.swap_horiz, FinanceType.transfer),
              screenItem(
                Icons.receipt_long_outlined,
                'Arus kas',
                const CashflowScreen(),
              ),
              const _Group('Laporan'),
              screenItem(Icons.trending_up, 'Laba rugi', const ProfitScreen()),
              screenItem(
                Icons.receipt_long_outlined,
                'Penjualan',
                const SalesScreen(),
              ),
              screenItem(Icons.schedule, 'Shift', const ShiftsScreen()),
              const _Group('Usaha'),
              screenItem(
                Icons.settings_outlined,
                'Pengaturan',
                const SettingsScreen(),
              ),
              screenItem(
                Icons.inventory_2_outlined,
                'Produk',
                const ProductsScreen(),
              ),
              screenItem(
                Icons.group_outlined,
                'Karyawan',
                const OwnerAdminScreen(),
              ),
            ],
            _Item(
              Icons.lock_outline,
              'Kunci',
              onTap: () => run(() => ref.read(accessProvider.notifier).lock()),
            ),
          ],
        ),
      ),
    );
  }
}

class _Group extends StatelessWidget {
  const _Group(this.title);

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(12, 16, 12, 4),
    child: Text(
      title,
      style: const TextStyle(
        color: redup,
        fontSize: 13,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}

class _Item extends StatelessWidget {
  const _Item(
    this.icon,
    this.label, {
    required this.onTap,
    this.selected = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) => ListTile(
    dense: true,
    visualDensity: VisualDensity.compact,
    shape: rounded(12),
    selected: selected,
    selectedColor: biruTua,
    selectedTileColor: biruMuda,
    iconColor: biru,
    leading: Icon(icon),
    title: Text(
      label,
      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
    ),
    onTap: onTap,
  );
}
