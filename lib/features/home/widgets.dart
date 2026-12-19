import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/shell.dart';
import '../../app/sidebar_scope.dart';
import '../../app/theme.dart';
import '../../app/widgets.dart';
import '../access/access_controller.dart';

/// Jarak kartu header dan sidebar dari tepi layar lebar.
const floatingGap = 10.0;

/// Lengkung sudut bawah header.
const headerRadius = 24.0;

/// Header di atas isi halaman. Isi mulai dari balik sudut lengkung, supaya di
/// sudut itu terlihat isinya, bukan potongan latar kosong. Beri isi jarak atas
/// sebesar [headerRadius].
class UnderHeader extends StatelessWidget {
  const UnderHeader({super.key, required this.header, required this.body});

  final Widget header;
  final Widget body;

  @override
  Widget build(BuildContext context) => CustomMultiChildLayout(
    delegate: _UnderHeaderLayout(),
    // Urutan ini membuat header digambar paling atas.
    children: [
      LayoutId(
        id: 'body',
        child: MediaQuery.removePadding(
          context: context,
          removeTop: true,
          child: body,
        ),
      ),
      LayoutId(id: 'header', child: header),
    ],
  );
}

class _UnderHeaderLayout extends MultiChildLayoutDelegate {
  @override
  void performLayout(Size size) {
    final header = layoutChild(
      'header',
      BoxConstraints.tightFor(width: size.width)
          .copyWith(maxHeight: size.height),
    );
    positionChild('header', Offset.zero);
    final top = (header.height - headerRadius).clamp(0.0, size.height);
    layoutChild(
      'body',
      BoxConstraints.tight(Size(size.width, size.height - top)),
    );
    positionChild('body', Offset(0, top));
  }

  @override
  bool shouldRelayout(_UnderHeaderLayout oldDelegate) => false;
}

/// Nama usaha di kiri, karyawan yang bertugas di kanan. Owner tidak memakai
/// tombol akun di sini karena akunnya ada di sidebar.
class TopBar extends ConsumerWidget {
  const TopBar({
    super.key,
    required this.business,
    required this.name,
    this.showAccount = true,
  });

  final String business;
  final String name;
  final bool showAccount;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final menu = SidebarScope.button(context);
    // Di layar lebar Owner, header menjadi kartu yang sejajar dengan sidebar.
    final floating = !showAccount && menu == null;
    final card = DecoratedBox(
      decoration: BoxDecoration(
        color: putih,
        borderRadius: floating
            ? BorderRadius.circular(headerRadius)
            : const BorderRadius.vertical(
                bottom: Radius.circular(headerRadius),
              ),
        boxShadow: [
          BoxShadow(
            color: warnaLogo.withValues(alpha: 0.16),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: SafeArea(
          top: !floating,
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 14, 18),
            child: Row(
              children: [
                if (menu != null) ...[
                  IconButtonTheme(
                    data: IconButtonThemeData(
                      style: IconButton.styleFrom(
                        foregroundColor: warnaLogo,
                        backgroundColor: biruMuda,
                        shape: rounded(12),
                      ),
                    ),
                    child: menu,
                  ),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: Column(
                    // Header setinggi isinya saja.
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Gambar dari logo; tulisannya memakai font aplikasi.
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Image.asset(
                            'assets/images/logo_mark.png',
                            height: 30,
                            filterQuality: FilterQuality.medium,
                            excludeFromSemantics: true,
                          ),
                          const SizedBox(width: 8),
                          // Nama panjang dipotong, tidak mendorong header.
                          Flexible(
                            child: Text(
                              business,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 24,
                                height: 1.1,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.3,
                                color: warnaLogo,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Halo, $name',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: warnaLogo,
                        ),
                      ),
                    ],
                  ),
                ),
                if (showAccount)
                  PopupMenuButton<String>(
                    tooltip: 'Akun',
                    onSelected: (value) {
                      if (value == 'lock') {
                        ref.read(accessProvider.notifier).lock();
                      } else {
                        ref.read(tabProvider.notifier).select(tabProfile);
                      }
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(
                        value: 'profile',
                        child: Text('Lihat profil'),
                      ),
                      PopupMenuItem(
                        value: 'lock',
                        child: Text('Ganti karyawan'),
                      ),
                    ],
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(5, 5, 8, 5),
                      decoration: const ShapeDecoration(
                        color: putih,
                        shape: StadiumBorder(),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 17,
                            backgroundColor: biru,
                            foregroundColor: putih,
                            child: Text(
                              name.characters.first.toUpperCase(),
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Icon(Icons.expand_more, size: 20, color: redup),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    // Latar putih, jadi ikon status HP dibuat gelap.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: floating
          ? SafeArea(
              left: false,
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  floatingGap,
                  floatingGap,
                  floatingGap,
                  0,
                ),
                child: card,
              ),
            )
          : card,
    );
  }
}

class DotLabel extends StatelessWidget {
  const DotLabel(this.text, {super.key, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(Icons.circle, size: 10, color: color),
      const SizedBox(width: 8),
      Flexible(
        child: Text(
          text,
          style: const TextStyle(color: redup, fontWeight: FontWeight.w600),
        ),
      ),
    ],
  );
}

class StatBox extends StatelessWidget {
  const StatBox({super.key, required this.child, this.color = latar});

  final Widget child;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    decoration: ShapeDecoration(color: color, shape: rounded(12)),
    child: child,
  );
}

class StatTile extends StatelessWidget {
  const StatTile(this.label, this.amount, this.dot, {super.key});

  final String label;
  final int amount;
  final Color dot;

  @override
  Widget build(BuildContext context) => StatBox(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DotLabel(label, color: dot),
        const SizedBox(height: 2),
        BigAmount(amount, height: 22),
      ],
    ),
  );
}

/// Kartu berisi grid ikon, empat per baris.
class ShortcutGrid extends StatelessWidget {
  const ShortcutGrid({super.key, required this.items});

  final List<Widget> items;

  @override
  Widget build(BuildContext context) => Container(
    decoration: cardDecoration(),
    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 18),
    child: LayoutBuilder(
      builder: (context, constraints) => Wrap(
        runSpacing: 16,
        children: [
          for (final item in items)
            SizedBox(width: constraints.maxWidth / 4, child: item),
        ],
      ),
    ),
  );
}

class Shortcut extends StatelessWidget {
  const Shortcut(
    this.icon,
    this.label,
    this.onTap, {
    super.key,
    this.primary = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool primary;

  @override
  Widget build(BuildContext context) => InkWell(
    customBorder: rounded(18),
    onTap: onTap,
    child: Column(
      children: [
        Material(
          color: primary ? biru : biruMuda,
          shape: rounded(14),
          child: SizedBox.square(
            dimension: 58,
            child: Icon(icon, size: 28, color: primary ? putih : biru),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
        ),
      ],
    ),
  );
}
