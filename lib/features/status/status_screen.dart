import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api_client.dart';
import '../../core/config.dart';

/// Layar sementara Fase 1: memastikan aplikasi bisa mencapai server.
class StatusScreen extends ConsumerWidget {
  const StatusScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final health = ref.watch(serverHealthProvider);
    final colors = Theme.of(context).colorScheme;

    final (icon, color, message) = health.when(
      skipLoadingOnRefresh: false,
      loading: () => (Icons.sync, colors.outline, 'Menghubungi server...'),
      error: (_, _) =>
          (Icons.cloud_off, colors.error, 'Server tidak terjangkau'),
      data: (h) => h.database
          ? (Icons.cloud_done, colors.primary, 'Server terhubung')
          : (Icons.warning, colors.error, 'Database server bermasalah'),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('FnB POS')),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 64, color: color),
            const SizedBox(height: 16),
            Text(message, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            const Text(apiBaseUrl),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () => ref.invalidate(serverHealthProvider),
              child: const Text('Cek lagi'),
            ),
          ],
        ),
      ),
    );
  }
}
