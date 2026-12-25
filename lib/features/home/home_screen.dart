import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../access/access_controller.dart';
import '../finance/owner_home.dart';
import '../inventory/stock_home.dart';

/// Beranda Owner dan Manager. Kasir tidak punya Beranda; ia langsung ke Kasir.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final access = ref.watch(accessProvider).value;
    final signedIn = access is SignedIn ? access : null;
    // Yang boleh melihat keuangan mendapat Beranda pembukuan.
    if (signedIn?.employee.can('report.financial') ?? false) {
      return OwnerHome(session: signedIn!);
    }
    if (signedIn?.employee.managesStock ?? false) return const StockHome();

    return const SizedBox.shrink();
  }
}
