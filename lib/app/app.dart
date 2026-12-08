import 'package:material_ui/material_ui.dart';

import '../features/status/status_screen.dart';
import 'theme.dart';

class FnbPosApp extends StatelessWidget {
  const FnbPosApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FnB POS',
      theme: buildTheme(),
      home: const StatusScreen(),
    );
  }
}
