import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/api_client.dart';
import 'google_button.dart';
import 'models.dart';

/// Owner membuktikan dirinya dengan akun Google usahanya.
class OwnerAuthPanel extends ConsumerStatefulWidget {
  const OwnerAuthPanel({super.key, required this.onDone});

  final ValueChanged<AdminSession> onDone;

  @override
  ConsumerState<OwnerAuthPanel> createState() => _OwnerAuthPanelState();
}

class _OwnerAuthPanelState extends ConsumerState<OwnerAuthPanel> {
  bool _busy = false;
  String? _error;

  Future<void> _googleLogin(String idToken) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final login = await ref.read(apiClientProvider).googleOwnerLogin(idToken);
      if (!mounted) return;
      widget.onDone(
        AdminSession(
          ownerToken: login.token,
          elevatedToken: login.token,
          business: login.business,
        ),
      );
    } on ApiFailure catch (e) {
      if (mounted) {
        setState(
          () => _error = e.isNetwork
              ? 'Tidak bisa terhubung ke server. Cek koneksi atau alamat server.'
              : e.message,
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text('Masuk sebagai Owner', style: sectionTitle.copyWith(fontSize: 20)),
      const SizedBox(height: 6),
      const Text(
        'Pakai akun Google usaha kamu.',
        style: TextStyle(color: redup),
      ),
      const SizedBox(height: 16),
      ref.watch(googleButtonProvider)(_googleLogin),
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
