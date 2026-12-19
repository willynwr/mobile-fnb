import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import '../access/access_controller.dart';
import '../access/session_store.dart';
import 'models.dart';

/// Menu kasir: dari server, disimpan di HP supaya tetap ada saat offline.
final catalogProvider = FutureProvider<List<MenuItem>>((ref) async {
  final device = ref.watch(
    accessProvider.select(
      (a) => switch (a.value) {
        SignedIn(:final device) => device,
        _ => null,
      },
    ),
  );
  if (device == null) return const [];
  final store = ref.watch(sessionStoreProvider);
  final key = 'catalog.${device.id}';

  List<MenuItem> parse(List<dynamic> rows) => [
    for (final row in rows) MenuItem.fromJson(row as Map<String, dynamic>),
  ];

  try {
    final rows = await ref.watch(apiClientProvider).products(device.token);
    await store.write(key, jsonEncode(rows));
    return parse(rows);
  } on ApiFailure catch (e) {
    final cached = await store.read(key);
    if (!e.isNetwork || cached == null) rethrow;
    return parse(jsonDecode(cached) as List);
  }
}, retry: (_, _) => null);
