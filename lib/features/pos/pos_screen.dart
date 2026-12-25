import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/shell.dart';
import '../../app/theme.dart';
import '../../app/widgets.dart';
import '../../core/format.dart';
import 'menu_style.dart';
import 'catalog.dart';
import 'models.dart';
import 'modifier_sheet.dart';
import 'order_slip.dart';
import 'register.dart';

class PosScreen extends ConsumerStatefulWidget {
  const PosScreen({super.key});

  @override
  ConsumerState<PosScreen> createState() => _PosScreenState();
}

class _PosScreenState extends ConsumerState<PosScreen> {
  String _query = '';
  String? _category;

  Future<void> _pick(MenuItem item) async {
    final register = ref.read(registerProvider.notifier);
    if (item.modifierGroups.isEmpty) {
      register.addLine(CartLine(item: item));
      return;
    }
    final line = await showModifierSheet(context, item);
    if (line != null) register.addLine(line);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(registerProvider);
    final catalog = ref.watch(catalogProvider);
    final menuItems = catalog.value ?? const <MenuItem>[];
    final categories = {for (final m in menuItems) m.category};
    final items = menuItems
        .where(
          (m) =>
              (_category == null || m.category == _category) &&
              m.name.toLowerCase().contains(_query.trim().toLowerCase()),
        )
        .toList();

    return LayoutBuilder(
      builder: (context, constraints) {
        // Tablet, tegak maupun mendatar, menampilkan keranjang di samping.
        final wide =
            constraints.maxWidth >= 840 ||
            (constraints.maxWidth >= 580 && constraints.maxHeight >= 500);
        final slipWidth = constraints.maxWidth >= 840 ? 360.0 : 290.0;

        final menu = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Header(
              shiftOpen: state.shift != null,
              openBills: state.openBills.length,
              onOpenShift: () =>
                  ref.read(tabProvider.notifier).select(tabShift),
              onOpenBills: () => showOpenBills(context, ref),
              onSearch: (v) => setState(() => _query = v),
            ),
            SizedBox(
              height: 60,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                children: [
                  for (final c in <String?>[null, ...categories])
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(c ?? 'Semua'),
                        selected: _category == c,
                        showCheckmark: false,
                        color: WidgetStateProperty.resolveWith(
                          (states) => states.contains(WidgetState.selected)
                              ? biru
                              : putih,
                        ),
                        onSelected: (_) => setState(() => _category = c),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: catalog.isLoading && menuItems.isEmpty
                  ? const Center(child: CircularProgressIndicator())
                  : catalog.hasError && menuItems.isEmpty
                  ? Center(
                      child: TextButton.icon(
                        onPressed: () => ref.invalidate(catalogProvider),
                        icon: const Icon(Icons.refresh),
                        label: const Text(
                          'Menu gagal dimuat. Sambungkan internet lalu ketuk.',
                        ),
                      ),
                    )
                  : items.isEmpty
                  ? const EmptyState(
                      'Menu tidak ditemukan. Coba kata lain.',
                      icon: Icons.search_off,
                    )
                  : GridView.builder(
                      padding: const EdgeInsets.fromLTRB(14, 4, 14, 14),
                      gridDelegate:
                          const SliverGridDelegateWithMaxCrossAxisExtent(
                            maxCrossAxisExtent: 220,
                            mainAxisExtent: 148,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                          ),
                      itemCount: items.length,
                      itemBuilder: (_, i) => _MenuTile(
                        item: items[i],
                        count: state.lines
                            .where((l) => l.item.id == items[i].id)
                            .fold(0, (sum, l) => sum + l.quantity),
                        onTap: () => _pick(items[i]),
                      ),
                    ),
            ),
          ],
        );

        return Scaffold(
          body: wide
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: menu),
                    SizedBox(
                      width: slipWidth,
                      child: const SafeArea(child: OrderSlip()),
                    ),
                  ],
                )
              : menu,
          bottomNavigationBar: wide || state.lines.isEmpty
              ? null
              : Padding(
                  padding: const EdgeInsets.fromLTRB(14, 4, 14, 12),
                  child: FilledButton(
                    style: payButtonStyle,
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const OrderPage(),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.shopping_bag),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text('Lihat pesanan (${state.itemCount})'),
                        ),
                        Text(
                          rupiah(state.totals.total),
                          style: const TextStyle(
                            fontSize: 18,
                            fontFeatures: figures,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
        );
      },
    );
  }
}

/// Papan atas kasir: judul, status shift, dan pencarian.
class _Header extends StatelessWidget {
  const _Header({
    required this.shiftOpen,
    required this.openBills,
    required this.onOpenShift,
    required this.onOpenBills,
    required this.onSearch,
  });

  final bool shiftOpen;
  final int openBills;
  final VoidCallback onOpenShift;
  final VoidCallback onOpenBills;
  final ValueChanged<String> onSearch;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: putih,
      elevation: 0,
      shadowColor: bayang,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: 40,
                child: Row(
                  children: [
                    Expanded(child: Text('Kasir', style: headline)),
                    if (openBills > 0)
                      TextButton.icon(
                        style: TextButton.styleFrom(foregroundColor: jingga),
                        onPressed: onOpenBills,
                        icon: const Icon(Icons.pause_circle),
                        label: Text('Open bill ($openBills)'),
                      ),
                    if (!shiftOpen)
                      TextButton(
                        style: TextButton.styleFrom(
                          backgroundColor: biru,
                          foregroundColor: putih,
                          textStyle: const TextStyle(
                            fontFamily: fontFamily,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        onPressed: onOpenShift,
                        child: const Text('Buka shift'),
                      ),
                  ],
                ),
              ),
              if (!shiftOpen)
                const Padding(
                  padding: EdgeInsets.only(top: 2),
                  child: Text(
                    'Shift belum dibuka, bayaran belum bisa diterima.',
                    style: TextStyle(color: redup, fontSize: 13),
                  ),
                ),
              const SizedBox(height: 12),
              TextField(
                onChanged: onSearch,
                decoration: const InputDecoration(
                  hintText: 'Cari menu',
                  prefixIcon: Icon(Icons.search),
                  isDense: true,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({
    required this.item,
    required this.count,
    required this.onTap,
  });

  final MenuItem item;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final picked = count > 0;
    return DecoratedBox(
      decoration: ShapeDecoration(
        shape: rounded(18),
        shadows: softShadow(picked ? 1 : 0.6),
      ),
      child: Material(
        color: putih,
        shape: rounded(
          18,
          BorderSide(color: picked ? biru : garis, width: picked ? 2 : 1),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    MenuArt(item: item, iconSize: 38),
                    if (picked)
                      Positioned(
                        top: 8,
                        left: 8,
                        child: Material(
                          color: biru,
                          shape: rounded(10),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 3,
                            ),
                            child: Text(
                              '$count',
                              style: const TextStyle(
                                color: putih,
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                fontFeatures: figures,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 9, 12, 11),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: redup,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      rupiah(item.price),
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                        fontFeatures: figures,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
