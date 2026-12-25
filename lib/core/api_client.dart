import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/access/models.dart';
import '../features/finance/models.dart';
import 'config.dart';
import 'format.dart';

class ServerHealth {
  const ServerHealth({required this.database, required this.serverTime});

  final bool database;
  final DateTime serverTime;
}

/// Error dari server ({"error": {"code", "message"}}) atau gagal terhubung.
class ApiFailure implements Exception {
  const ApiFailure({
    required this.code,
    required this.message,
    this.status,
    this.attemptsLeft,
    this.retryAfterSeconds,
  });

  /// Tidak ada balasan dari server (offline, timeout).
  const ApiFailure.network()
    : code = 'NETWORK',
      message = 'Tidak bisa terhubung ke server.',
      status = null,
      attemptsLeft = null,
      retryAfterSeconds = null;

  final String code;
  final String message;
  final int? status;
  final int? attemptsLeft;
  final int? retryAfterSeconds;

  bool get isNetwork => code == 'NETWORK';

  /// Token HP ini tidak berlaku lagi (dicabut Owner).
  bool get deviceRejected =>
      code == 'DEVICE_REVOKED' || code == 'UNAUTHENTICATED';

  @override
  String toString() => 'ApiFailure($code: $message)';
}

class ApiClient {
  ApiClient(String baseUrl)
    : _dio = Dio(
        BaseOptions(
          baseUrl: '$baseUrl/api/v1/',
          connectTimeout: const Duration(seconds: 5),
          receiveTimeout: const Duration(seconds: 10),
          headers: {'Accept': 'application/json'},
        ),
      );

  final Dio _dio;

  Future<ServerHealth> health() async {
    final response = await _dio.get<Map<String, dynamic>>('health');
    final data = response.data!;
    return ServerHealth(
      database: data['database'] as bool,
      serverTime: DateTime.parse(data['server_time'] as String),
    );
  }

  Future<Map<String, dynamic>> _send(
    String method,
    String path, {
    String? token,
    Object? body,
  }) async {
    try {
      final response = await _dio.request<Map<String, dynamic>>(
        path,
        data: body,
        options: Options(
          method: method,
          headers: token == null ? null : {'Authorization': 'Bearer $token'},
        ),
      );
      return response.data ?? const {};
    } on DioException catch (e) {
      final data = e.response?.data;
      if (data is Map && data['error'] is Map) {
        final error = data['error'] as Map;
        final fields = error['fields'];
        // Validasi gagal: tampilkan pesan field pertama.
        final firstField = fields is Map && fields.isNotEmpty
            ? (fields.values.first as List).first as String
            : null;
        throw ApiFailure(
          code: error['code'] as String? ?? 'HTTP_ERROR',
          message:
              firstField ??
              error['message'] as String? ??
              'Permintaan ditolak.',
          status: e.response?.statusCode,
          attemptsLeft: error['attempts_left'] as int?,
          retryAfterSeconds: error['retry_after_seconds'] as int?,
        );
      }
      if (e.response != null) {
        throw ApiFailure(
          code: 'HTTP_ERROR',
          message: 'Server membalas ${e.response!.statusCode}.',
          status: e.response!.statusCode,
        );
      }
      throw const ApiFailure.network();
    }
  }

  /// Login Owner dengan ID token Google. Usaha dibuat saat pertama login.
  Future<OwnerLogin> googleOwnerLogin(String idToken) async {
    final data = await _send(
      'POST',
      'auth/google',
      body: {'id_token': idToken},
    );
    return OwnerLogin(
      token: data['token'] as String,
      business: BusinessInfo.fromJson(data['business'] as Map<String, dynamic>),
      idToken: idToken,
    );
  }

  Future<void> createSettingsPin(String ownerToken, String pin) =>
      _send('POST', 'settings-pin', token: ownerToken, body: {'pin': pin});

  /// Token elevated (10 menit). `idToken` kosong hanya untuk mode pengembangan.
  Future<String> elevate(
    String ownerToken,
    String settingsPin, {
    String? idToken,
  }) async {
    final data = await _send(
      'POST',
      'auth/elevate',
      token: ownerToken,
      body: {'settings_pin': settingsPin, 'id_token': ?idToken},
    );
    return data['token'] as String;
  }

  Future<PairedDevice> registerDevice(
    AdminSession admin, {
    required String name,
    required String fingerprint,
  }) async {
    final data = await _send(
      'POST',
      'devices',
      token: admin.elevatedToken,
      body: {'device_name': name, 'device_fingerprint': fingerprint},
    );
    return PairedDevice(
      token: data['token'] as String,
      id: data['device_id'] as String,
      code: data['device_code'] as String,
      name: name,
      businessName: admin.business.name,
    );
  }

  /// Daftar profil. Token perangkat menerima juga verifier PIN offline.
  Future<List<EmployeeInfo>> employees(String token) async {
    final data = await _send('GET', 'employee-profiles', token: token);
    return [
      for (final item in data['data'] as List)
        EmployeeInfo.fromJson(item as Map<String, dynamic>),
    ];
  }

  Future<List<RoleInfo>> roles(String ownerToken) async {
    final data = await _send('GET', 'roles', token: ownerToken);
    return [
      for (final r in data['data'] as List)
        RoleInfo(
          id: (r as Map<String, dynamic>)['id'] as String,
          name: r['name'] as String,
        ),
    ];
  }

  Future<void> createEmployee(
    String elevatedToken, {
    required String displayName,
    required String code,
    required String roleId,
    required String pin,
  }) => _send(
    'POST',
    'employee-profiles',
    token: elevatedToken,
    body: {
      'display_name': displayName,
      'employee_code': code,
      'role_id': roleId,
      'pin': pin,
    },
  );

  Future<void> setEmployeePin(String elevatedToken, String id, String pin) =>
      _send(
        'PUT',
        'employee-profiles/$id/pin',
        token: elevatedToken,
        body: {'pin': pin},
      );

  Future<void> setEmployeeActive(
    String elevatedToken,
    String id,
    bool active,
  ) => _send(
    'PATCH',
    'employee-profiles/$id',
    token: elevatedToken,
    body: {'is_active': active},
  );

  /// Karyawan masuk dengan PIN lewat token perangkat.
  Future<EmployeeSession> pinLogin(
    String deviceToken,
    String employeeId,
    String pin,
  ) async {
    final data = await _send(
      'POST',
      'auth/pin',
      token: deviceToken,
      body: {'employee_profile_id': employeeId, 'pin': pin},
    );
    final employee = data['employee'] as Map<String, dynamic>;
    return EmployeeSession(
      token: data['token'] as String,
      employeeId: employee['id'] as String,
      displayName: employee['display_name'] as String,
      roleName: employee['role'] as String,
      permissions: List<String>.from(data['permissions'] as List),
    );
  }

  /// Produk dari server; token perangkat hanya menerima yang aktif.
  Future<List<Map<String, dynamic>>> products(String token) async {
    final data = await _send('GET', 'products', token: token);
    return (data['data'] as List).cast<Map<String, dynamic>>();
  }

  /// `id` kosong = produk baru.
  Future<void> saveProduct(
    String token,
    Map<String, dynamic> product, {
    String? id,
  }) => _send(
    id == null ? 'POST' : 'PATCH',
    id == null ? 'products' : 'products/$id',
    token: token,
    body: product,
  );

  Future<Map<String, dynamic>> inventory(String token) =>
      _send('GET', 'inventory', token: token);

  /// `id` kosong = bahan baru.
  Future<void> saveIngredient(
    String token,
    Map<String, dynamic> ingredient, {
    String? id,
  }) => _send(
    id == null ? 'POST' : 'PATCH',
    id == null ? 'inventory/ingredients' : 'inventory/ingredients/$id',
    token: token,
    body: ingredient,
  );

  Future<Map<String, dynamic>> hpp(String token) =>
      _send('GET', 'hpp', token: token);

  Future<void> saveRecipe(
    String token,
    String productId,
    Map<String, dynamic> recipe,
  ) => _send('PUT', 'hpp/$productId', token: token, body: recipe);

  Future<void> moveStock(String token, Map<String, dynamic> movement) =>
      _send('POST', 'inventory/movements', token: token, body: movement);

  /// Aman dikirim ulang: server mengenali `id` yang sama.
  Future<void> sendSale(String deviceToken, Map<String, dynamic> sale) =>
      _send('POST', 'sales', token: deviceToken, body: sale);

  Future<Map<String, dynamic>> settings(String token) =>
      _send('GET', 'settings', token: token);

  Future<void> saveSettings(String token, Map<String, dynamic> settings) =>
      _send('PUT', 'settings', token: token, body: settings);

  Future<void> sendShift(String deviceToken, Map<String, dynamic> shift) =>
      _send('POST', 'shifts', token: deviceToken, body: shift);

  Future<Map<String, dynamic>> shifts(String token, FinancePeriod period) =>
      _send(
        'GET',
        'shifts?from=${isoDay(period.from)}&to=${isoDay(period.to)}',
        token: token,
      );

  Future<Map<String, dynamic>> sales(String token, FinancePeriod period) =>
      _send(
        'GET',
        'sales?from=${isoDay(period.from)}&to=${isoDay(period.to)}',
        token: token,
      );

  Future<void> cancelSale(String token, String id, String reason) =>
      _send('POST', 'sales/$id/cancel', token: token, body: {'reason': reason});

  /// Semua data periode, untuk ekspor (layar hanya memuat yang terbaru).
  Future<FinanceSummary> financeExport(
    String token,
    FinancePeriod period,
  ) async => FinanceSummary.fromJson(
    await _send(
      'GET',
      'finance/summary?all=1&from=${isoDay(period.from)}'
          '&to=${isoDay(period.to)}',
      token: token,
    ),
  );

  Future<Map<String, dynamic>> salesExport(
    String token,
    FinancePeriod period,
  ) => _send(
    'GET',
    'sales?all=1&from=${isoDay(period.from)}&to=${isoDay(period.to)}',
    token: token,
  );

  Future<FinanceSummary> financeSummary(
    String token,
    FinancePeriod period,
  ) async => FinanceSummary.fromJson(
    await _send(
      'GET',
      'finance/summary?from=${isoDay(period.from)}&to=${isoDay(period.to)}',
      token: token,
    ),
  );

  Future<Monitor> monitor(String token) async =>
      Monitor.fromJson(await _send('GET', 'monitor', token: token));

  Future<void> addFinanceEntry(String token, NewEntry entry) =>
      _send('POST', 'finance/entries', token: token, body: entry.toJson());

  Future<void> cancelFinanceEntry(String token, String id) =>
      _send('DELETE', 'finance/entries/$id', token: token);
}

final apiClientProvider = Provider((ref) => ApiClient(apiBaseUrl));

final serverHealthProvider = FutureProvider(
  (ref) => ref.watch(apiClientProvider).health(),
);
