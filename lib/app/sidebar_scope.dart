import 'package:material_ui/material_ui.dart';

/// Memberi layar di dalam shell cara membuka sidebar. Tombolnya hanya ada bila
/// sidebar sedang tersembunyi (Owner di layar sempit).
class SidebarScope extends InheritedWidget {
  const SidebarScope({super.key, required this.open, required super.child});

  final VoidCallback? open;

  /// Tombol menu untuk kepala layar; kosong bila tidak diperlukan.
  static Widget? button(BuildContext context) {
    final open = context
        .dependOnInheritedWidgetOfExactType<SidebarScope>()
        ?.open;
    if (open == null) return null;
    return IconButton(
      tooltip: 'Menu',
      onPressed: open,
      icon: const Icon(Icons.menu),
    );
  }

  @override
  bool updateShouldNotify(SidebarScope old) =>
      (old.open == null) != (open == null);
}
