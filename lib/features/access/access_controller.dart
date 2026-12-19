import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import '../../core/pbkdf2.dart';
import 'models.dart';
import 'session_store.dart';
import 'session_vault.dart';

sealed class AccessState {
  const AccessState();
}

/// HP ini belum didaftarkan Owner.
class Unpaired extends AccessState {
  const Unpaired({this.notice});

  final String? notice;
}

/// Sudah terdaftar, menunggu karyawan memasukkan PIN.
class Locked extends AccessState {
  const Locked(this.device);

  final PairedDevice device;
}

class SignedIn extends AccessState {
  const SignedIn(this.device, this.employee);

  final PairedDevice device;
  final EmployeeSession employee;
}

class AccessController extends AsyncNotifier<AccessState> {
  @override
  Future<AccessState> build() async {
    final device = await ref.read(sessionStoreProvider).loadDevice();
    if (device == null) return const Unpaired();
    final employee = await ref
        .read(rememberedSessionProvider)
        .restore(device.id);
    return employee == null ? Locked(device) : SignedIn(device, employee);
  }

  /// Dipanggil saat layar dipakai, supaya hitungan 15 menit mulai lagi.
  Future<void> touch() async {
    final current = state.value;
    if (current is! SignedIn) return;
    await ref
        .read(rememberedSessionProvider)
        .save(current.device.id, current.employee);
  }

  /// Aplikasi dibuka lagi setelah ditinggal: kunci bila sudah terlalu lama.
  Future<void> resume() async {
    final current = state.value;
    if (current is! SignedIn) return;
    final still = await ref
        .read(rememberedSessionProvider)
        .restore(current.device.id);
    if (still == null) lock();
  }

  PairedDevice? get _device => switch (state.value) {
    Locked(:final device) || SignedIn(:final device) => device,
    _ => null,
  };

  Future<void> pair(PairedDevice device) async {
    await ref.read(sessionStoreProvider).saveDevice(device);
    state = AsyncData(Locked(device));
  }

  void signIn(EmployeeSession employee) {
    final device = _device;
    if (device == null) return;
    state = AsyncData(SignedIn(device, employee));
    ref.read(rememberedSessionProvider).save(device.id, employee);
  }

  void lock() {
    final device = _device;
    if (device == null) return;
    ref.read(rememberedSessionProvider).clear();
    state = AsyncData(Locked(device));
  }

  /// Lepas HP ini dari usaha (data di HP dihapus; catatan di server tetap
  /// sampai Owner mencabutnya).
  Future<void> unpair({String? notice}) async {
    await ref.read(rememberedSessionProvider).clear();
    await ref.read(sessionStoreProvider).saveDevice(null);
    state = AsyncData(Unpaired(notice: notice));
  }
}

final accessProvider = AsyncNotifierProvider<AccessController, AccessState>(
  AccessController.new,
);

/// Hasil memuat daftar profil untuk layar PIN.
class ProfileList {
  const ProfileList(this.profiles, {required this.fromCache});

  final List<EmployeeInfo> profiles;
  final bool fromCache;
}

/// Memuat profil dari server (lalu disimpan) dan masuk dengan PIN,
/// online atau offline.
class PinAuthenticator {
  PinAuthenticator(this._api, this._store, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final ApiClient _api;
  final SessionStore _store;
  final DateTime Function() _clock;

  static const maxOfflineFailures = 5;
  static const offlineLockMinutes = 15;

  Future<ProfileList> loadProfiles(PairedDevice device) async {
    try {
      final profiles = await _api.employees(device.token);
      await _store.saveProfiles(profiles);
      return ProfileList(profiles, fromCache: false);
    } on ApiFailure catch (e) {
      if (!e.isNetwork) rethrow;
      return ProfileList(await _store.loadProfiles(), fromCache: true);
    }
  }

  Future<EmployeeSession> signIn(
    PairedDevice device,
    EmployeeInfo employee,
    String pin,
  ) async {
    try {
      return await _api.pinLogin(device.token, employee.id, pin);
    } on ApiFailure catch (e) {
      if (!e.isNetwork) rethrow;
      return _signInOffline(employee, pin);
    }
  }

  Future<EmployeeSession> _signInOffline(
    EmployeeInfo employee,
    String pin,
  ) async {
    final verifier = employee.verifier;
    if (verifier == null) throw const ApiFailure.network();

    final locks = await _store.loadLocks();
    final lock = locks[employee.id] ?? const OfflineLock();
    final now = _clock();
    if (lock.lockedUntil != null && lock.lockedUntil!.isAfter(now)) {
      throw ApiFailure(
        code: 'PIN_LOCKED',
        message: 'PIN terkunci. Coba lagi nanti.',
        retryAfterSeconds: lock.lockedUntil!.difference(now).inSeconds,
      );
    }

    final hash = await derivePinHash(pin, verifier.salt, verifier.iterations);
    if (hash == verifier.hash) {
      locks.remove(employee.id);
      await _store.saveLocks(locks);
      return EmployeeSession(
        employeeId: employee.id,
        displayName: employee.displayName,
        roleName: employee.role.name,
        permissions: employee.permissions,
      );
    }

    final failures = lock.failures + 1;
    final locked = failures >= maxOfflineFailures;
    locks[employee.id] = OfflineLock(
      failures: locked ? 0 : failures,
      lockedUntil: locked
          ? now.add(const Duration(minutes: offlineLockMinutes))
          : null,
    );
    await _store.saveLocks(locks);
    if (locked) {
      throw const ApiFailure(
        code: 'PIN_LOCKED',
        message: 'PIN terkunci karena terlalu banyak salah.',
        retryAfterSeconds: offlineLockMinutes * 60,
      );
    }
    throw ApiFailure(
      code: 'INVALID_PIN',
      message: 'PIN salah.',
      attemptsLeft: maxOfflineFailures - failures,
    );
  }
}

final pinAuthenticatorProvider = Provider(
  (ref) => PinAuthenticator(
    ref.watch(apiClientProvider),
    ref.watch(sessionStoreProvider),
  ),
);
