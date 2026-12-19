import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/uuid.dart';
import 'models.dart';
import 'pricing.dart';

enum PaymentMethod {
  cash('Tunai'),
  qris('QRIS'),
  transfer('Transfer'),
  card('Kartu');

  const PaymentMethod(this.label);
  final String label;
}

class Sale {
  const Sale({
    required this.id,
    required this.number,
    required this.time,
    required this.lines,
    required this.totals,
    required this.method,
    required this.paid,
    required this.label,
  });

  /// UUID dari HP, supaya kiriman ulang tidak tercatat dua kali.
  final String id;
  final String number;
  final DateTime time;
  final List<CartLine> lines;
  final Totals totals;
  final PaymentMethod method;
  final int paid;
  final String label;

  int get change => paid - totals.total;
}

/// Pesanan yang ditahan (open bill). Hanya ada di HP ini.
class OpenBill {
  const OpenBill(this.label, this.lines, this.discount);

  final String label;
  final List<CartLine> lines;
  final DiscountPreset? discount;
}

class Shift {
  const Shift({
    required this.id,
    required this.openedAt,
    required this.openingCash,
    this.closedAt,
    this.actualCash,
    this.expectedCash,
    this.note = '',
  });

  final String id;
  final DateTime openedAt;
  final int openingCash;
  final DateTime? closedAt;
  final int? actualCash;
  final int? expectedCash;
  final String note;
}

class RegisterState {
  const RegisterState({
    this.config = const PriceConfig(),
    this.lines = const [],
    this.discount,
    this.billLabel = '',
    this.openBills = const [],
    this.shift,
    this.shiftSales = const [],
    this.sales = const [],
    this.lastShift,
  });

  /// Tarif pajak dan service dari pengaturan usaha.
  final PriceConfig config;
  final List<CartLine> lines;
  final DiscountPreset? discount;
  final String billLabel;
  final List<OpenBill> openBills;
  final Shift? shift;
  final List<Sale> shiftSales;
  final List<Sale> sales;
  final Shift? lastShift;

  Totals get totals =>
      calculateTotals(lines, discount: discount, config: config);

  int get itemCount => lines.fold(0, (sum, l) => sum + l.quantity);

  int salesBy(PaymentMethod method) => shiftSales
      .where((s) => s.method == method)
      .fold(0, (sum, s) => sum + s.totals.total);

  int get expectedCash =>
      (shift?.openingCash ?? 0) + salesBy(PaymentMethod.cash);
}

/// Keadaan kasir, masih di memori: hilang kalau aplikasi ditutup.
class Register extends Notifier<RegisterState> {
  @override
  RegisterState build() => const RegisterState();

  void configure(PriceConfig config) => _set(config: config);

  void _set({
    PriceConfig? config,
    List<CartLine>? lines,
    DiscountPreset? Function()? discount,
    String? billLabel,
    List<OpenBill>? openBills,
    Shift? Function()? shift,
    List<Sale>? shiftSales,
    List<Sale>? sales,
    Shift? lastShift,
  }) {
    state = RegisterState(
      config: config ?? state.config,
      lines: lines ?? state.lines,
      discount: discount == null ? state.discount : discount(),
      billLabel: billLabel ?? state.billLabel,
      openBills: openBills ?? state.openBills,
      shift: shift == null ? state.shift : shift(),
      shiftSales: shiftSales ?? state.shiftSales,
      sales: sales ?? state.sales,
      lastShift: lastShift ?? state.lastShift,
    );
  }

  /// [replacing] = indeks baris yang sedang diubah.
  void addLine(CartLine line, {int? replacing}) {
    final lines = [...state.lines];
    var at = lines.length;
    if (replacing != null) {
      lines.removeAt(replacing);
      at = replacing;
    }
    final same = lines.indexWhere((l) => l.key == line.key);
    if (same >= 0) {
      lines[same] = lines[same].withQuantity(
        lines[same].quantity + line.quantity,
      );
    } else {
      lines.insert(at, line);
    }
    _set(lines: lines);
  }

  void setQuantity(int index, int quantity) {
    final lines = [...state.lines];
    if (quantity <= 0) {
      lines.removeAt(index);
    } else {
      lines[index] = lines[index].withQuantity(quantity);
    }
    if (lines.isEmpty) {
      _set(lines: lines, discount: () => null, billLabel: '');
    } else {
      _set(lines: lines);
    }
  }

  void setDiscount(DiscountPreset? discount) => _set(discount: () => discount);

  void holdBill(String label) {
    if (state.lines.isEmpty) return;
    _set(
      openBills: [
        ...state.openBills,
        OpenBill(label, state.lines, state.discount),
      ],
      lines: const [],
      discount: () => null,
      billLabel: '',
    );
  }

  /// Gagal (false) kalau masih ada pesanan aktif, supaya tidak tertimpa.
  bool resumeBill(OpenBill bill) {
    if (state.lines.isNotEmpty) return false;
    _set(
      lines: bill.lines,
      discount: () => bill.discount,
      billLabel: bill.label,
      openBills: [...state.openBills]..remove(bill),
    );
    return true;
  }

  Sale pay(
    PaymentMethod method,
    int paid, {
    DateTime? now,
    String deviceCode = 'HP01',
  }) {
    if (state.shift == null) throw StateError('Shift belum dibuka');
    if (state.lines.isEmpty) throw StateError('Pesanan kosong');
    final totals = state.totals;
    if (paid < totals.total) throw StateError('Pembayaran kurang');
    if (method != PaymentMethod.cash && paid != totals.total) {
      throw StateError('Non-tunai harus sama dengan total');
    }

    final time = now ?? DateTime.now();
    final date =
        '${time.year}'
        '${time.month.toString().padLeft(2, '0')}'
        '${time.day.toString().padLeft(2, '0')}';
    // Jam ikut di nomor supaya tidak berulang setelah aplikasi ditutup.
    String two(int n) => n.toString().padLeft(2, '0');
    final clockPart = '${two(time.hour)}${two(time.minute)}${two(time.second)}';
    final sale = Sale(
      id: newRequestId(),
      number: '$deviceCode-$date-$clockPart-${state.sales.length + 1}',
      time: time,
      lines: state.lines,
      totals: totals,
      method: method,
      paid: paid,
      label: state.billLabel,
    );
    _set(
      lines: const [],
      discount: () => null,
      billLabel: '',
      shiftSales: [...state.shiftSales, sale],
      sales: [sale, ...state.sales],
    );
    return sale;
  }

  void openShift(int openingCash) {
    if (state.shift != null) return;
    _set(
      shift: () => Shift(
        id: newRequestId(),
        openedAt: DateTime.now(),
        openingCash: openingCash,
      ),
      shiftSales: const [],
    );
  }

  void closeShift(int actualCash, String note) {
    final shift = state.shift;
    if (shift == null) return;
    if (actualCash != state.expectedCash && note.trim().isEmpty) {
      throw StateError('Selisih kas wajib diberi alasan');
    }
    _set(
      shift: () => null,
      lastShift: Shift(
        id: shift.id,
        openedAt: shift.openedAt,
        openingCash: shift.openingCash,
        closedAt: DateTime.now(),
        actualCash: actualCash,
        expectedCash: state.expectedCash,
        note: note.trim(),
      ),
      shiftSales: const [],
    );
  }
}

final registerProvider = NotifierProvider<Register, RegisterState>(
  Register.new,
);
