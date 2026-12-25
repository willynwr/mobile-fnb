import 'package:material_ui/material_ui.dart';

/// Ikon add-on ditebak dari namanya. Aturan paling atas yang cocok dipakai,
/// jadi "less ice" lebih dulu daripada "ice".
const _rules = <(String, IconData)>[
  (r'tanpa gula|no sugar|less sugar|gula sedikit|kurang gula', Icons.no_food),
  (r'tanpa es|no ice|panas|hot', Icons.local_fire_department),
  (r'less ice|es sedikit|kurang es', Icons.severe_cold),
  (r'\bes\b|ice|dingin', Icons.ac_unit),
  (r'gula|sugar|manis|sirup|syrup|aren|caramel', Icons.cookie),
  (r'tidak pedas|pedas|spicy|sambal|cabai|sedang', Icons.whatshot),
  (r'shot|espresso|esspresso|kopi|coffee', Icons.coffee),
  (r'susu|milk|oat|cream|krim|keju|cheese', Icons.local_drink),
  (r'boba|jelly|pearl|topping', Icons.bubble_chart),
  (r'telur|egg', Icons.egg),
  (r'nasi|rice', Icons.rice_bowl),
  (r'ayam|daging|sosis|bakso|meat|chicken', Icons.lunch_dining),
  (r'large|jumbo|besar|regular|kecil|small|ukuran', Icons.straighten),
];

IconData optionIcon(String name) {
  final text = name.toLowerCase();
  for (final (pattern, icon) in _rules) {
    if (RegExp(pattern).hasMatch(text)) return icon;
  }
  return Icons.add_circle_outline;
}
