import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/sidebar_scope.dart';
import '../../app/theme.dart';
import '../../app/widgets.dart';
import '../access/access_controller.dart';
import '../access/owner_admin_screen.dart';
import '../pos/sales_sync.dart';
import '../status/status_screen.dart';

/// Karyawan yang sedang bertugas, perangkat, dan pengaturan akses.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(accessProvider).value;
    final signedIn = state is SignedIn ? state : null;
    final employee = signedIn?.employee;
    final device = signedIn?.device;

    return Scaffold(
      appBar: AppBar(
        leading: SidebarScope.button(context),
        title: const Text('Profil'),
      ),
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
                    '${device.businessName} · ${device.code} ${device.name}',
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
          Material(
            color: putih,
            elevation: 0,
            shadowColor: bayang,
            shape: rounded(20, const BorderSide(color: garis)),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.groups, color: biru),
                  title: const Text('Kelola karyawan'),
                  subtitle: const Text('Perlu login Owner'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const OwnerAdminScreen(),
                    ),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.cloud_done, color: biru),
                  title: const Text('Status server'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const StatusScreen(),
                    ),
                  ),
                ),
              ],
            ),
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
