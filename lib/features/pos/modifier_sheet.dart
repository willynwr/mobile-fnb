import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/format.dart';
import 'menu_style.dart';
import 'models.dart';
import 'option_icon.dart';

/// Pilih modifier, jumlah, dan catatan. Tidak menampilkan HPP.
Future<CartLine?> showModifierSheet(
  BuildContext context,
  MenuItem item, {
  CartLine? existing,
}) => showModalBottomSheet<CartLine>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  builder: (_) => _ModifierSheet(item: item, existing: existing),
);

class _ModifierSheet extends StatefulWidget {
  const _ModifierSheet({required this.item, this.existing});

  final MenuItem item;
  final CartLine? existing;

  @override
  State<_ModifierSheet> createState() => _ModifierSheetState();
}

class _ModifierSheetState extends State<_ModifierSheet> {
  late final Set<String> _selected = {
    ...?widget.existing?.options.map((o) => o.id),
  };
  late int _quantity = widget.existing?.quantity ?? 1;
  late final _note = TextEditingController(text: widget.existing?.note ?? '');

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  int _countIn(ModifierGroup g) =>
      g.options.where((o) => _selected.contains(o.id)).length;

  void _toggle(ModifierGroup group, ModifierOption option) {
    setState(() {
      if (_selected.contains(option.id)) {
        _selected.remove(option.id);
      } else if (group.max == 1) {
        _selected.removeAll(group.options.map((o) => o.id));
        _selected.add(option.id);
      } else if (_countIn(group) < group.max) {
        _selected.add(option.id);
      }
    });
  }

  CartLine get _line => CartLine(
    item: widget.item,
    options: [
      for (final g in widget.item.modifierGroups)
        for (final o in g.options)
          if (_selected.contains(o.id)) o,
    ],
    quantity: _quantity,
    note: _note.text.trim(),
  );

  @override
  Widget build(BuildContext context) {
    final missing = widget.item.modifierGroups
        .where((g) => _countIn(g) < g.min)
        .firstOrNull;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              children: [
                Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: SizedBox.square(
                        dimension: 64,
                        child: MenuArt(item: widget.item, iconSize: 32),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(widget.item.name, style: headline),
                          Text(
                            rupiah(widget.item.price),
                            style: const TextStyle(color: redup),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                for (final group in widget.item.modifierGroups) ...[
                  const SizedBox(height: 20),
                  Text(group.name, style: sectionTitle),
                  Text(
                    group.required
                        ? 'Wajib pilih ${group.min}'
                        : 'Opsional, maksimal ${group.max}',
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final option in group.options)
                        FilterChip(
                          // Ikon tetap tampil; yang terpilih ditandai warna.
                          showCheckmark: false,
                          avatar: Icon(
                            optionIcon(option.name),
                            size: 18,
                            color: _selected.contains(option.id) ? biru : redup,
                          ),
                          label: Text(
                            option.priceDelta == 0
                                ? option.name
                                : '${option.name} +${rupiah(option.priceDelta)}',
                          ),
                          selected: _selected.contains(option.id),
                          onSelected:
                              group.max > 1 &&
                                  !_selected.contains(option.id) &&
                                  _countIn(group) >= group.max
                              ? null
                              : (_) => _toggle(group, option),
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 20),
                TextField(
                  controller: _note,
                  maxLength: 100,
                  decoration: const InputDecoration(labelText: 'Catatan'),
                ),
                Row(
                  children: [
                    const Expanded(child: Text('Jumlah')),
                    IconButton.outlined(
                      tooltip: 'Kurangi',
                      onPressed: _quantity > 1
                          ? () => setState(() => _quantity--)
                          : null,
                      icon: const Icon(Icons.remove),
                    ),
                    SizedBox(
                      width: 48,
                      child: Text(
                        '$_quantity',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    IconButton.outlined(
                      tooltip: 'Tambah',
                      onPressed: () => setState(() => _quantity++),
                      icon: const Icon(Icons.add),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: payButtonStyle,
                onPressed: missing != null
                    ? null
                    : () => Navigator.pop(context, _line),
                child: Text(
                  missing != null
                      ? 'Pilih ${missing.name.toLowerCase()} dulu'
                      : '${widget.existing == null ? 'Tambah' : 'Simpan'} ${rupiah(_line.total)}',
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
