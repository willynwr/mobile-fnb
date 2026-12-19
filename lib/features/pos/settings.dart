import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import '../access/access_controller.dart';
import '../access/session_store.dart';
import 'models.dart';
import 'pricing.dart';

/// Pengaturan usaha yang dipakai kasir: struk, pajak, service, dan diskon.
class BusinessSettings {
  const BusinessSettings({
    this.name = '',
    this.address = '',
    this.receiptFooter = '',
    this.price = const PriceConfig(),
    this.discounts = const [],
  });

  factory BusinessSettings.fromJson(Map<String, dynamic> json) =>
      BusinessSettings(
        name: json['name'] as String,
        address: json['address'] as String? ?? '',
        receiptFooter: json['receipt_footer'] as String? ?? '',
        price: PriceConfig(
          taxBps: json['tax_bps'] as int,
          taxInclusive: json['tax_inclusive'] as bool,
          serviceBps: json['service_bps'] as int,
        ),
        discounts: [
          for (final d in (json['discounts'] as List).cast<Map>())
            DiscountPreset(
              d['id'] as String,
              d['name'] as String,
              d['rate_bps'] as int,
            ),
        ],
      );

  final String name;
  final String address;
  final String receiptFooter;
  final PriceConfig price;
  final List<DiscountPreset> discounts;
}

/// Diambil dari server dan disimpan di HP supaya tetap berlaku saat offline.
final settingsProvider = FutureProvider<BusinessSettings>((ref) async {
  final device = ref.watch(
    accessProvider.select(
      (a) => switch (a.value) {
        SignedIn(:final device) => device,
        _ => null,
      },
    ),
  );
  if (device == null) return const BusinessSettings();
  final store = ref.watch(sessionStoreProvider);
  final key = 'settings.${device.id}';
  try {
    final json = await ref.watch(apiClientProvider).settings(device.token);
    await store.write(key, jsonEncode(json));
    return BusinessSettings.fromJson(json);
  } on ApiFailure catch (e) {
    final cached = await store.read(key);
    if (!e.isNetwork || cached == null) rethrow;
    return BusinessSettings.fromJson(
      jsonDecode(cached) as Map<String, dynamic>,
    );
  }
}, retry: (_, _) => null);

/// Tarif yang dipakai menghitung pesanan. Kosong sampai pengaturan termuat.
String percent(int bps) =>
    '${(bps / 100).toStringAsFixed(bps % 100 == 0 ? 0 : 1)}%';
