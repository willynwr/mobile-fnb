import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/widgets.dart';
import '../../app/theme.dart';
import '../../core/api_client.dart';
import 'access_controller.dart';
import 'employees_admin.dart';
import 'models.dart';
import 'owner_auth_panel.dart';
import 'session_store.dart';

/// Login akun usaha. Sekali masuk, perangkat ini diingat dan berikutnya
/// langsung ke pilihan karyawan.
class SetupScreen extends ConsumerStatefulWidget {
  const SetupScreen({super.key, this.notice});

  final String? notice;

  @override
  ConsumerState<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends ConsumerState<SetupScreen> {
  AdminSession? _admin;

  /// Terisi hanya bila usaha belum punya karyawan yang bisa masuk.
  PairedDevice? _device;
  bool _busy = false;
  String? _error;

  Future<void> _register(AdminSession admin) async {
    setState(() {
      _admin = admin;
      _busy = true;
      _error = null;
    });
    try {
      final api = ref.read(apiClientProvider);
      final store = ref.read(sessionStoreProvider);
      final device = await api.registerDevice(
        admin,
        name: 'Kasir',
        fingerprint: await store.fingerprint(),
      );
      // Simpan segera: bila aplikasi tertutup di sini, HP tetap terdaftar.
      await store.saveDevice(device);
      final employees = await api.employees(admin.ownerToken);
      if (!mounted) return;
      if (employees.any((e) => e.canSignIn)) {
        await ref.read(accessProvider.notifier).pair(device);
      } else {
        setState(() => _device = device);
      }
    } on ApiFailure catch (e) {
      if (!mounted) return;
      setState(() {
        if (e.status == 401) {
          _admin = null;
          _error = 'Verifikasi Owner habis. Ulangi dari awal.';
        } else {
          _error = e.isNetwork ? 'Tidak bisa terhubung ke server.' : e.message;
        }
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final notice = widget.notice ?? (_admin == null ? _error : null);
    return Scaffold(
      body: Backdrop(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text('CASIER', style: headline),
                    const SizedBox(height: 4),
                    const Text(
                      'Masuk dengan akun usaha kamu',
                      style: TextStyle(
                        color: redup,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (notice != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Material(
                          color: jinggaMuda,
                          shape: rounded(14),
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Text(
                              notice,
                              style: const TextStyle(
                                color: teks,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
                    const SizedBox(height: 16),
                    Material(
                      color: putih,
                      elevation: 10,
                      shadowColor: bayang,
                      shape: rounded(24, const BorderSide(color: garis)),
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: _body(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _body() {
    final admin = _admin;
    final device = _device;
    if (admin == null) {
      return OwnerAuthPanel(onDone: _register);
    }
    if (device == null) return _connecting(admin);
    return EmployeesAdminView(
      admin: admin,
      finishLabel: 'Mulai pakai',
      requireReady: true,
      onFinish: () => ref.read(accessProvider.notifier).pair(device),
      onExpired: () => setState(() {
        _admin = null;
      }),
    );
  }

  Widget _connecting(AdminSession admin) => _busy
      ? const Padding(
          padding: EdgeInsets.all(32),
          child: Center(child: CircularProgressIndicator()),
        )
      : Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _error ?? '',
              textAlign: TextAlign.center,
              style: const TextStyle(color: merah, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () => _register(admin),
              child: const Text('Coba lagi'),
            ),
          ],
        );
}
