import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../app/widgets.dart';
import '../access/access_controller.dart';
import '../pos/sales_sync.dart';

/// Karyawan yang sedang bertugas.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(accessProvider).value;
    final signedIn = state is SignedIn ? state : null;
    final employee = signedIn?.employee;
    final device = signedIn?.device;

    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          Panel(
            color: biruMuda,
            children: [
              const Center(
                child: CircleAvatar(
                  radius: 36,
                  backgroundColor: biru,
                  foregroundColor: putih,
                  child: Icon(Icons.person, size: 40),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                employee?.displayName ?? 'Kasir contoh',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: teks,
                ),
              ),
              Text(
                [
                  ?employee?.roleName,
                  if (employee != null && employee.offline) 'mode offline',
                ].join(' · '),
                textAlign: TextAlign.center,
                style: const TextStyle(color: redup),
              ),
              if (device != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    device.businessName,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: redup),
                  ),
                ),
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: () => ref.read(accessProvider.notifier).lock(),
                icon: const Icon(Icons.lock),
                label: const Text('Kunci / ganti karyawan'),
              ),
            ],
          ),
          if (ref.watch(salesSyncProvider) case final pending when pending > 0)
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: TextButton.icon(
                onPressed: () => ref.read(salesSyncProvider.notifier).flush(),
                icon: const Icon(Icons.cloud_upload_outlined),
                label: Text('$pending data belum terkirim. Kirim lagi'),
              ),
            ),
        ],
      ),
    );
  }
}
