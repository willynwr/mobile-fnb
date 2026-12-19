/// 18000 -> "Rp18.000", -500 -> "-Rp500"
String rupiah(int amount) {
  final digits = amount.abs().toString();
  final grouped = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) grouped.write('.');
    grouped.write(digits[i]);
  }
  return '${amount < 0 ? '-' : ''}Rp$grouped';
}

String clock(DateTime t) =>
    '${t.hour.toString().padLeft(2, '0')}.${t.minute.toString().padLeft(2, '0')}';

const shortMonths = [
  'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', //
  'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
];

const longMonths = [
  'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni', //
  'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember',
];

/// 2026-12-19 -> "19 Des 2026"
String dayLabel(DateTime date) =>
    '${date.day} ${shortMonths[date.month - 1]} ${date.year}';

/// 2026-12-19 -> "2026-12-19", bentuk yang dikirim ke server.
String isoDay(DateTime date) => date.toIso8601String().substring(0, 10);

/// Angka pendek untuk sumbu grafik: 2500000 -> "2,5 jt"
String shortAmount(num amount) {
  for (final (size, unit) in const [
    (1000000000, ' M'),
    (1000000, ' jt'),
    (1000, ' rb'),
  ]) {
    if (amount >= size) {
      final value = (amount / size).toStringAsFixed(1);
      return '${value.replaceAll('.0', '').replaceAll('.', ',')}$unit';
    }
  }
  return amount.toStringAsFixed(0);
}
