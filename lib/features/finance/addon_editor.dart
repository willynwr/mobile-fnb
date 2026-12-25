import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../app/widgets.dart';
import '../pos/option_icon.dart';

var _lastId = 0;
String _newId(String prefix) =>
    '$prefix-${DateTime.now().microsecondsSinceEpoch}-${_lastId++}';

class AddonOption {
  AddonOption({String? id, String name = '', int price = 0})
    : id = id ?? _newId('opt'),
      name = TextEditingController(text: name),
      price = TextEditingController(text: price == 0 ? '' : '$price');

  final String id;
  final TextEditingController name;
  final TextEditingController price;
}

class AddonGroup {
  AddonGroup({
    String? id,
    String name = '',
    this.required = false,
    this.max = 1,
    List<AddonOption>? options,
  }) : id = id ?? _newId('grp'),
       name = TextEditingController(text: name),
       options = options ?? [AddonOption()];

  factory AddonGroup.fromJson(Map<String, dynamic> json) => AddonGroup(
    id: json['id'] as String,
    name: json['name'] as String,
    required: (json['min'] as int? ?? 0) > 0,
    max: json['max'] as int? ?? 1,
    options: [
      for (final o in (json['options'] as List).cast<Map<String, dynamic>>())
        AddonOption(
          id: o['id'] as String,
          name: o['name'] as String,
          price: o['price_delta'] as int? ?? 0,
        ),
    ],
  );

  final String id;
  final TextEditingController name;
  final List<AddonOption> options;
  bool required;
  int max;

  /// Null bila nama kelompok atau pilihannya belum lengkap.
  Map<String, dynamic>? toJson() {
    final filled = [
      for (final o in options)
        if (o.name.text.trim().isNotEmpty) o,
    ];
    if (name.text.trim().isEmpty || filled.isEmpty) return null;
    return {
      'id': id,
      'name': name.text.trim(),
      'min': required ? 1 : 0,
      'max': max.clamp(1, filled.length),
      'options': [
        for (final o in filled)
          {
            'id': o.id,
            'name': o.name.text.trim(),
            'price_delta': int.tryParse(o.price.text) ?? 0,
          },
      ],
    };
  }
}

/// Atur kelompok add-on produk; `groups` diubah langsung.
class AddonEditor extends StatefulWidget {
  const AddonEditor({super.key, required this.groups});

  final List<AddonGroup> groups;

  @override
  State<AddonEditor> createState() => _AddonEditorState();
}

class _AddonEditorState extends State<AddonEditor> {
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final group in widget.groups) _group(group),
      TextButton.icon(
        onPressed: () => setState(() => widget.groups.add(AddonGroup())),
        icon: const Icon(Icons.add),
        label: const Text('Tambah kelompok add-on'),
      ),
    ],
  );

  Widget _group(AddonGroup group) => Card(
    key: ValueKey(group.id),
    child: Padding(
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: group.name,
                  decoration: const InputDecoration(
                    labelText: 'Nama kelompok (misal Es, Topping)',
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Hapus kelompok',
                icon: const Icon(Icons.delete_outline),
                onPressed: () => setState(() => widget.groups.remove(group)),
              ),
            ],
          ),
          for (final option in group.options)
            Padding(
              key: ValueKey(option.id),
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                children: [
                  ListenableBuilder(
                    listenable: option.name,
                    builder: (_, _) =>
                        Icon(optionIcon(option.name.text), color: biru),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: option.name,
                      decoration: const InputDecoration(labelText: 'Pilihan'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 110,
                    child: MoneyField(
                      controller: option.price,
                      label: 'Tambah harga',
                      onChanged: (_) {},
                    ),
                  ),
                  IconButton(
                    tooltip: 'Hapus pilihan',
                    icon: const Icon(Icons.close),
                    onPressed: () =>
                        setState(() => group.options.remove(option)),
                  ),
                ],
              ),
            ),
          TextButton(
            onPressed: () => setState(() => group.options.add(AddonOption())),
            child: const Text('Tambah pilihan'),
          ),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: const Text('Wajib dipilih'),
            value: group.required,
            onChanged: (v) => setState(() => group.required = v),
          ),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: const Text('Boleh pilih lebih dari satu'),
            value: group.max > 1,
            onChanged: (v) =>
                setState(() => group.max = v ? group.options.length : 1),
          ),
        ],
      ),
    ),
  );
}
