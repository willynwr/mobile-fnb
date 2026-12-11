class ModifierOption {
  const ModifierOption(this.id, this.name, [this.priceDelta = 0]);

  final String id;
  final String name;
  final int priceDelta;
}

class ModifierGroup {
  const ModifierGroup({
    required this.id,
    required this.name,
    required this.options,
    this.min = 0,
    this.max = 1,
  });

  final String id;
  final String name;
  final List<ModifierOption> options;
  final int min;
  final int max;

  bool get required => min > 0;
}

class MenuItem {
  const MenuItem({
    required this.id,
    required this.name,
    required this.category,
    required this.price,
    this.modifierGroups = const [],
  });

  final String id;
  final String name;
  final String category;
  final int price;
  final List<ModifierGroup> modifierGroups;
}

class CartLine {
  const CartLine({
    required this.item,
    this.options = const [],
    this.quantity = 1,
    this.note = '',
  });

  final MenuItem item;
  final List<ModifierOption> options;
  final int quantity;
  final String note;

  int get unitPrice =>
      item.price + options.fold(0, (sum, o) => sum + o.priceDelta);
  int get total => unitPrice * quantity;

  String get optionsLabel => options.map((o) => o.name).join(', ');

  /// Baris dengan kunci sama digabung jumlahnya.
  String get key =>
      '${item.id}|${(options.map((o) => o.id).toList()..sort()).join(',')}|$note';

  CartLine withQuantity(int quantity) =>
      CartLine(item: item, options: options, quantity: quantity, note: note);
}

/// Diskon hanya dari daftar yang dibuat PIC. Rate dalam basis poin (1000 = 10%).
class DiscountPreset {
  const DiscountPreset(this.id, this.name, this.rateBps);

  final String id;
  final String name;
  final int rateBps;
}
