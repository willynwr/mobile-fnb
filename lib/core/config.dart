/// Ganti saat build: --dart-define=API_BASE_URL=https://api.contoh.test
///
/// Default cocok untuk emulator atau HP lewat USB setelah
/// `adb reverse tcp:8000 tcp:8000`.
const apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://127.0.0.1:8000',
);
