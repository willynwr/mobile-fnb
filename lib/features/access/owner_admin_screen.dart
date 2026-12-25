import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'access_controller.dart';
import 'employees_admin.dart';
import 'models.dart';
import 'owner_auth_panel.dart';

/// Mengatur karyawan. Owner yang sudah masuk dengan PIN langsung bisa; dari
/// layar pilih karyawan (belum ada yang masuk) perlu login Owner dulu.
class OwnerAdminScreen extends ConsumerStatefulWidget {
  const OwnerAdminScreen({super.key});

  @override
  ConsumerState<OwnerAdminScreen> createState() => _OwnerAdminScreenState();
}

class _OwnerAdminScreenState extends ConsumerState<OwnerAdminScreen> {
  AdminSession? _admin;

  @override
  Widget build(BuildContext context) {
    final access = ref.watch(accessProvider).value;
    final signedIn = access is SignedIn ? access : null;
    final token = signedIn?.employee.token;
    final admin = signedIn == null
        ? _admin
        : token == null
        ? null
        : AdminSession(
            ownerToken: token,
            elevatedToken: token,
            business: BusinessInfo(
              id: '',
              name: signedIn.device.businessName,
              hasSettingsPin: true,
            ),
          );

    return Scaffold(
      appBar: AppBar(title: const Text('Kelola karyawan')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: ListView(
            padding: const EdgeInsets.all(18),
            children: [
              if (admin != null)
                EmployeesAdminView(
                  admin: admin,
                  finishLabel: 'Selesai',
                  onFinish: () => Navigator.of(context).pop(),
                  onExpired: () => signedIn == null
                      ? setState(() => _admin = null)
                      : ref.read(accessProvider.notifier).lock(),
                )
              else if (signedIn != null)
                const Text(
                  'Sesi offline. Kunci lalu masuk lagi saat ada internet.',
                  textAlign: TextAlign.center,
                )
              else
                OwnerAuthPanel(onDone: (a) => setState(() => _admin = a)),
            ],
          ),
        ),
      ),
    );
  }
}
