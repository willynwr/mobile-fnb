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

/// Pertama kali: Owner masuk, mendaftarkan HP ini, lalu mengatur karyawan.
class SetupScreen extends ConsumerStatefulWidget {
  const SetupScreen({super.key, this.notice});

  final String? notice;

  @override
  ConsumerState<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends ConsumerState<SetupScreen> {
  final _deviceName = TextEditingController(text: 'Kasir depan');
  AdminSession? _admin;
  PairedDevice? _device;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _deviceName.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    final admin = _admin!;
    final name = _deviceName.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Beri nama HP ini.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final store = ref.read(sessionStoreProvider);
      final device = await ref
          .read(apiClientProvider)
          .registerDevice(
            admin,
            name: name,
            fingerprint: await store.fingerprint(),
          );
      // Simpan segera: bila aplikasi tertutup di sini, HP tetap terdaftar.
      await store.saveDevice(device);
      if (mounted) setState(() => _device = device);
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

  int get _step => _admin == null ? 1 : (_device == null ? 2 : 3);

  @override
  Widget build(BuildContext context) {
    const titles = ['Masuk Owner', 'Daftarkan HP', 'Atur karyawan'];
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
                    const Text('Siapkan HP kasir', style: headline),
                    const SizedBox(height: 4),
                    Text(
                      'Langkah $_step dari 3 · ${titles[_step - 1]}',
                      style: const TextStyle(
                        color: redup,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        for (var i = 1; i <= 3; i++)
                          Expanded(
                            child: Container(
                              height: 4,
                              margin: EdgeInsets.only(right: i < 3 ? 6 : 0),
                              color: i <= _step ? biru : garis,
                            ),
                          ),
                      ],
                    ),
                    if (widget.notice != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Material(
                          color: jinggaMuda,
                          shape: rounded(14),
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Text(
                              widget.notice!,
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
      return OwnerAuthPanel(onDone: (a) => setState(() => _admin = a));
    }
    if (device == null) return _pairing(admin);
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

  Widget _pairing(AdminSession admin) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text('Daftarkan HP ini', style: sectionTitle.copyWith(fontSize: 20)),
      const SizedBox(height: 6),
      Text(
        'HP ini akan terdaftar di ${admin.business.name} dan bisa dicabut '
        'Owner kapan saja.',
        style: const TextStyle(color: redup),
      ),
      const SizedBox(height: 14),
      TextField(
        key: const ValueKey('device-name'),
        controller: _deviceName,
        decoration: const InputDecoration(
          labelText: 'Nama HP (misal Kasir depan)',
        ),
      ),
      const SizedBox(height: 12),
      FilledButton(
        onPressed: _busy ? null : _register,
        child: const Text('Daftarkan'),
      ),
      Padding(
        padding: const EdgeInsets.only(top: 12),
        child: _busy
            ? const Center(child: CircularProgressIndicator())
            : Text(
                _error ?? '',
                style: const TextStyle(
                  color: merah,
                  fontWeight: FontWeight.w700,
                ),
              ),
      ),
    ],
  );
}
