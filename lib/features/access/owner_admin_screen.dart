import 'package:material_ui/material_ui.dart';

import 'employees_admin.dart';
import 'models.dart';
import 'owner_auth_panel.dart';

/// Owner masuk ulang lalu mengatur karyawan dari HP kasir yang sudah terdaftar.
class OwnerAdminScreen extends StatefulWidget {
  const OwnerAdminScreen({super.key});

  @override
  State<OwnerAdminScreen> createState() => _OwnerAdminScreenState();
}

class _OwnerAdminScreenState extends State<OwnerAdminScreen> {
  AdminSession? _admin;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Kelola karyawan')),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            _admin == null
                ? OwnerAuthPanel(onDone: (a) => setState(() => _admin = a))
                : EmployeesAdminView(
                    admin: _admin!,
                    finishLabel: 'Selesai',
                    onFinish: () => Navigator.of(context).pop(),
                    onExpired: () => setState(() => _admin = null),
                  ),
          ],
        ),
      ),
    ),
  );
}
