# FnB POS - Mobile

Aplikasi Android (Flutter) untuk POS F&B dan jasa.

```bash
flutter pub get
dart run build_runner build
adb reverse tcp:8000 tcp:8000
flutter run
```

Tes: `flutter test`. Tes ke server lokal yang sedang jalan:
`flutter test test_live`

Alamat server lain: `flutter run --dart-define=API_BASE_URL=https://...`
