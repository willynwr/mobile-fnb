import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app.dart';

void main() {
  // Retry otomatis Riverpod dimatikan: kegagalan jaringan ditampilkan apa adanya.
  runApp(ProviderScope(retry: (_, _) => null, child: const FnbPosApp()));
}
