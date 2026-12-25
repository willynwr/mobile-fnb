import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/config.dart';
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

/// Foto menu; tanpa foto (atau gagal dimuat) kotak biru muda berikon.
class MenuArt extends StatelessWidget {
  const MenuArt({super.key, required this.item, this.iconSize = 40});

  final MenuItem item;
  final double iconSize;

  @override
  Widget build(BuildContext context) =>
      ProductPhoto(item.image, icon: menuIcon(item), iconSize: iconSize);
}

class ProductPhoto extends StatelessWidget {
  const ProductPhoto(
    this.image, {
    super.key,
    this.icon = Icons.restaurant,
    this.iconSize = 32,
  });

  /// Jalur dari server, misalnya `product-images/abc.jpg`.
  final String? image;
  final IconData icon;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final placeholder = ColoredBox(
      color: biruMuda,
      child: Center(
        child: Icon(icon, size: iconSize, color: biru),
      ),
    );
    final path = image;
    if (path == null) {
      return SizedBox.expand(child: placeholder);
    }
    return Image.network(
      '$apiBaseUrl/api/v1/$path',
      width: double.infinity,
      height: double.infinity,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => placeholder,
    );
  }
}
