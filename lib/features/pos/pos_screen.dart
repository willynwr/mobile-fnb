import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/shell.dart';
import '../../app/theme.dart';
import '../../app/widgets.dart';
import '../../core/format.dart';
import 'menu_style.dart';
import 'models.dart';
import 'modifier_sheet.dart';
import 'order_slip.dart';
import 'register.dart';
import 'sample_data.dart';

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
    final categories = {for (final m in sampleMenu) m.category};
    final items = sampleMenu
        .where(
          (m) =>
              (_category == null || m.category == _category) &&
              m.name.toLowerCase().contains(_query.trim().toLowerCase()),
        )
        .toList();

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 840;

        final menu = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Header(
              shiftOpen: state.shift != null,
              openBills: state.openBills.length,
              onOpenShift: () => ref.read(tabProvider.notifier).select(2),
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
                              ? (c == null ? pandan : categoryColor(c))
                              : paper,
                        ),
                        onSelected: (_) => setState(() => _category = c),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: items.isEmpty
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
                    const SizedBox(
                      width: 380,
                      child: SafeArea(child: OrderSlip()),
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
      color: pandan,
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(24)),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: 40,
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Kasir',
                        style: headline.copyWith(color: paper),
                      ),
                    ),
                    if (openBills > 0)
                      TextButton.icon(
                        style: TextButton.styleFrom(foregroundColor: gula),
                        onPressed: onOpenBills,
                        icon: const Icon(Icons.pause_circle),
                        label: Text('Open bill ($openBills)'),
                      ),
                    if (!shiftOpen)
                      TextButton(
                        style: TextButton.styleFrom(
                          backgroundColor: gula,
                          foregroundColor: ink,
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
                    style: TextStyle(color: Color(0xFFCFE3D8), fontSize: 13),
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
    final color = categoryColor(item.category);
    return Material(
      color: paper,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: count > 0
            ? BorderSide(color: color, width: 2.5)
            : BorderSide.none,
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
                  if (count > 0)
                    Positioned(
                      top: 8,
                      right: 8,
                      child: CircleAvatar(
                        radius: 15,
                        backgroundColor: gula,
                        foregroundColor: ink,
                        child: Text(
                          '$count',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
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
    );
  }
}
