import 'package:flutter/foundation.dart';

const _apiOverride = String.fromEnvironment('API_BASE_URL');

/// Mode debug dan web yang dibuka di localhost memakai server lokal (HP lewat
/// USB: `adb reverse tcp:8000 tcp:8000`); selain itu server produksi. Bisa
/// diganti dengan --dart-define=API_BASE_URL=...
final String apiBaseUrl = _apiOverride.isNotEmpty
    ? _apiOverride
    : kDebugMode || const ['localhost', '127.0.0.1'].contains(Uri.base.host)
    ? 'http://127.0.0.1:8000'
    : 'https://kasir.officevtuber.my.id';

/// Client ID OAuth tipe "Web application" (bersifat publik, bukan secret).
/// Harus sama dengan GOOGLE_WEB_CLIENT_ID di server.
const googleClientId = String.fromEnvironment(
  'GOOGLE_CLIENT_ID',
  defaultValue: '671896874844-61ddph96jccukqsm4ietro5lkja7vqir.apps.googleusercontent.com',
);
