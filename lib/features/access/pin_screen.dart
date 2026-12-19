import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/widgets.dart';
import '../../app/theme.dart';
import '../../core/api_client.dart';
import '../status/status_screen.dart';
import 'access_controller.dart';
import 'models.dart';
import 'owner_admin_screen.dart';
import 'pin_pad.dart';

const _avatarColors = [biru, biruTua];

String failureMessage(ApiFailure e) {
  switch (e.code) {
    case 'INVALID_PIN':
      final left = e.attemptsLeft;
      return left == null ? 'PIN salah.' : 'PIN salah. Sisa percobaan: $left.';
    case 'PIN_LOCKED':
      final minutes = ((e.retryAfterSeconds ?? 900) / 60).ceil();
      return 'PIN terkunci. Coba lagi sekitar $minutes menit lagi.';
    case 'NETWORK':
      return 'Tidak ada koneksi, dan PIN ini belum tersimpan di HP.';
    default:
      return e.message;
  }
}

/// Karyawan memilih profil lalu memasukkan PIN.
class PinScreen extends ConsumerStatefulWidget {
  const PinScreen({super.key, required this.device});

  final PairedDevice device;

  @override
  ConsumerState<PinScreen> createState() => _PinScreenState();
}

class _PinScreenState extends ConsumerState<PinScreen> {
  late Future<ProfileList> _profiles;
  EmployeeInfo? _selected;
  String _pin = '';
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _profiles = _fetch();
  }

  Future<ProfileList> _fetch() async {
    try {
      return await ref
          .read(pinAuthenticatorProvider)
          .loadProfiles(widget.device);
    } on ApiFailure catch (e) {
      if (e.deviceRejected) await _rejected();
      rethrow;
    }
  }

  Future<void> _rejected() => ref
      .read(accessProvider.notifier)
      .unpair(notice: 'Perangkat ini sudah dicabut oleh Owner.');

  void _reload() => setState(() {
    _selected = null;
    _pin = '';
    _error = null;
    _profiles = _fetch();
  });

  Future<void> _submit() async {
    final employee = _selected;
    if (employee == null || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final session = await ref
          .read(pinAuthenticatorProvider)
          .signIn(widget.device, employee, _pin);
      ref.read(accessProvider.notifier).signIn(session);
    } on ApiFailure catch (e) {
      if (e.deviceRejected) {
        await _rejected();
        return;
      }
      if (!mounted) return;
      setState(() {
        _busy = false;
        _pin = '';
        _error = failureMessage(e);
      });
    }
  }

  Future<void> _unpair() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Lepas perangkat ini?'),
        content: const Text(
          'HP ini harus didaftarkan ulang oleh Owner. Penjualan yang belum '
          'terkirim ke server bisa hilang.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Lepas'),
          ),
        ],
      ),
    );
    if (ok == true) await ref.read(accessProvider.notifier).unpair();
  }

  void _openAdmin() => Navigator.of(context)
      .push(MaterialPageRoute<void>(builder: (_) => const OwnerAdminScreen()))
      .then((_) => _reload());

  @override
  Widget build(BuildContext context) {
    final selected = _selected;
    return Scaffold(
      body: Backdrop(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _header(),
                    const SizedBox(height: 18),
                    Material(
                      color: putih,
                      elevation: 10,
                      shadowColor: bayang,
                      shape: rounded(24, const BorderSide(color: garis)),
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: selected == null
                            ? _profileList()
                            : _pinEntry(selected),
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

  Widget _header() => Row(
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.device.businessName,
              style: headline.copyWith(fontSize: 24),
            ),
            Text(
              '${widget.device.code} · ${widget.device.name}',
              style: const TextStyle(color: redup),
            ),
          ],
        ),
      ),
      PopupMenuButton<String>(
        iconColor: teks,
        onSelected: (value) {
          switch (value) {
            case 'admin':
              _openAdmin();
            case 'status':
              Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const StatusScreen()),
              );
            case 'unpair':
              _unpair();
          }
        },
        itemBuilder: (_) => const [
          PopupMenuItem(value: 'admin', child: Text('Kelola karyawan (Owner)')),
          PopupMenuItem(value: 'status', child: Text('Status server')),
          PopupMenuItem(value: 'unpair', child: Text('Lepas perangkat ini')),
        ],
      ),
    ],
  );

  Widget _profileList() => FutureBuilder<ProfileList>(
    future: _profiles,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return const Padding(
          padding: EdgeInsets.all(32),
          child: Center(child: CircularProgressIndicator()),
        );
      }
      if (snapshot.hasError) {
        final error = snapshot.error;
        return _notice(
          error is ApiFailure ? failureMessage(error) : '$error',
          action: FilledButton(
            onPressed: _reload,
            child: const Text('Coba lagi'),
          ),
        );
      }
      final list = snapshot.requireData;
      final usable = [
        for (final p in list.profiles)
          if (p.canSignIn) p,
      ];
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Siapa yang bertugas?',
            style: sectionTitle.copyWith(fontSize: 20),
          ),
          if (list.fromCache)
            const Padding(
              padding: EdgeInsets.only(top: 6),
              child: Text(
                'Mode offline: PIN diperiksa di HP ini.',
                style: TextStyle(color: jingga, fontWeight: FontWeight.w700),
              ),
            ),
          const SizedBox(height: 12),
          if (usable.isEmpty)
            _notice(
              'Belum ada karyawan dengan PIN. Owner perlu mengatur PIN dulu.',
              action: FilledButton(
                onPressed: _openAdmin,
                child: const Text('Atur karyawan (Owner)'),
              ),
            )
          else
            for (var i = 0; i < usable.length; i++)
              _profileTile(usable[i], _avatarColors[i % _avatarColors.length]),
        ],
      );
    },
  );

  Widget _profileTile(EmployeeInfo employee, Color color) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Material(
      color: putih,
      elevation: 0,
      shadowColor: bayang,
      shape: rounded(18, const BorderSide(color: garis)),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        key: ValueKey('profile-${employee.code}'),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        leading: CircleAvatar(
          backgroundColor: color,
          foregroundColor: putih,
          child: Text(
            employee.displayName.characters.first.toUpperCase(),
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
        ),
        title: Text(
          employee.displayName,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        subtitle: Text(employee.role.name),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => setState(() {
          _selected = employee;
          _pin = '';
          _error = null;
        }),
      ),
    ),
  );

  Widget _pinEntry(EmployeeInfo employee) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        children: [
          IconButton(
            tooltip: 'Ganti karyawan',
            onPressed: _busy
                ? null
                : () => setState(() {
                    _selected = null;
                    _pin = '';
                    _error = null;
                  }),
            icon: const Icon(Icons.arrow_back),
          ),
          Expanded(
            child: Text(
              employee.displayName,
              style: sectionTitle.copyWith(fontSize: 20),
            ),
          ),
        ],
      ),
      const Padding(
        padding: EdgeInsets.symmetric(vertical: 6),
        child: Text(
          'Masukkan PIN',
          textAlign: TextAlign.center,
          style: TextStyle(color: redup, fontWeight: FontWeight.w600),
        ),
      ),
      PinPad(
        length: _pin.length,
        enabled: !_busy,
        onDigit: (d) {
          if (_pin.length < 8) setState(() => _pin += d);
        },
        onBackspace: () {
          if (_pin.isNotEmpty) {
            setState(() => _pin = _pin.substring(0, _pin.length - 1));
          }
        },
        onSubmit: _submit,
      ),
      SizedBox(
        height: 44,
        child: Center(
          child: _busy
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 3),
                )
              : Text(
                  _error ?? '',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: merah,
                    fontWeight: FontWeight.w700,
                  ),
                ),
        ),
      ),
    ],
  );

  Widget _notice(String message, {Widget? action}) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        message,
        textAlign: TextAlign.center,
        style: const TextStyle(color: redup, fontWeight: FontWeight.w600),
      ),
      if (action != null) ...[const SizedBox(height: 12), action],
    ],
  );
}
