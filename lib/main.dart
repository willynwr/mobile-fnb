import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app.dart';
import 'features/access/session_store.dart';
import 'features/access/session_vault.dart';

Future<void> main() async {
  // Lisensi font ikut ditampilkan di daftar lisensi aplikasi.
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks([
      'Inter',
    ], await rootBundle.loadString('assets/fonts/OFL.txt'));
  });
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  // Retry otomatis Riverpod dimatikan: kegagalan jaringan ditampilkan apa adanya.
  runApp(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        sessionStoreProvider.overrideWithValue(PrefsSessionStore(prefs)),
        sessionVaultProvider.overrideWithValue(SecureSessionVault()),
      ],
      child: const FnbPosApp(),
    ),
  );
}
