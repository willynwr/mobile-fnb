import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/api_client.dart';
import '../../core/config.dart';
import 'models.dart';

/// Owner membuktikan dirinya: login, lalu PIN Settings. Hasilnya hak sementara
/// (token elevated 10 menit) untuk mendaftarkan HP dan mengatur karyawan.
class OwnerAuthPanel extends ConsumerStatefulWidget {
  const OwnerAuthPanel({super.key, required this.onDone});

  final ValueChanged<AdminSession> onDone;

  @override
  ConsumerState<OwnerAuthPanel> createState() => _OwnerAuthPanelState();
}

class _OwnerAuthPanelState extends ConsumerState<OwnerAuthPanel> {
  final _business = TextEditingController(text: 'Usaha Saya');
  final _pin = TextEditingController();
  final _pinAgain = TextEditingController();
  OwnerLogin? _login;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _business.dispose();
    _pin.dispose();
    _pinAgain.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } on ApiFailure catch (e) {
      if (mounted) setState(() => _error = _message(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _message(ApiFailure e) => switch (e.code) {
    'NETWORK' =>
      'Tidak bisa terhubung ke server. Cek koneksi atau alamat server.',
    'INVALID_PIN' =>
      'PIN Settings salah. Sisa percobaan: ${e.attemptsLeft ?? '-'}.',
    'PIN_LOCKED' => 'PIN Settings terkunci sementara. Coba lagi nanti.',
    _ => e.message,
  };

  Future<void> _devLogin() => _run(() async {
    final login = await ref
        .read(apiClientProvider)
        .devOwnerLogin(businessName: _business.text.trim());
    setState(() => _login = login);
  });

  Future<void> _elevate() => _run(() async {
    final login = _login!;
    final api = ref.read(apiClientProvider);
    final pin = _pin.text;
    if (pin.length < 6) {
      throw const ApiFailure(
        code: 'VALIDATION',
        message: 'PIN Settings 6–8 digit.',
      );
    }
    if (!login.business.hasSettingsPin) {
      if (pin != _pinAgain.text) {
        throw const ApiFailure(
          code: 'VALIDATION',
          message: 'Kedua PIN belum sama.',
        );
      }
      await api.createSettingsPin(login.token, pin);
    }
    final elevated = await api.elevate(login.token, pin);
    widget.onDone(
      AdminSession(
        ownerToken: login.token,
        elevatedToken: elevated,
        business: login.business,
      ),
    );
  });

  @override
  Widget build(BuildContext context) =>
      _login == null ? _loginStep() : _pinStep(_login!);

  Widget _loginStep() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text('Masuk sebagai Owner', style: sectionTitle.copyWith(fontSize: 20)),
      const SizedBox(height: 6),
      const Text(
        'Hanya Owner yang bisa mendaftarkan HP dan mengatur karyawan.',
        style: TextStyle(color: redup),
      ),
      const SizedBox(height: 16),
      OutlinedButton.icon(
        onPressed: null,
        icon: Icon(Icons.account_circle),
        label: Text('Masuk dengan Google'),
      ),
      const Padding(
        padding: EdgeInsets.only(top: 6),
        child: Text(
          'Login Google belum aktif: menunggu Client ID dari Google Cloud.',
          style: TextStyle(color: redup, fontSize: 12),
        ),
      ),
      if (ref.watch(devLoginProvider)) ...[
        const Divider(height: 28),
        TextField(
          controller: _business,
          decoration: const InputDecoration(
            labelText: 'Nama usaha (hanya untuk usaha baru)',
          ),
        ),
        const SizedBox(height: 10),
        FilledButton.icon(
          onPressed: _busy ? null : _devLogin,
          icon: const Icon(Icons.build),
          label: const Text('Masuk mode pengembangan'),
        ),
      ],
      _status(),
    ],
  );

  Widget _pinStep(OwnerLogin login) {
    final creating = !login.business.hasSettingsPin;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          creating ? 'Buat PIN Settings' : 'Masukkan PIN Settings',
          style: sectionTitle.copyWith(fontSize: 20),
        ),
        const SizedBox(height: 6),
        Text(
          creating
              ? 'PIN ini melindungi pengaturan sensitif (karyawan, HP, izin). '
                    'Berbeda dari PIN kasir. 6–8 digit.'
              : 'Usaha: ${login.business.name}',
          style: const TextStyle(color: redup),
        ),
        const SizedBox(height: 14),
        _pinField(_pin, 'PIN Settings'),
        if (creating) ...[
          const SizedBox(height: 10),
          _pinField(_pinAgain, 'Ulangi PIN Settings'),
        ],
        const SizedBox(height: 12),
        FilledButton(
          onPressed: _busy ? null : _elevate,
          child: Text(creating ? 'Buat PIN dan lanjut' : 'Lanjut'),
        ),
        _status(),
      ],
    );
  }

  Widget _pinField(TextEditingController controller, String label) => TextField(
    controller: controller,
    obscureText: true,
    keyboardType: TextInputType.number,
    inputFormatters: [
      FilteringTextInputFormatter.digitsOnly,
      LengthLimitingTextInputFormatter(8),
    ],
    decoration: InputDecoration(labelText: label),
  );

  Widget _status() => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: _busy
        ? const Center(child: CircularProgressIndicator())
        : Text(
            _error ?? '',
            style: const TextStyle(color: merah, fontWeight: FontWeight.w700),
          ),
  );
}
