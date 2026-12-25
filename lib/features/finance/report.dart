import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../core/format.dart';
import '../pos/register.dart';
import 'models.dart';

/// Satu laporan berbentuk tabel. Sel angka (int) berisi rupiah.
class Report {
  const Report(this.title, this.period, this.header, this.rows);

  final String title;
  final String period;
  final List<String> header;
  final List<List<Object>> rows;

  String get fileName => '$title $period'
      .toLowerCase()
      .replaceAll(RegExp('[^a-z0-9]+'), '-')
      .replaceAll(RegExp(r'-+$'), '');

  /// CSV pemisah titik koma dan BOM, supaya langsung rapi di Excel Indonesia.
  /// Angka ditulis polos supaya bisa dijumlahkan.
  Uint8List csv() {
    String cell(Object value) {
      var text = '$value';
      // Teks yang diawali = + - @ bisa dijalankan Excel sebagai rumus.
      if (value is String && text.startsWith(RegExp(r'[=+\-@]'))) {
        text = "'$text";
      }
      return text.contains(RegExp('[;"\r\n]'))
          ? '"${text.replaceAll('"', '""')}"'
          : text;
    }

    final lines = [header, ...rows].map((row) => row.map(cell).join(';'));
    return Uint8List.fromList([
      0xEF, 0xBB, 0xBF, // BOM UTF-8
      ...utf8.encode('${lines.join('\r\n')}\r\n'),
    ]);
  }

  Future<Uint8List> pdf(String business) async {
    final font = pw.Font.ttf(await rootBundle.load('assets/fonts/Inter.ttf'));
    final doc = pw.Document(
      theme: pw.ThemeData.withFont(base: font, bold: font),
    );
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        maxPages: 500,
        build: (context) => [
          pw.Text(business, style: const pw.TextStyle(fontSize: 16)),
          pw.Text('$title, $period'),
          pw.SizedBox(height: 12),
          pw.TableHelper.fromTextArray(
            headers: header,
            data: [
              for (final row in rows)
                [for (final v in row) v is int ? rupiah(v) : '$v'],
            ],
            cellStyle: const pw.TextStyle(fontSize: 9),
            headerStyle: const pw.TextStyle(fontSize: 9),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.blue50),
          ),
        ],
      ),
    );
    return doc.save();
  }
}

Report profitReport(FinanceSummary s, FinancePeriod period) => Report(
  'Laba rugi',
  period.label,
  const ['Keterangan', 'Jumlah'],
  [
    ['Penjualan kasir (tanpa pajak)', s.salesNet],
    ['Pemasukan lain', s.total(FinanceType.income)],
    ['Total pendapatan', s.revenue],
    for (final MapEntry(:key, :value) in s.byCategory.entries)
      ['Pengeluaran: $key', value],
    ['HPP produk terjual', s.cogs],
    ['Bahan terbuang dan selisih stok', s.stockLoss],
    ['Total pengeluaran', s.total(FinanceType.expense)],
    [s.profit < 0 ? 'Rugi' : 'Laba', s.profit],
  ],
);

Report cashflowReport(FinanceSummary s, FinancePeriod period) => Report(
  'Arus kas',
  period.label,
  const ['Tanggal', 'Jenis', 'Keterangan', 'Kas/Bank', 'Jumlah'],
  [
    for (final e in s.entries)
      [
        isoDay(e.date),
        e.type.label,
        e.description,
        e.account.name == 'cash' ? 'Kas' : 'Bank',
        e.amount,
      ],
  ],
);

Report salesReport(List<Map<String, dynamic>> sales, FinancePeriod period) =>
    Report(
      'Penjualan',
      period.label,
      const [
        'Waktu',
        'Nomor',
        'Kasir',
        'Cara bayar',
        'Status',
        'Pajak',
        'Total',
      ],
      [
        for (final s in sales)
          [
            (s['time'] as String).replaceFirst('T', ' '),
            s['number'] as String,
            s['cashier'] as String,
            PaymentMethod.values.byName(s['method'] as String).label,
            s['cancelled'] == true ? 'Batal' : 'Selesai',
            s['tax'] as int,
            s['total'] as int,
          ],
      ],
    );
