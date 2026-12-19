import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/shell.dart';
import 'access_controller.dart';
import 'pin_screen.dart';
import 'setup_screen.dart';

/// Memilih layar menurut keadaan akses: belum terdaftar, terkunci, atau masuk.
class AccessGate extends ConsumerStatefulWidget {
  const AccessGate({super.key});

  @override
  ConsumerState<AccessGate> createState() => _AccessGateState();
}

class _AccessGateState extends ConsumerState<AccessGate> {
  late final AppLifecycleListener _lifecycle;
  DateTime _lastTouch = DateTime.fromMillisecondsSinceEpoch(0);

  AccessController get _access => ref.read(accessProvider.notifier);

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onHide: () => _access.touch(),
      onResume: () => _access.resume(),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  /// Cukup sesekali; tidak perlu menulis pada setiap ketukan.
  void _used() {
    final now = DateTime.now();
    if (now.difference(_lastTouch) < const Duration(seconds: 30)) return;
    _lastTouch = now;
    _access.touch();
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: (_) => _used(),
    child: ref
        .watch(accessProvider)
        .when(
          loading: () =>
              const Scaffold(body: Center(child: CircularProgressIndicator())),
          error: (e, _) => Scaffold(body: Center(child: Text('$e'))),
          data: (state) => switch (state) {
            Unpaired(:final notice) => SetupScreen(notice: notice),
            Locked(:final device) => PinScreen(
              key: ValueKey('pin-${device.id}'),
              device: device,
            ),
            SignedIn() => const CashierShell(),
          },
        ),
  );
}
