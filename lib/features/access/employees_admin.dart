import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/api_client.dart';
import 'models.dart';

class _Loaded {
  const _Loaded(this.employees, this.roles);

  final List<EmployeeInfo> employees;
  final List<RoleInfo> roles;
}

/// Daftar karyawan: tambah, ganti PIN, aktif/nonaktif. Butuh hak Owner sementara.
class EmployeesAdminView extends ConsumerStatefulWidget {
  const EmployeesAdminView({
    super.key,
    required this.admin,
    required this.finishLabel,
    required this.onFinish,
    required this.onExpired,
    this.requireReady = false,
  });

  final AdminSession admin;
  final String finishLabel;
  final VoidCallback onFinish;

  /// Hak Owner habis (10 menit); pemanggil mengulang verifikasi.
  final VoidCallback onExpired;

  /// Tombol selesai baru aktif bila ada karyawan yang bisa masuk.
  final bool requireReady;

  @override
  ConsumerState<EmployeesAdminView> createState() => _EmployeesAdminViewState();
}

class _EmployeesAdminViewState extends ConsumerState<EmployeesAdminView> {
  late Future<_Loaded> _data;

  @override
  void initState() {
    super.initState();
    _data = _load();
  }

  Future<_Loaded> _load() async {
    final api = ref.read(apiClientProvider);
    final token = widget.admin.ownerToken;
    final results = await Future.wait([api.employees(token), api.roles(token)]);
    return _Loaded(
      results[0] as List<EmployeeInfo>,
      results[1] as List<RoleInfo>,
    );
  }

  void _reload() => setState(() {
    _data = _load();
  });

  Future<void> _run(Future<void> Function() action) async {
    try {
      await action();
      _reload();
    } on ApiFailure catch (e) {
      if (!mounted) return;
      if (e.status == 401) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Verifikasi Owner habis. Ulangi lagi.')),
        );
        widget.onExpired();
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.isNetwork ? 'Tidak ada koneksi.' : e.message)),
      );
    }
  }

  Future<void> _add(List<RoleInfo> roles) async {
    final result = await showDialog<_NewEmployee>(
      context: context,
      builder: (_) => _AddEmployeeDialog(
        roles: [
          for (final r in roles)
            if (r.name != 'Owner') r,
        ],
      ),
    );
    if (result == null) return;
    await _run(
      () => ref
          .read(apiClientProvider)
          .createEmployee(
            widget.admin.elevatedToken,
            displayName: result.name,
            code: result.code,
            roleId: result.roleId,
            pin: result.pin,
          ),
    );
  }

  Future<void> _changePin(EmployeeInfo employee) async {
    final pin = await showDialog<String>(
      context: context,
      builder: (_) => _PinDialog(title: 'PIN ${employee.displayName}'),
    );
    if (pin == null) return;
    await _run(
      () => ref
          .read(apiClientProvider)
          .setEmployeePin(widget.admin.elevatedToken, employee.id, pin),
    );
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<_Loaded>(
    future: _data,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return const Padding(
          padding: EdgeInsets.all(32),
          child: Center(child: CircularProgressIndicator()),
        );
      }
      if (snapshot.hasError) {
        final error = snapshot.error;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              error is ApiFailure && error.status == 401
                  ? 'Verifikasi Owner habis.'
                  : 'Gagal memuat karyawan.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 10),
            FilledButton(
              onPressed: error is ApiFailure && error.status == 401
                  ? widget.onExpired
                  : _reload,
              child: Text(
                error is ApiFailure && error.status == 401
                    ? 'Verifikasi ulang'
                    : 'Coba lagi',
              ),
            ),
          ],
        );
      }
      final data = snapshot.requireData;
      final ready = data.employees.any((e) => e.canSignIn);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Karyawan',
                  style: sectionTitle.copyWith(fontSize: 20),
                ),
              ),
              FilledButton.icon(
                onPressed: () => _add(data.roles),
                icon: const Icon(Icons.person_add),
                label: const Text('Tambah'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          for (final e in data.employees) _tile(e),
          if (widget.requireReady && !ready)
            const Padding(
              padding: EdgeInsets.only(top: 6),
              child: Text(
                'Atur PIN untuk minimal satu karyawan (mulai dari Owner).',
                style: TextStyle(color: jingga, fontWeight: FontWeight.w700),
              ),
            ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: widget.requireReady && !ready ? null : widget.onFinish,
            child: Text(widget.finishLabel),
          ),
        ],
      );
    },
  );

  Widget _tile(EmployeeInfo e) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Material(
      color: putih,
      elevation: 0,
      shadowColor: bayang,
      shape: rounded(18, const BorderSide(color: garis)),
      child: ListTile(
        key: ValueKey('employee-${e.code}'),
        leading: CircleAvatar(
          backgroundColor: e.isActive ? biru : garis,
          foregroundColor: putih,
          child: Text(e.displayName.characters.first.toUpperCase()),
        ),
        title: Text(
          e.displayName,
          style: TextStyle(
            fontWeight: FontWeight.w800,
            color: e.isActive ? teks : redup,
          ),
        ),
        subtitle: Text(
          '${e.role.name} · ${e.hasPin ? 'PIN sudah diatur' : 'belum ada PIN'}'
          '${e.isActive ? '' : ' · nonaktif'}',
        ),
        trailing: PopupMenuButton<String>(
          key: ValueKey('menu-${e.code}'),
          onSelected: (value) {
            if (value == 'pin') _changePin(e);
            if (value == 'toggle') {
              _run(
                () => ref
                    .read(apiClientProvider)
                    .setEmployeeActive(
                      widget.admin.elevatedToken,
                      e.id,
                      !e.isActive,
                    ),
              );
            }
          },
          itemBuilder: (_) => [
            PopupMenuItem(
              value: 'pin',
              child: Text(e.hasPin ? 'Ganti PIN' : 'Atur PIN'),
            ),
            if (e.code != 'OWNER')
              PopupMenuItem(
                value: 'toggle',
                child: Text(e.isActive ? 'Nonaktifkan' : 'Aktifkan'),
              ),
          ],
        ),
      ),
    ),
  );
}

class _NewEmployee {
  const _NewEmployee(this.name, this.code, this.roleId, this.pin);

  final String name;
  final String code;
  final String roleId;
  final String pin;
}

class _AddEmployeeDialog extends StatefulWidget {
  const _AddEmployeeDialog({required this.roles});

  final List<RoleInfo> roles;

  @override
  State<_AddEmployeeDialog> createState() => _AddEmployeeDialogState();
}

class _AddEmployeeDialogState extends State<_AddEmployeeDialog> {
  final _name = TextEditingController();
  final _code = TextEditingController();
  final _pin = TextEditingController();
  late String _roleId = widget.roles
      .firstWhere((r) => r.name == 'Cashier', orElse: () => widget.roles.first)
      .id;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _code.dispose();
    _pin.dispose();
    super.dispose();
  }

  void _submit() {
    if (_name.text.trim().isEmpty ||
        _code.text.trim().isEmpty ||
        _pin.text.length < 4) {
      setState(() => _error = 'Isi nama, kode, dan PIN (4–8 digit).');
      return;
    }
    Navigator.pop(
      context,
      _NewEmployee(_name.text.trim(), _code.text.trim(), _roleId, _pin.text),
    );
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Tambah karyawan'),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            key: const ValueKey('add-name'),
            controller: _name,
            decoration: const InputDecoration(labelText: 'Nama'),
          ),
          const SizedBox(height: 10),
          TextField(
            key: const ValueKey('add-code'),
            controller: _code,
            decoration: const InputDecoration(labelText: 'Kode (misal C1)'),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp('[A-Za-z0-9_-]')),
              LengthLimitingTextInputFormatter(30),
            ],
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            initialValue: _roleId,
            decoration: const InputDecoration(labelText: 'Role'),
            items: [
              for (final r in widget.roles)
                DropdownMenuItem(value: r.id, child: Text(r.name)),
            ],
            onChanged: (value) => setState(() => _roleId = value ?? _roleId),
          ),
          const SizedBox(height: 10),
          TextField(
            key: const ValueKey('add-pin'),
            controller: _pin,
            obscureText: true,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(8),
            ],
            decoration: const InputDecoration(labelText: 'PIN (4–8 digit)'),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(_error!, style: const TextStyle(color: merah)),
            ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Batal'),
      ),
      FilledButton(onPressed: _submit, child: const Text('Simpan')),
    ],
  );
}

class _PinDialog extends StatefulWidget {
  const _PinDialog({required this.title});

  final String title;

  @override
  State<_PinDialog> createState() => _PinDialogState();
}

class _PinDialogState extends State<_PinDialog> {
  final _pin = TextEditingController();

  @override
  void dispose() {
    _pin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title),
    content: TextField(
      key: const ValueKey('new-pin'),
      controller: _pin,
      autofocus: true,
      obscureText: true,
      keyboardType: TextInputType.number,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(8),
      ],
      decoration: const InputDecoration(labelText: 'PIN baru (4–8 digit)'),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Batal'),
      ),
      ListenableBuilder(
        listenable: _pin,
        builder: (context, _) => FilledButton(
          onPressed: _pin.text.length >= 4
              ? () => Navigator.pop(context, _pin.text)
              : null,
          child: const Text('Simpan'),
        ),
      ),
    ],
  );
}
