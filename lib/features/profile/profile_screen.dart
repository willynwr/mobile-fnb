import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../app/widgets.dart';
import '../status/status_screen.dart';

/// Profil karyawan dan PIN dibuat di Fase 2.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Profil')),
    body: ListView(
      padding: const EdgeInsets.all(14),
      children: [
        const Panel(
          color: pandan,
          children: [
            Center(
              child: CircleAvatar(
                radius: 36,
                backgroundColor: gula,
                foregroundColor: ink,
                child: Icon(Icons.person, size: 40),
              ),
            ),
            SizedBox(height: 12),
            Text(
              'Kasir contoh',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: paper,
              ),
            ),
            Text(
              'Login dengan PIN belum tersedia',
              textAlign: TextAlign.center,
              style: TextStyle(color: Color(0xFFCFE3D8)),
            ),
          ],
        ),
        Material(
          color: paper,
          borderRadius: BorderRadius.circular(20),
          clipBehavior: Clip.antiAlias,
          child: ListTile(
            leading: const Icon(Icons.cloud_done, color: pandan),
            title: const Text('Status server'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const StatusScreen()),
            ),
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Data di aplikasi ini masih contoh dan hilang saat aplikasi ditutup.',
          style: TextStyle(color: muted),
        ),
      ],
    ),
  );
}
