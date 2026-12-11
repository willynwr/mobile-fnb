import 'package:material_ui/material_ui.dart';

import 'shell.dart';
import 'theme.dart';

class FnbPosApp extends StatelessWidget {
  const FnbPosApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FnB POS',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: const CashierShell(),
    );
  }
}
