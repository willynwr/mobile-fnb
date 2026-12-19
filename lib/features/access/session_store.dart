import 'dart:convert';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';

/// Percobaan PIN offline yang salah, disimpan supaya tidak hilang saat aplikasi ditutup.
class OfflineLock {
  const OfflineLock({this.failures = 0, this.lockedUntil});

  factory OfflineLock.fromJson(Map<String, dynamic> json) => OfflineLock(
    failures: json['failures'] as int,
    lockedUntil: json['locked_until'] == null
        ? null
        : DateTime.parse(json['locked_until'] as String),
  );

  final int failures;
  final DateTime? lockedUntil;

  Map<String, dynamic> toJson() => {
    'failures': failures,
    'locked_until': lockedUntil?.toUtc().toIso8601String(),
  };
}

/// Penyimpanan lokal sesi perangkat.
///
/// TODO sebelum rilis: pindahkan token ke penyimpanan terenkripsi Android Keystore.
abstract class SessionStore {
  Future<PairedDevice?> loadDevice();
  Future<void> saveDevice(PairedDevice? device);

  Future<List<EmployeeInfo>> loadProfiles();
  Future<void> saveProfiles(List<EmployeeInfo> profiles);

  Future<Map<String, OfflineLock>> loadLocks();
  Future<void> saveLocks(Map<String, OfflineLock> locks);

  /// Data tambahan (daftar produk, antrean penjualan).
  Future<String?> read(String key);
  Future<void> write(String key, String value);

  /// ID acak yang tetap untuk HP ini; dikirim saat mendaftarkan perangkat.
  Future<String> fingerprint();
}

class PrefsSessionStore implements SessionStore {
  PrefsSessionStore(this._prefs);

  final SharedPreferences _prefs;

  static const _device = 'access.device';
  static const _profiles = 'access.profiles';
  static const _locks = 'access.locks';
  static const _fingerprint = 'access.fingerprint';

  @override
  Future<PairedDevice?> loadDevice() async {
    final raw = _prefs.getString(_device);
    if (raw == null) return null;
    return PairedDevice.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  @override
  Future<void> saveDevice(PairedDevice? device) async {
    if (device == null) {
      await _prefs.remove(_device);
      await _prefs.remove(_profiles);
      await _prefs.remove(_locks);
    } else {
      await _prefs.setString(_device, jsonEncode(device.toJson()));
    }
  }

  @override
  Future<List<EmployeeInfo>> loadProfiles() async {
    final raw = _prefs.getString(_profiles);
    if (raw == null) return const [];
    return [
      for (final item in jsonDecode(raw) as List)
        EmployeeInfo.fromJson(item as Map<String, dynamic>),
    ];
  }

  @override
  Future<void> saveProfiles(List<EmployeeInfo> profiles) => _prefs.setString(
    _profiles,
    jsonEncode([for (final p in profiles) p.toJson()]),
  );

  @override
  Future<Map<String, OfflineLock>> loadLocks() async {
    final raw = _prefs.getString(_locks);
    if (raw == null) return {};
    return {
      for (final e in (jsonDecode(raw) as Map<String, dynamic>).entries)
        e.key: OfflineLock.fromJson(e.value as Map<String, dynamic>),
    };
  }

  @override
  Future<void> saveLocks(Map<String, OfflineLock> locks) => _prefs.setString(
    _locks,
    jsonEncode({for (final e in locks.entries) e.key: e.value.toJson()}),
  );

  @override
  Future<String?> read(String key) async => _prefs.getString(key);

  @override
  Future<void> write(String key, String value) => _prefs.setString(key, value);

  @override
  Future<String> fingerprint() async {
    var id = _prefs.getString(_fingerprint);
    if (id == null) {
      final random = Random.secure();
      id = List.generate(
        16,
        (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
      ).join();
      await _prefs.setString(_fingerprint, id);
    }
    return id;
  }
}

/// Untuk tes dan pratinjau tanpa penyimpanan.
class MemorySessionStore implements SessionStore {
  PairedDevice? device;
  List<EmployeeInfo> profiles = const [];
  Map<String, OfflineLock> locks = {};
  final String _fingerprint = 'memory-fingerprint';

  @override
  Future<PairedDevice?> loadDevice() async => device;

  @override
  Future<void> saveDevice(PairedDevice? value) async {
    device = value;
    if (value == null) {
      profiles = const [];
      locks = {};
    }
  }

  @override
  Future<List<EmployeeInfo>> loadProfiles() async => profiles;

  @override
  Future<void> saveProfiles(List<EmployeeInfo> value) async => profiles = value;

  @override
  Future<Map<String, OfflineLock>> loadLocks() async => locks;

  @override
  Future<void> saveLocks(Map<String, OfflineLock> value) async => locks = value;

  final Map<String, String> values = {};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async => values[key] = value;

  @override
  Future<String> fingerprint() async => _fingerprint;
}

/// Diisi di `main()` setelah SharedPreferences siap.
final sessionStoreProvider = Provider<SessionStore>(
  (ref) => throw StateError('sessionStoreProvider belum di-override'),
);
