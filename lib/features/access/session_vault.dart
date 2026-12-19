import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'models.dart';

/// Lama sesi masih diingat sejak terakhir dipakai.
const sessionWindow = Duration(minutes: 15);

/// Tempat satu nilai rahasia. Di HP memakai penyimpanan terenkripsi.
abstract class SessionVault {
  Future<String?> read();
  Future<void> write(String? value);
}

class SecureSessionVault implements SessionVault {
  static const _storage = FlutterSecureStorage();
  static const _key = 'access.session';

  @override
  Future<String?> read() => _storage.read(key: _key);

  @override
  Future<void> write(String? value) => value == null
      ? _storage.delete(key: _key)
      : _storage.write(key: _key, value: value);
}

class MemorySessionVault implements SessionVault {
  String? value;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> write(String? next) async => value = next;
}

/// Sesi karyawan yang diingat sebentar supaya tidak perlu PIN lagi.
class RememberedSession {
  RememberedSession(this._vault, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final SessionVault _vault;
  final DateTime Function() _clock;

  Future<void> save(String deviceId, EmployeeSession s) => _guard(
    () => _vault.write(
      jsonEncode({
        'device_id': deviceId,
        'employee_id': s.employeeId,
        'name': s.displayName,
        'role': s.roleName,
        'permissions': s.permissions,
        'token': s.token,
        'used_at': _clock().toUtc().toIso8601String(),
      }),
    ),
  );

  Future<void> clear() => _guard(() => _vault.write(null));

  /// Kosong bila tidak ada, sudah lewat waktunya, atau milik HP lain.
  Future<EmployeeSession?> restore(String deviceId) async {
    try {
      final raw = await _vault.read();
      if (raw == null) return null;
      final json = jsonDecode(raw) as Map<String, dynamic>;
      final idle = _clock().difference(
        DateTime.parse(json['used_at'] as String),
      );
      // Waktu negatif berarti jam HP dimundurkan.
      if (json['device_id'] != deviceId ||
          idle.isNegative ||
          idle > sessionWindow) {
        await clear();
        return null;
      }
      return EmployeeSession(
        employeeId: json['employee_id'] as String,
        displayName: json['name'] as String,
        roleName: json['role'] as String,
        permissions: List<String>.from(json['permissions'] as List),
        token: json['token'] as String?,
      );
    } on Exception {
      return null;
    }
  }

  /// Gagal menyimpan hanya berarti nanti diminta PIN lagi.
  Future<void> _guard(Future<void> Function() action) async {
    try {
      await action();
    } on Exception {
      return;
    }
  }
}

/// `main()` menggantinya dengan penyimpanan terenkripsi.
final sessionVaultProvider = Provider<SessionVault>(
  (ref) => MemorySessionVault(),
);

final rememberedSessionProvider = Provider(
  (ref) => RememberedSession(ref.watch(sessionVaultProvider)),
);
