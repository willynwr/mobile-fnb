import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../features/orders/orders_screen.dart';
import '../features/pos/pos_screen.dart';
import '../features/profile/profile_screen.dart';
import '../features/shift/shift_screen.dart';

class SelectedTab extends Notifier<int> {
  @override
  int build() => 0;

  void select(int index) => state = index;
}

final tabProvider = NotifierProvider<SelectedTab, int>(SelectedTab.new);

/// Navigasi kasir: POS, Order, Shift, Profil.
class CashierShell extends ConsumerWidget {
  const CashierShell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tab = ref.watch(tabProvider);
    return Scaffold(
      body: IndexedStack(
        index: tab,
        children: const [
          PosScreen(),
          OrdersScreen(),
          ShiftScreen(),
          ProfileScreen(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: ref.read(tabProvider.notifier).select,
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
