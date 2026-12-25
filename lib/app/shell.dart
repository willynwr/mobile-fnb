import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../features/access/access_controller.dart';
import '../features/home/home_screen.dart';
import '../features/home/owner_content.dart';
import '../features/home/owner_sidebar.dart';
import '../features/home/widgets.dart';
import '../features/orders/orders_screen.dart';
import '../features/pos/catalog.dart';
import '../features/pos/pos_screen.dart';
import '../features/pos/register.dart';
import '../features/pos/sales_sync.dart';
import '../features/pos/settings.dart';
import '../features/profile/profile_screen.dart';
import '../features/shift/shift_screen.dart';
import 'sidebar_scope.dart';
import 'theme.dart';

const tabHome = 0;
const tabPos = 1;
const tabOrders = 2;
const tabShift = 3;
const tabProfile = 4;

class SelectedTab extends Notifier<int> {
  @override
  int build() {
    // Setelah dikunci, karyawan berikutnya mulai dari layar awal lagi.
    ref.watch(accessProvider.select((a) => a.value is SignedIn));
    return tabHome;
  }

  void select(int index) => state = index;
}

final tabProvider = NotifierProvider<SelectedTab, int>(SelectedTab.new);

/// Lebar layar mulai dari sini membuat sidebar Owner menempel di kiri.
// iPad (termasuk mini tegak, 744) dan HP lipat terbuka ikut mendapat sidebar.
const sidebarBreakpoint = 660.0;

/// Kerangka aplikasi setelah masuk. Kasir memakai menu bawah; Owner memakai
/// sidebar.
class CashierShell extends ConsumerWidget {
  const CashierShell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tab = ref.watch(tabProvider);
    // Penjualan yang tertunda dikirim lagi, dan menu diperbarui.
    ref.watch(salesSyncProvider);
    ref.listen(settingsProvider, (_, next) {
      final price = next.value?.price;
      if (price != null) ref.read(registerProvider.notifier).configure(price);
    });
    ref.listen(tabProvider, (_, tab) {
      ref.read(salesSyncProvider.notifier).flush();
      if (tab == tabPos) {
        ref.invalidate(catalogProvider);
        ref.invalidate(settingsProvider);
      }
    });
    final access = ref.watch(accessProvider).value;
    final owner = access is SignedIn && access.employee.can('report.financial')
        ? access
        : null;
    // Manager memakai sidebar yang sama, ditambah menu stok dan kasir.
    final manager = access is SignedIn && access.employee.managesStock
        ? access
        : null;
    final sidebarUser = owner ?? manager;
    // Owner tidak punya layar kasir. Bila kasir sebelumnya meninggalkan salah
    // satu tab itu, Owner tetap melihat Beranda.
    final ownerTab = tab == tabProfile ? tabProfile : tabHome;
    final screens = IndexedStack(
      // Kasir tidak punya Beranda: layar awalnya adalah Kasir.
      index: owner != null
          ? ownerTab
          : manager == null && tab == tabHome
          ? tabPos
          : tab,
      children: [
        const HomeScreen(),
        if (owner == null) ...const [
          PosScreen(),
          OrdersScreen(),
          ShiftScreen(),
        ] else ...const [
          SizedBox.shrink(),
          SizedBox.shrink(),
          SizedBox.shrink(),
        ],
        const ProfileScreen(),
      ],
    );

    if (sidebarUser != null) {
      final wide = MediaQuery.sizeOf(context).width >= sidebarBreakpoint;
      return Scaffold(
        drawer: wide
            ? null
            : Drawer(
                backgroundColor: putih,
                child: OwnerSidebar(
                  session: sidebarUser,
                  tab: owner == null ? tab : ownerTab,
                  inDrawer: true,
                ),
              ),
        body: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          // Disusun dari kanan supaya sidebar digambar paling akhir dan
          // bayangannya tidak tertutup isi layar.
          textDirection: TextDirection.rtl,
          children: [
            // Kunci tetap: isi layar tidak hilang saat HP diputar.
            Expanded(
              key: const ValueKey('screens'),
              child: Builder(
                builder: (context) => SidebarScope(
                  open: wide ? null : () => Scaffold.of(context).openDrawer(),
                  child: OwnerContent(session: sidebarUser, root: screens),
                ),
              ),
            ),
            if (wide)
              SafeArea(
                right: false,
                child: Container(
                  width: MediaQuery.sizeOf(context).width < 900 ? 232 : 264,
                  margin: const EdgeInsets.fromLTRB(
                    floatingGap,
                    floatingGap,
                    0,
                    floatingGap,
                  ),
                  decoration: BoxDecoration(
                    color: putih,
                    borderRadius: BorderRadius.circular(headerRadius),
                    boxShadow: [
                      BoxShadow(
                        color: warnaLogo.withValues(alpha: 0.16),
                        blurRadius: 18,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Material(
                    type: MaterialType.transparency,
                    child: OwnerSidebar(
                      session: sidebarUser,
                      tab: owner == null ? tab : ownerTab,
                      inDrawer: false,
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
    }

    return Scaffold(
      body: screens,
      bottomNavigationBar: NavigationBar(
        // Urutan menu dimulai dari Kasir.
        selectedIndex: tab == tabHome ? 0 : tab - tabPos,
        onDestinationSelected: (i) =>
            ref.read(tabProvider.notifier).select(tabPos + i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.point_of_sale),
            label: 'Kasir',
          ),
          NavigationDestination(icon: Icon(Icons.receipt_long), label: 'Order'),
          NavigationDestination(icon: Icon(Icons.schedule), label: 'Shift'),
          NavigationDestination(icon: Icon(Icons.person), label: 'Profil'),
        ],
      ),
    );
  }
}
