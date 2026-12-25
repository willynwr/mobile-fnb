/// Data akses yang dipakai di aplikasi: usaha, perangkat, karyawan, dan sesi.
class BusinessInfo {
  const BusinessInfo({
    required this.id,
    required this.name,
    required this.hasSettingsPin,
  });

  factory BusinessInfo.fromJson(Map<String, dynamic> json) => BusinessInfo(
    id: json['id'] as String,
    name: json['name'] as String,
    hasSettingsPin: json['has_settings_pin'] as bool? ?? false,
  );

  final String id;
  final String name;
  final bool hasSettingsPin;
}

/// Data agar PIN bisa diperiksa tanpa internet (PBKDF2-HMAC-SHA256).
class PinVerifier {
  const PinVerifier({
    required this.salt,
    required this.hash,
    required this.iterations,
  });

  factory PinVerifier.fromJson(Map<String, dynamic> json) => PinVerifier(
    salt: json['salt'] as String,
    hash: json['hash'] as String,
    iterations: json['iterations'] as int,
  );

  final String salt;
  final String hash;
  final int iterations;

  Map<String, dynamic> toJson() => {
    'salt': salt,
    'hash': hash,
    'iterations': iterations,
  };
}

class RoleInfo {
  const RoleInfo({required this.id, required this.name});

  final String id;
  final String name;
}

class EmployeeInfo {
  const EmployeeInfo({
    required this.id,
    required this.displayName,
    required this.code,
    required this.role,
    required this.permissions,
    required this.isActive,
    required this.hasPin,
    this.verifier,
  });

  factory EmployeeInfo.fromJson(Map<String, dynamic> json) {
    final role = json['role'] as Map<String, dynamic>;
    final verifier = json['pin_verifier'] as Map<String, dynamic>?;
    return EmployeeInfo(
      id: json['id'] as String,
      displayName: json['display_name'] as String,
      code: json['employee_code'] as String,
      role: RoleInfo(id: role['id'] as String, name: role['name'] as String),
      permissions: List<String>.from(json['permissions'] as List),
      isActive: json['is_active'] as bool,
      hasPin: json['has_pin'] as bool,
      verifier: verifier == null ? null : PinVerifier.fromJson(verifier),
    );
  }

  final String id;
  final String displayName;
  final String code;
  final RoleInfo role;
  final List<String> permissions;
  final bool isActive;
  final bool hasPin;
  final PinVerifier? verifier;

  /// Bisa dipakai masuk di HP kasir.
  bool get canSignIn => isActive && hasPin;

  Map<String, dynamic> toJson() => {
    'id': id,
    'display_name': displayName,
    'employee_code': code,
    'role': {'id': role.id, 'name': role.name},
    'permissions': permissions,
    'is_active': isActive,
    'has_pin': hasPin,
    if (verifier != null) 'pin_verifier': verifier!.toJson(),
  };
}

/// HP kasir yang sudah didaftarkan Owner.
class PairedDevice {
  const PairedDevice({
    required this.token,
    required this.id,
    required this.code,
    required this.name,
    required this.businessName,
  });

  factory PairedDevice.fromJson(Map<String, dynamic> json) => PairedDevice(
    token: json['token'] as String,
    id: json['id'] as String,
    code: json['code'] as String,
    name: json['name'] as String,
    businessName: json['business_name'] as String,
  );

  final String token;
  final String id;
  final String code;
  final String name;
  final String businessName;

  Map<String, dynamic> toJson() => {
    'token': token,
    'id': id,
    'code': code,
    'name': name,
    'business_name': businessName,
  };
}

/// Karyawan yang sedang masuk di HP ini.
class EmployeeSession {
  const EmployeeSession({
    required this.employeeId,
    required this.displayName,
    required this.roleName,
    required this.permissions,
    this.token,
  });

  final String employeeId;
  final String displayName;
  final String roleName;
  final List<String> permissions;

  /// Kosong bila masuk tanpa internet (PIN diperiksa di HP).
  final String? token;

  bool get offline => token == null;

  bool can(String permission) => permissions.contains(permission);

  /// Manager: mengelola stok, tanpa pembukuan.
  bool get managesStock => can('inventory.manage') && !can('report.financial');
}

/// Hak sementara Owner untuk mengatur karyawan dan perangkat. Hanya di memori.
class AdminSession {
  const AdminSession({
    required this.ownerToken,
    required this.elevatedToken,
    required this.business,
  });

  final String ownerToken;
  final String elevatedToken;
  final BusinessInfo business;
}

class OwnerLogin {
  const OwnerLogin({required this.token, required this.business, this.idToken});

  /// ID token Google; kosong pada mode pengembangan.
  final String? idToken;

  final String token;
  final BusinessInfo business;
}
