import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import '../access/access_controller.dart';
import '../access/session_store.dart';
import 'register.dart';

/// Antrean penjualan yang belum sampai ke server. Disimpan di HP dulu, baru
/// dikirim; keadaannya = jumlah yang masih menunggu.
class SalesSync extends Notifier<int> {
  /// Operasi antrean dijalankan bergiliran supaya tidak saling menimpa.
  Future<void> _tail = Future.value();

  @override
  int build() {
    ref.watch(accessProvider.select((a) => a.value.runtimeType));
    Future.microtask(flush);
    return 0;
  }

  Future<void> add(Sale sale) {
    final access = ref.read(accessProvider).value;
    if (access is! SignedIn) return Future.value();
    final payload = {
      'id': sale.id,
      'number': sale.number,
      'cashier_profile_id': access.employee.employeeId,
      'method': sale.method.name,
      'occurred_at': sale.time.toUtc().toIso8601String(),
      'subtotal': sale.totals.subtotal,
      'discount': sale.totals.discount,
      'service': sale.totals.service,
      'tax': sale.totals.tax,
      'tax_inclusive': sale.totals.taxInclusive,
      'total': sale.totals.total,
      'paid': sale.paid,
      'lines': [
        for (final line in sale.lines)
          {
            // Menu contoh di HP tidak punya ID produk server.
            if (line.item.id.length == 36) 'product_id': line.item.id,
            'name': line.item.name,
            if (line.options.isNotEmpty) 'options': line.optionsLabel,
            'quantity': line.quantity,
            'unit_price': line.unitPrice,
          },
      ],
    };
    _queue((pending) async => pending.add(payload));
    return flush();
  }

  /// Shift yang baru ditutup, beserta penjualannya.
  Future<void> addShift(Shift shift, {required int cash, required int other}) {
    final access = ref.read(accessProvider).value;
    if (access is! SignedIn) return Future.value();
    final payload = {
      '_shift': true,
      'id': shift.id,
      'cashier_profile_id': access.employee.employeeId,
      'opened_at': shift.openedAt.toUtc().toIso8601String(),
      'closed_at': shift.closedAt!.toUtc().toIso8601String(),
      'opening_cash': shift.openingCash,
      'cash_sales': cash,
      'other_sales': other,
      'actual_cash': shift.actualCash,
      'notes': shift.note,
    };
    _queue((pending) async => pending.add(payload));
    return flush();
  }

  Future<void> flush() => _queue((pending) async {
    final access = ref.read(accessProvider).value;
    final device = switch (access) {
      SignedIn(:final device) => device,
      _ => null,
    };
    if (device == null) return;
    for (final sale in [...pending]) {
      try {
        final api = ref.read(apiClientProvider);
        sale['_shift'] == true
            ? await api.sendShift(device.token, sale)
            : await api.sendSale(device.token, sale);
        pending.remove(sale);
      } on ApiFailure catch (e) {
        // Offline atau HP dicabut: coba lagi nanti. Selain itu, penjualan ini
        // ditolak; tetap disimpan tanpa menahan yang lain.
        if (e.isNetwork || e.deviceRejected) break;
      }
    }
  });

  Future<void> _queue(
    Future<void> Function(List<Map<String, dynamic>> pending) change,
  ) => _tail = _tail.then((_) async {
    final access = ref.read(accessProvider).value;
    final device = switch (access) {
      SignedIn(:final device) || Locked(:final device) => device,
      _ => null,
    };
    if (device == null) return;
    final store = ref.read(sessionStoreProvider);
    final key = 'sales.pending.${device.id}';
    final raw = await store.read(key);
    final pending = raw == null
        ? <Map<String, dynamic>>[]
        : (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
    await change(pending);
    await store.write(key, jsonEncode(pending));
    state = pending.length;
  });
}

final salesSyncProvider = NotifierProvider<SalesSync, int>(SalesSync.new);
