import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import 'models.dart';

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

/// Kotak biru muda dengan ikon, pengganti foto menu.
class MenuArt extends StatelessWidget {
  const MenuArt({super.key, required this.item, this.iconSize = 40});

  final MenuItem item;
  final double iconSize;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: biruMuda,
    child: Center(
      child: Icon(menuIcon(item), size: iconSize, color: biru),
    ),
  );
}
