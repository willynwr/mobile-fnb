import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fnb_pos/features/pos/models.dart';
import 'package:fnb_pos/features/pos/register.dart';
import 'package:fnb_pos/features/pos/sample_data.dart';

void main() {
  late ProviderContainer container;
  late Register register;
  RegisterState state() => container.read(registerProvider);

  final water = sampleMenu.firstWhere((m) => m.id == 'm4'); // Rp5.000

  setUp(() {
    container = ProviderContainer.test();
    register = container.read(registerProvider.notifier);
    register.configure(samplePriceConfig);
  });

  test('item yang sama digabung', () {
    register.addLine(CartLine(item: water));
    register.addLine(CartLine(item: water));
    expect(state().lines.single.quantity, 2);
  });

  test('tidak bisa bayar tanpa shift atau kalau uang kurang', () {
    register.addLine(CartLine(item: water));
    expect(() => register.pay(PaymentMethod.cash, 10000), throwsStateError);
    register.openShift(0);
    expect(() => register.pay(PaymentMethod.cash, 1000), throwsStateError);
    expect(state().lines, isNotEmpty);
  });

  test('kas yang diharapkan hanya menghitung penjualan tunai', () {
    register.openShift(100000);
    register.addLine(CartLine(item: water));
    final cash = register.pay(PaymentMethod.cash, 10000); // total 5.500
    expect(cash.change, 4500);
    register.addLine(CartLine(item: water));
    register.pay(PaymentMethod.qris, 5500);
    expect(state().expectedCash, 105500);
    expect(state().sales, hasLength(2));
  });

  test('selisih kas wajib alasan', () {
    register.openShift(100000);
    expect(() => register.closeShift(90000, ' '), throwsStateError);
    register.closeShift(90000, 'Uang kembalian salah');
    expect(state().shift, isNull);
    expect(state().lastShift!.actualCash, 90000);
  });

  test('open bill tidak menimpa pesanan aktif', () {
    register.addLine(CartLine(item: water));
    register.holdBill('Meja 4');
    expect(state().lines, isEmpty);

    register.addLine(CartLine(item: water));
    expect(register.resumeBill(state().openBills.single), isFalse);

    register.setQuantity(0, 0);
    expect(register.resumeBill(state().openBills.single), isTrue);
    expect(state().billLabel, 'Meja 4');
    expect(state().openBills, isEmpty);
  });
}
