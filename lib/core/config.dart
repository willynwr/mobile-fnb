import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Ganti saat build: --dart-define=API_BASE_URL=https://api.contoh.test
///
/// Default cocok untuk emulator atau HP lewat USB setelah
/// `adb reverse tcp:8000 tcp:8000`.
const apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://127.0.0.1:8000',
);

/// Tombol "Masuk mode pengembangan" di layar awal. Server tetap menolaknya
/// kecuali berjalan di mode lokal. Aktifkan: --dart-define=DEV_LOGIN=true
const devLoginEnabled = bool.fromEnvironment('DEV_LOGIN');

final devLoginProvider = Provider<bool>((ref) => devLoginEnabled);
