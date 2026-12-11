import 'package:flutter_test/flutter_test.dart';
import 'package:fnb_pos/core/format.dart';
import 'package:fnb_pos/features/pos/models.dart';
import 'package:fnb_pos/features/pos/pricing.dart';

const item = MenuItem(id: 'a', name: 'A', category: 'x', price: 18000);
const jelly = ModifierOption('j', 'Jelly', 3000);

void main() {
  const lines = [
    CartLine(item: item, options: [jelly], quantity: 2), // 42.000
  ];

  test('harga modifier ikut dikali jumlah', () {
    expect(calculateTotals(lines).total, 42000);
  });

  test('urutan: diskon, lalu service charge, lalu pajak', () {
    final t = calculateTotals(
      lines,
      discount: const DiscountPreset('d', 'D', 1000),
      config: const PriceConfig(
        serviceBps: 500,
        serviceTaxable: true,
        taxBps: 1000,
      ),
    );
    expect(t.discount, 4200);
    expect(t.service, 1890); // 5% dari 37.800
    expect(t.tax, 3969); // 10% dari 39.690
    expect(t.total, 43659);
  });

  test('service charge tidak kena pajak jika diatur begitu', () {
    final t = calculateTotals(
      lines,
      config: const PriceConfig(serviceBps: 500, taxBps: 1000),
    );
    expect(t.tax, 4200);
    expect(t.total, 48300);
  });

  test('pajak inclusive tidak menambah total', () {
    final t = calculateTotals(
      lines,
      config: const PriceConfig(taxBps: 1000, taxInclusive: true),
    );
    expect(t.tax, 3818); // 42.000 * 10/110 = 3.818,18
    expect(t.total, 42000);
  });

  test('format rupiah', () {
    expect(rupiah(0), 'Rp0');
    expect(rupiah(1250000), 'Rp1.250.000');
    expect(rupiah(-500), '-Rp500');
  });
}
