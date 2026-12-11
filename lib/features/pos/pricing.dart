import 'models.dart';

class PriceConfig {
  const PriceConfig({
    this.serviceBps = 0,
    this.serviceTaxable = false,
    this.taxBps = 0,
    this.taxInclusive = false,
  });

  final int serviceBps;
  final bool serviceTaxable;
  final int taxBps;
  final bool taxInclusive;
}

class Totals {
  const Totals({
    required this.subtotal,
    required this.discount,
    required this.service,
    required this.tax,
    required this.taxInclusive,
    required this.total,
  });

  final int subtotal;
  final int discount;
  final int service;
  final int tax;
  final bool taxInclusive;
  final int total;
}

/// Pembagian integer dengan pembulatan setengah ke atas (nilai tidak negatif).
int _divRound(int numerator, int denominator) =>
    (numerator * 2 + denominator) ~/ (denominator * 2);

/// Perhitungan sementara di HP. Server tetap menjadi sumber angka resmi.
Totals calculateTotals(
  List<CartLine> lines, {
  DiscountPreset? discount,
  PriceConfig config = const PriceConfig(),
}) {
  final subtotal = lines.fold(0, (sum, l) => sum + l.total);
  final discountAmount = _divRound(subtotal * (discount?.rateBps ?? 0), 10000);
  final net = subtotal - discountAmount;
  // Service charge dihitung setelah diskon.
  final service = _divRound(net * config.serviceBps, 10000);
  final taxBase = net + (config.serviceTaxable ? service : 0);
  final tax = config.taxInclusive
      ? _divRound(taxBase * config.taxBps, 10000 + config.taxBps)
      : _divRound(taxBase * config.taxBps, 10000);

  return Totals(
    subtotal: subtotal,
    discount: discountAmount,
    service: service,
    tax: tax,
    taxInclusive: config.taxInclusive,
    total: net + service + (config.taxInclusive ? 0 : tax),
  );
}
