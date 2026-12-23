import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../access/access_controller.dart';
import 'widgets.dart';

/// Navigasi di area isi Owner. Header dan sidebar berada di luarnya, jadi tetap
/// tampil saat menu dibuka.
class OwnerNav {
  final key = GlobalKey<NavigatorState>();

  /// Menu sidebar yang sedang terbuka; null berarti Beranda atau Profil.
  final menu = ValueNotifier<String?>(null);

  late final observer = _MenuObserver(menu);

  /// Membuka layar menu. Layar menu sebelumnya ditutup, tidak ditumpuk.
  void open(String label, Widget screen) =>
      key.currentState?.pushAndRemoveUntil(
        MaterialPageRoute<void>(
          settings: RouteSettings(name: label),
          builder: (_) => screen,
        ),
        (route) => route.isFirst,
      );

  /// Kembali ke Beranda atau Profil.
  void closeAll() => key.currentState?.popUntil((route) => route.isFirst);
}

// Ikut dibuang saat terkunci, jadi sorotan menu tidak terbawa ke sesi berikut.
final ownerNavProvider = Provider.autoDispose<OwnerNav>((ref) => OwnerNav());

class _MenuObserver extends NavigatorObserver {
  _MenuObserver(this.menu);

  final ValueNotifier<String?> menu;

  // Dialog dan lembar bawah tidak mengubah menu yang tersorot.
  void _show(Route<dynamic>? route) {
    if (route is PageRoute) {
      menu.value = route.isFirst ? null : route.settings.name;
    }
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (previousRoute != null) _show(route);
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is PageRoute) _show(previousRoute);
  }
}

/// Header di atas, di bawahnya Beranda dan layar yang dibuka dari sidebar.
class OwnerContent extends ConsumerWidget {
  const OwnerContent({super.key, required this.session, required this.root});

  final SignedIn session;

  /// Beranda atau Profil.
  final Widget root;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final nav = ref.watch(ownerNavProvider);
    return Scaffold(
      body: UnderHeader(
        header: TopBar(
          business: session.device.businessName,
          name: session.employee.displayName,
          showAccount: false,
        ),
        // Tombol kembali Android menutup layar menu lebih dulu.
        body: NavigatorPopHandler<void>(
          onPopWithResult: (_) => nav.key.currentState?.maybePop(),
          // Bagian atas area isi tertutup lengkung header; semua layar di
          // dalamnya diberi jarak aman sebesar itu.
          child: Builder(
            builder: (context) => ColoredBox(
              color: latar,
              child: MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  padding: MediaQuery.paddingOf(context)
                      .copyWith(top: headerRadius),
                ),
                child: Navigator(
                  key: nav.key,
                  observers: [nav.observer],
                  // Halaman dasar mengikuti [root] yang terbaru.
                  pages: [MaterialPage<void>(child: root)],
                  onDidRemovePage: (_) {},
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
