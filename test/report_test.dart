import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:fnb_pos/features/finance/report.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const report = Report(
    'Penjualan',
    'Desember 2026',
    ['Nama', 'Total'],
    [
      ['Kopi; "susu"', 18000],
      ['=SUM(A1)', -5000],
    ],
  );

  test('CSV aman untuk Excel dan angkanya polos', () {
    final text = utf8.decode(report.csv());
    expect(text, contains('"Kopi; ""susu""";18000'));
    expect(text, contains("'=SUM(A1);-5000"));
    expect(report.fileName, 'penjualan-desember-2026');
  });

  test('PDF terbentuk', () async {
    final bytes = await report.pdf('Kopi Contoh');
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
  });
}
