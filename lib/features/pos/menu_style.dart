import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import 'models.dart';

/// Warna menandai kategori, supaya menu bisa dicari sekilas.
Color categoryColor(String category) => switch (category) {
  'Minuman' => es,
  'Makanan' => sambal,
  'Camilan' => karamel,
  'Jasa' => ubi,
  _ => pandan,
};

IconData menuIcon(MenuItem item) => switch (item.id) {
  'm1' || 'm3' => Icons.local_cafe,
  'm2' => Icons.local_drink,
  'm4' => Icons.water_drop,
  'm5' => Icons.rice_bowl,
  'm6' => Icons.ramen_dining,
  'm7' => Icons.bakery_dining,
  'm8' => Icons.fastfood,
  'm9' => Icons.meeting_room,
  _ => Icons.restaurant,
};

/// Kotak berwarna dengan ikon, pengganti foto menu.
class MenuArt extends StatelessWidget {
  const MenuArt({super.key, required this.item, this.iconSize = 40});

  final MenuItem item;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final color = categoryColor(item.category);
    return ColoredBox(
      color: color.withValues(alpha: 0.13),
      child: Center(
        child: Icon(menuIcon(item), size: iconSize, color: color),
      ),
    );
  }
}
