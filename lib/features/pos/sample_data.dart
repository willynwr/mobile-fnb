// DATA CONTOH. Diganti katalog dari server setelah API katalog dibuat.
import 'models.dart';
import 'pricing.dart';

/// Tarif pajak contoh; tarif asli menunggu konsultan pajak.
const samplePriceConfig = PriceConfig(taxBps: 1000);

const sampleDiscounts = [
  DiscountPreset('d1', 'Karyawan', 1000),
  DiscountPreset('d2', 'Promo hari ini', 500),
];

const _sugar = ModifierGroup(
  id: 'sugar',
  name: 'Level gula',
  min: 1,
  options: [
    ModifierOption('sugar-normal', 'Gula normal'),
    ModifierOption('sugar-less', 'Gula sedikit'),
    ModifierOption('sugar-none', 'Tanpa gula'),
  ],
);

const _ice = ModifierGroup(
  id: 'ice',
  name: 'Es',
  min: 1,
  options: [
    ModifierOption('ice-normal', 'Es normal'),
    ModifierOption('ice-less', 'Es sedikit'),
  ],
);

const _topping = ModifierGroup(
  id: 'topping',
  name: 'Topping',
  max: 2,
  options: [
    ModifierOption('top-jelly', 'Jelly kopi', 3000),
    ModifierOption('top-boba', 'Boba', 4000),
    ModifierOption('top-cream', 'Cream cheese', 5000),
  ],
);

const _spicy = ModifierGroup(
  id: 'spicy',
  name: 'Level pedas',
  min: 1,
  options: [
    ModifierOption('spicy-none', 'Tidak pedas'),
    ModifierOption('spicy-mid', 'Sedang'),
    ModifierOption('spicy-hot', 'Pedas'),
  ],
);

const _extra = ModifierGroup(
  id: 'extra',
  name: 'Tambahan',
  max: 2,
  options: [
    ModifierOption('extra-egg', 'Telur', 5000),
    ModifierOption('extra-rice', 'Nasi', 6000),
  ],
);

const sampleMenu = [
  MenuItem(
    id: 'm1',
    name: 'Es kopi susu',
    category: 'Minuman',
    price: 18000,
    modifierGroups: [_sugar, _ice, _topping],
  ),
  MenuItem(
    id: 'm2',
    name: 'Es teh manis',
    category: 'Minuman',
    price: 8000,
    modifierGroups: [_sugar, _ice],
  ),
  MenuItem(id: 'm3', name: 'Americano', category: 'Minuman', price: 15000),
  MenuItem(id: 'm4', name: 'Air mineral', category: 'Minuman', price: 5000),
  MenuItem(
    id: 'm5',
    name: 'Nasi goreng',
    category: 'Makanan',
    price: 25000,
    modifierGroups: [_spicy, _extra],
  ),
  MenuItem(
    id: 'm6',
    name: 'Mie goreng',
    category: 'Makanan',
    price: 22000,
    modifierGroups: [_spicy, _extra],
  ),
  MenuItem(id: 'm7', name: 'Roti bakar', category: 'Camilan', price: 15000),
  MenuItem(id: 'm8', name: 'Kentang goreng', category: 'Camilan', price: 17000),
  MenuItem(
    id: 'm9',
    name: 'Sewa ruang per jam',
    category: 'Jasa',
    price: 50000,
  ),
];
