import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app.dart';

void main() {
  // Lisensi font ikut ditampilkan di daftar lisensi aplikasi.
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks([
      'PlusJakartaSans',
    ], await rootBundle.loadString('assets/fonts/OFL.txt'));
  });
  WidgetsFlutterBinding.ensureInitialized();
  // Retry otomatis Riverpod dimatikan: kegagalan jaringan ditampilkan apa adanya.
  runApp(ProviderScope(retry: (_, _) => null, child: const FnbPosApp()));
}
