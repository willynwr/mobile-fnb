import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:fnb_pos/core/api_client.dart';
import 'package:fnb_pos/features/access/google_button.dart';
import 'package:fnb_pos/features/access/access_controller.dart';
import 'package:fnb_pos/features/access/models.dart';
import 'package:fnb_pos/features/access/session_store.dart';
import 'package:fnb_pos/features/finance/models.dart';
import 'package:fnb_pos/features/pos/sample_data.dart';

/// Server palsu di memori. Meniru aturan penting server: PIN, token, pencabutan.
class FakeApi extends ApiClient {
  FakeApi({this.online = true}) : super('http://fake');

  bool online;
  bool deviceRevoked = false;
  bool hasSettingsPin = false;
  final String settingsPin = '123456';
  int pinLoginCalls = 0;
  final List<String> log = [];

  final roleList = const [
    RoleInfo(id: 'r-owner', name: 'Owner'),
    RoleInfo(id: 'r-cashier', name: 'Cashier'),
  ];
  final Map<String, String> pins = {};
  final List<EmployeeInfo> employeeList = [
    const EmployeeInfo(
      id: 'e-owner',
      displayName: 'Owner',
      code: 'OWNER',
      role: RoleInfo(id: 'r-owner', name: 'Owner'),
      permissions: ['pos.sell', 'audit.view'],
      isActive: true,
      hasPin: false,
    ),
  ];

  @override
  Future<ServerHealth> health() async {
    _need();
    return ServerHealth(database: true, serverTime: DateTime.utc(2026));
  }

  void _need() {
    if (!online) throw const ApiFailure.network();
  }

  static const _salt = '00112233445566778899aabbccddeeff';

  // PBKDF2 asli dihitung server; di tes ini nilai yang sudah dihitung untuk
  // PIN "1234" dengan 1000 iterasi (lihat pbkdf2_test.dart).
  static const _hash1234 =
      '181d3d346b16a08b15822de7be8972c1c68da2b1d6d1a7589d937321c25f0f29';

  List<EmployeeInfo> _forDevice() => [
    for (final e in employeeList)
      if (e.isActive)
        EmployeeInfo(
          id: e.id,
          displayName: e.displayName,
          code: e.code,
          role: e.role,
          permissions: e.permissions,
          isActive: e.isActive,
          hasPin: e.hasPin,
          verifier: e.hasPin && pins[e.id] == '1234'
              ? const PinVerifier(
                  salt: _salt,
                  hash: _hash1234,
                  iterations: 1000,
                )
              : null,
        ),
  ];

  @override
  Future<OwnerLogin> googleOwnerLogin(String idToken) async {
    _need();
    log.add('google-owner');
    return OwnerLogin(
      token: 'owner-token',
      business: BusinessInfo(
        id: 'b1',
        name: 'Usaha Saya',
        hasSettingsPin: hasSettingsPin,
      ),
    );
  }

  @override
  Future<void> createSettingsPin(String ownerToken, String pin) async {
    _need();
    hasSettingsPin = true;
    log.add('settings-pin');
  }

  @override
  Future<String> elevate(
    String ownerToken,
    String settingsPin, {
    String? idToken,
  }) async {
    _need();
    if (settingsPin != this.settingsPin) {
      throw const ApiFailure(
        code: 'INVALID_PIN',
        message: 'PIN salah.',
        status: 401,
        attemptsLeft: 4,
      );
    }
    log.add('elevate');
    return 'elevated-token';
  }

  @override
  Future<PairedDevice> registerDevice(
    AdminSession admin, {
    required String name,
    required String fingerprint,
  }) async {
    _need();
    log.add('register:$name');
    return PairedDevice(
      token: 'device-token',
      id: 'd1',
      code: 'HP01',
      name: name,
      businessName: admin.business.name,
    );
  }

  @override
  Future<List<EmployeeInfo>> employees(String token) async {
    _need();
    if (token == 'device-token') {
      if (deviceRevoked) {
        throw const ApiFailure(
          code: 'UNAUTHENTICATED',
          message: 'Belum login.',
          status: 401,
        );
      }
      return _forDevice();
    }
    return List.of(employeeList);
  }

  @override
  Future<List<RoleInfo>> roles(String ownerToken) async {
    _need();
    return roleList;
  }

  @override
  Future<void> createEmployee(
    String elevatedToken, {
    required String displayName,
    required String code,
    required String roleId,
    required String pin,
  }) async {
    _need();
    final id = 'e-${code.toLowerCase()}';
    pins[id] = pin;
    employeeList.add(
      EmployeeInfo(
        id: id,
        displayName: displayName,
        code: code.toUpperCase(),
        role: roleList.firstWhere((r) => r.id == roleId),
        permissions: const ['pos.sell'],
        isActive: true,
        hasPin: true,
      ),
    );
  }

  @override
  Future<void> setEmployeePin(
    String elevatedToken,
    String id,
    String pin,
  ) async {
    _need();
    pins[id] = pin;
    final i = employeeList.indexWhere((e) => e.id == id);
    final e = employeeList[i];
    employeeList[i] = EmployeeInfo(
      id: e.id,
      displayName: e.displayName,
      code: e.code,
      role: e.role,
      permissions: e.permissions,
      isActive: e.isActive,
      hasPin: true,
    );
  }

  final List<Map<String, dynamic>> productList = [
    for (final m in sampleMenu)
      {
        'id': m.id,
        'name': m.name,
        'category': m.category,
        'price': m.price,
        'cost_price': 0,
        'is_active': true,
        'modifier_groups': [
          for (final g in m.modifierGroups)
            {
              'id': g.id,
              'name': g.name,
              'min': g.min,
              'max': g.max,
              'options': [
                for (final o in g.options)
                  {'id': o.id, 'name': o.name, 'price_delta': o.priceDelta},
              ],
            },
        ],
      },
  ];

  /// Penjualan yang sudah sampai di server.
  final List<Map<String, dynamic>> receivedSales = [];

  @override
  Future<List<Map<String, dynamic>>> products(String token) async {
    _need();
    return productList;
  }

  @override
  Future<void> saveProduct(
    String token,
    Map<String, dynamic> product, {
    String? id,
  }) async {
    _need();
    if (id == null) {
      productList.add({
        'id': 'p${productList.length}',
        'is_active': true,
        'cost_price': 0,
        ...product,
      });
    } else {
      productList.firstWhere((p) => p['id'] == id).addAll(product);
    }
  }

  final List<Map<String, dynamic>> stockMoves = [];

  @override
  Future<Map<String, dynamic>> inventory(String token) async => {
    'ingredients': [
      {
        'id': 'ing-1',
        'name': 'Susu segar',
        'unit': 'liter',
        'stock': 6,
        'min_stock': 8,
        'value': 114000,
        'low': true,
        'is_active': true,
      },
    ],
    'movements': <Map<String, dynamic>>[],
  };

  @override
  Future<void> saveIngredient(
    String token,
    Map<String, dynamic> ingredient, {
    String? id,
  }) async {}

  @override
  Future<void> moveStock(String token, Map<String, dynamic> movement) async =>
      stockMoves.add(movement);

  @override
  Future<void> sendSale(String deviceToken, Map<String, dynamic> sale) async {
    _need();
    if (!receivedSales.any((s) => s['id'] == sale['id'])) {
      receivedSales.add(sale);
    }
  }

  Map<String, dynamic> settingsData = {
    'name': 'Kopi Contoh',
    'address': null,
    'receipt_footer': null,
    'tax_bps': 1000,
    'tax_inclusive': false,
    'service_bps': 0,
    'discounts': [
      for (final d in sampleDiscounts)
        {'id': d.id, 'name': d.name, 'rate_bps': d.rateBps},
    ],
  };
  final List<Map<String, dynamic>> receivedShifts = [];

  @override
  Future<Map<String, dynamic>> settings(String token) async {
    _need();
    return settingsData;
  }

  @override
  Future<void> saveSettings(String token, Map<String, dynamic> settings) async {
    _need();
    settingsData = settings;
  }

  @override
  Future<void> sendShift(String deviceToken, Map<String, dynamic> shift) async {
    _need();
    receivedShifts.add(shift);
  }

  @override
  Future<Map<String, dynamic>> shifts(
    String token,
    FinancePeriod period,
  ) async {
    _need();
    return {
      'data': [
        {
          'cashier': 'Sari',
          'opened_at': '2026-01-05T08:00:00',
          'closed_at': '2026-01-05T16:00:00',
          'opening_cash': 100000,
          'cash_sales': 50000,
          'other_sales': 0,
          'expected_cash': 150000,
          'actual_cash': 145000,
          'notes': 'kembalian kurang',
        },
      ],
    };
  }

  @override
  Future<FinanceSummary> financeExport(String token, FinancePeriod period) =>
      financeSummary(token, period);

  @override
  Future<Map<String, dynamic>> salesExport(
    String token,
    FinancePeriod period,
  ) => sales(token, period);

  String? cancelReason;

  @override
  Future<Map<String, dynamic>> sales(String token, FinancePeriod period) async {
    _need();
    return {
      'count': 1,
      'data': [
        {
          'id': 's1',
          'number': 'HP01-1',
          'time': '2026-01-05T10:15:00',
          'cashier': 'Sari',
          'method': 'cash',
          'subtotal': 18000,
          'discount': 0,
          'service': 0,
          'tax': 1800,
          'total': 19800,
          'cancel_reason': cancelReason,
          'cancelled': cancelReason != null,
          'lines': [
            {
              'name': 'Es kopi susu',
              'options': null,
              'quantity': 1,
              'unit_price': 18000,
            },
          ],
        },
      ],
    };
  }

  @override
  Future<void> cancelSale(String token, String id, String reason) async {
    _need();
    cancelReason = reason;
  }

  final List<NewEntry> financeEntries = [];

  /// Gagal sekali setelah mencatat: meniru koneksi putus sebelum balasan.
  bool dropNextSave = false;

  /// Periode yang terakhir diminta aplikasi.
  FinancePeriod? requestedPeriod;

  @override
  Future<FinanceSummary> financeSummary(
    String token,
    FinancePeriod period,
  ) async {
    _need();
    requestedPeriod = period;
    final rows = [
      for (final e in financeEntries)
        if (!e.date.isBefore(period.from) && !e.date.isAfter(period.to)) e,
    ];
    final totals = {for (final t in FinanceType.values) t: 0};
    for (final e in rows) {
      totals[e.type] = totals[e.type]! + e.amount;
    }
    final monthly = period.to.difference(period.from).inDays >= 31;
    DateTime bucket(DateTime d) =>
        monthly ? DateTime(d.year, d.month) : DateTime(d.year, d.month, d.day);
    final points = <DateTime, List<int>>{};
    for (
      var d = period.from;
      !d.isAfter(period.to);
      d = DateTime(d.year, d.month, d.day + 1)
    ) {
      points.putIfAbsent(bucket(d), () => [0, 0]);
    }
    for (final e in rows) {
      if (e.type.direction != 0) {
        points[bucket(e.date)]![e.type.direction > 0 ? 0 : 1] += e.amount;
      }
    }
    return FinanceSummary(
      cash: financeEntries.fold(0, (s, e) => s + e.type.direction * e.amount),
      bank: 0,
      totals: totals,
      byCategory: {
        if (totals[FinanceType.expense]! > 0)
          'Lain-lain': totals[FinanceType.expense]!,
      },
      categories: const [ExpenseCategory('6199', 'Lain-lain')],
      entries: [
        for (final e in rows.reversed)
          FinanceEntry(
            id: e.requestId,
            type: e.type,
            date: e.date,
            description: e.description.isEmpty ? e.type.label : e.description,
            amount: e.amount,
            account: e.account,
          ),
      ],
      entryCount: rows.length,
      series: [
        for (final MapEntry(:key, :value) in points.entries)
          CashPoint(key, value[0], value[1]),
      ],
      monthly: monthly,
    );
  }

  @override
  Future<Monitor> monitor(String token) async {
    _need();
    return Monitor(
      employees: const [TeamMember('Sari', 'Cashier', null)],
      devices: const [DeviceStatus('HP01', 'Kasir depan', null)],
      activity: [Activity('auth.pin_login', 'Sari', DateTime.now())],
    );
  }

  @override
  Future<void> addFinanceEntry(String token, NewEntry entry) async {
    _need();
    if (!financeEntries.any((e) => e.requestId == entry.requestId)) {
      financeEntries.add(entry);
    }
    if (dropNextSave) {
      dropNextSave = false;
      throw const ApiFailure.network();
    }
  }

  @override
  Future<void> cancelFinanceEntry(String token, String id) async {
    _need();
    financeEntries.removeWhere((e) => e.requestId == id);
  }

  @override
  Future<EmployeeSession> pinLogin(
    String deviceToken,
    String employeeId,
    String pin,
  ) async {
    _need();
    pinLoginCalls++;
    if (deviceRevoked) {
      throw const ApiFailure(
        code: 'UNAUTHENTICATED',
        message: 'Belum login.',
        status: 401,
      );
    }
    if (pins[employeeId] != pin) {
      throw const ApiFailure(
        code: 'INVALID_PIN',
        message: 'PIN salah.',
        status: 401,
        attemptsLeft: 4,
      );
    }
    final e = employeeList.firstWhere((e) => e.id == employeeId);
    return EmployeeSession(
      token: 'employee-token',
      employeeId: e.id,
      displayName: e.displayName,
      roleName: e.role.name,
      permissions: e.permissions,
    );
  }
}

const testDevice = PairedDevice(
  token: 'device-token',
  id: 'd1',
  code: 'HP01',
  name: 'Kasir depan',
  businessName: 'Kopi Contoh',
);

/// Langsung dalam keadaan sudah masuk, untuk tes layar kasir.
class SignedInAccess extends AccessController {
  @override
  Future<AccessState> build() async => const SignedIn(
    testDevice,
    EmployeeSession(
      employeeId: 'e1',
      displayName: 'Sari',
      roleName: 'Cashier',
      permissions: ['pos.sell'],
      token: 'employee-token',
    ),
  );
}

/// Sudah masuk sebagai Owner.
class OwnerAccess extends AccessController {
  @override
  Future<AccessState> build() async => const SignedIn(
    testDevice,
    EmployeeSession(
      employeeId: 'e-owner',
      displayName: 'Owner',
      roleName: 'Owner',
      permissions: ['pos.sell', 'report.financial', 'accounting.manage'],
      token: 'employee-token',
    ),
  );
}

List<Override> ownerOverrides(FakeApi api) => [
  apiClientProvider.overrideWithValue(api),
  sessionStoreProvider.overrideWithValue(MemorySessionStore()),
  accessProvider.overrideWith(OwnerAccess.new),
];

List<Override> signedInOverrides([FakeApi? api]) => [
  apiClientProvider.overrideWithValue(api ?? FakeApi()),
  sessionStoreProvider.overrideWithValue(MemorySessionStore()),
  accessProvider.overrideWith(SignedInAccess.new),
];

List<Override> accessOverrides(FakeApi api, MemorySessionStore store) => [
  apiClientProvider.overrideWithValue(api),
  sessionStoreProvider.overrideWithValue(store),
  googleButtonProvider.overrideWithValue(
    (onIdToken) => TextButton(
      onPressed: () => onIdToken('fake-id-token'),
      child: const Text('Masuk dengan Google'),
    ),
  ),
];

class ManagerAccess extends AccessController {
  @override
  Future<AccessState> build() async => const SignedIn(
    testDevice,
    EmployeeSession(
      employeeId: 'e-manager',
      displayName: 'Dewi',
      roleName: 'Manager',
      permissions: ['pos.sell', 'inventory.view', 'inventory.manage'],
      token: 'employee-token',
    ),
  );
}

List<Override> managerOverrides(FakeApi api) => [
  apiClientProvider.overrideWithValue(api),
  sessionStoreProvider.overrideWithValue(MemorySessionStore()),
  accessProvider.overrideWith(ManagerAccess.new),
];
