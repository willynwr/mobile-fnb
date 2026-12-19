import 'package:material_ui/material_ui.dart';

import '../features/access/access_gate.dart';
import 'theme.dart';

class FnbPosApp extends StatelessWidget {
  const FnbPosApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CASIER',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      // Kalender dan teks bawaan dalam bahasa Indonesia.
      locale: const Locale('id'),
      supportedLocales: const [Locale('id')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      // Semua teks sedikit diperkecil; pengaturan ukuran huruf HP tetap berlaku.
      builder: (context, child) {
        final media = MediaQuery.of(context);
        return MediaQuery(
          data: media.copyWith(
            textScaler: TextScaler.linear(
              media.textScaler.scale(14) / 14 * 0.9,
            ),
          ),
          child: child!,
        );
      },
      home: const AccessGate(),
    );
  }
}
