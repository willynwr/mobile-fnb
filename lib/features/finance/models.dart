/// Data pembukuan Owner, sesuai balasan `/finance` dan `/monitor`.
library;

import '../../core/format.dart';

enum FinanceType {
  expense('expense', 'Pengeluaran'),
  income('income', 'Pemasukan'),
  capitalIn('capital_in', 'Setor modal'),
  ownerDraw('owner_draw', 'Tarik pribadi'),
  transfer('transfer', 'Pindah uang'),
  stockPurchase('stock_purchase', 'Belanja bahan');

  const FinanceType(this.code, this.label);

  factory FinanceType.fromCode(String code) =>
      values.firstWhere((t) => t.code == code);

  final String code;
  final String label;

  /// Menambah (+1), mengurangi (-1), atau hanya memindahkan (0) uang usaha.
  int get direction => switch (this) {
    income || capitalIn => 1,
    expense || ownerDraw || stockPurchase => -1,
    transfer => 0,
  };
}

enum MoneyAccount {
  cash('Kas'),
  bank('Bank / e-wallet');

  const MoneyAccount(this.label);

  final String label;
}

enum PeriodMode {
  range('Tanggal'),
  month('Bulan'),
  year('Tahun');

  const PeriodMode(this.label);

  final String label;
}

/// Rentang hari yang sedang dipantau (termasuk kedua ujungnya).
class FinancePeriod {
  const FinancePeriod._(this.mode, this.from, this.to);

  /// `month` di luar 1..12 bergeser ke tahun sebelah.
  FinancePeriod.month(int year, int month)
    : this._(
        PeriodMode.month,
        DateTime(year, month),
        DateTime(year, month + 1, 0),
      );

  FinancePeriod.year(int year)
    : this._(PeriodMode.year, DateTime(year), DateTime(year, 12, 31));

  FinancePeriod.range(DateTime from, DateTime to)
    : this._(
        PeriodMode.range,
        DateTime(from.year, from.month, from.day),
        DateTime(to.year, to.month, to.day),
      );

  final PeriodMode mode;
  final DateTime from;
  final DateTime to;

  String get label => switch (mode) {
    PeriodMode.month => '${longMonths[from.month - 1]} ${from.year}',
    PeriodMode.year => 'Tahun ${from.year}',
    PeriodMode.range when from == to => dayLabel(from),
    PeriodMode.range => '${dayLabel(from)} - ${dayLabel(to)}',
  };

  /// Periode sebelum (-1) atau sesudah (+1) dengan panjang yang sama.
  FinancePeriod shift(int steps) {
    switch (mode) {
      case PeriodMode.month:
        return FinancePeriod.month(from.year, from.month + steps);
      case PeriodMode.year:
        return FinancePeriod.year(from.year + steps);
      case PeriodMode.range:
        // Dihitung di UTC supaya pergantian jam musim tidak mengurangi hari.
        final days =
            DateTime.utc(
              to.year,
              to.month,
              to.day,
            ).difference(DateTime.utc(from.year, from.month, from.day)).inDays +
            1;
        return FinancePeriod.range(
          DateTime(from.year, from.month, from.day + days * steps),
          DateTime(to.year, to.month, to.day + days * steps),
        );
    }
  }

  @override
  bool operator ==(Object other) =>
      other is FinancePeriod &&
      other.mode == mode &&
      other.from == from &&
      other.to == to;

  @override
  int get hashCode => Object.hash(mode, from, to);
}

/// Uang masuk dan keluar pada satu hari atau satu bulan.
class CashPoint {
  const CashPoint(this.date, this.moneyIn, this.moneyOut);

  final DateTime date;
  final int moneyIn;
  final int moneyOut;
}

class FinanceEntry {
  const FinanceEntry({
    required this.id,
    required this.type,
    required this.date,
    required this.description,
    required this.amount,
    required this.account,
    this.category,
  });

  factory FinanceEntry.fromJson(Map<String, dynamic> json) => FinanceEntry(
    id: json['id'] as String,
    type: FinanceType.fromCode(json['type'] as String),
    date: DateTime.parse(json['date'] as String),
    description: json['description'] as String,
    amount: json['amount'] as int,
    account: MoneyAccount.values.byName(json['account'] as String),
    category: json['category'] as String?,
  );

  final String id;
  final FinanceType type;
  final DateTime date;
  final String description;
  final int amount;

  /// Kas atau bank yang dipakai; untuk pindah uang: asalnya.
  final MoneyAccount account;
  final String? category;
}

class ExpenseCategory {
  const ExpenseCategory(this.code, this.name);

  final String code;
  final String name;
}

class FinanceSummary {
  const FinanceSummary({
    required this.cash,
    required this.bank,
    required this.totals,
    required this.byCategory,
    required this.categories,
    required this.entries,
    required this.entryCount,
    this.salesTotal = 0,
    this.salesCount = 0,
    this.topProducts = const [],
    this.salesNet = 0,
    this.productCost = 0,
    this.cogs = 0,
    this.stockLoss = 0,
    required this.series,
    required this.monthly,
  });

  factory FinanceSummary.fromJson(Map<String, dynamic> json) {
    final balances = json['balances'] as Map<String, dynamic>;
    final totals = json['totals'] as Map<String, dynamic>;
    List<Map<String, dynamic>> list(String key) =>
        (json[key] as List).cast<Map<String, dynamic>>();
    return FinanceSummary(
      cash: balances['cash'] as int,
      bank: balances['bank'] as int,
      totals: {
        for (final t in FinanceType.values) t: totals[t.code] as int? ?? 0,
      },
      byCategory: {
        for (final row in list('expense_by_category'))
          row['name'] as String: row['amount'] as int,
      },
      categories: [
        for (final c in list('categories'))
          ExpenseCategory(c['code'] as String, c['name'] as String),
      ],
      entries: list('entries').map(FinanceEntry.fromJson).toList(),
      entryCount: json['entry_count'] as int,
      salesNet: (json['profit'] as Map<String, dynamic>)['sales'] as int,
      productCost:
          (json['profit'] as Map<String, dynamic>)['product_cost'] as int,
      cogs: (json['profit'] as Map<String, dynamic>)['cogs'] as int? ?? 0,
      stockLoss:
          (json['profit'] as Map<String, dynamic>)['stock_loss'] as int? ?? 0,
      salesTotal: (json['sales'] as Map<String, dynamic>)['total'] as int,
      salesCount: (json['sales'] as Map<String, dynamic>)['count'] as int,
      topProducts: [
        for (final p
            in ((json['sales'] as Map<String, dynamic>)['products'] as List)
                .cast<Map<String, dynamic>>())
          (
            name: p['name'] as String,
            quantity: p['quantity'] as int,
            amount: p['amount'] as int,
          ),
      ],
      series: [
        for (final p in list('series'))
          CashPoint(
            DateTime.parse(p['date'] as String),
            p['in'] as int,
            p['out'] as int,
          ),
      ],
      monthly: json['bucket'] == 'month',
    );
  }

  final int cash;
  final int bank;
  final Map<FinanceType, int> totals;

  /// Sudah urut dari yang terbesar.
  final Map<String, int> byCategory;
  final List<ExpenseCategory> categories;
  final List<FinanceEntry> entries;

  /// Jumlah semua catatan periode ini; `entries` hanya yang terbaru.
  final int entryCount;

  /// Penjualan kasir pada periode ini.
  final int salesTotal;
  final int salesCount;

  /// Penjualan tanpa pajak, dan harga modal produk yang terjual.
  final int salesNet;
  final int productCost;

  /// HPP produk beresep, dan bahan terbuang atau selisih opname.
  final int cogs;
  final int stockLoss;

  /// Laba = pendapatan dikurangi HPP, bahan hilang, dan pengeluaran. Belanja
  /// bahan menjadi persediaan, baru terhitung saat terjual. Modal, prive, dan pindah uang
  /// tidak dihitung.
  int get revenue => salesNet + total(FinanceType.income);
  int get profit => revenue - cogs - stockLoss - total(FinanceType.expense);
  final List<({String name, int quantity, int amount})> topProducts;

  /// Urut dari tanggal terlama; `monthly` bila satu titik = satu bulan.
  final List<CashPoint> series;
  final bool monthly;

  int total(FinanceType type) => totals[type] ?? 0;

  int get moneyIn =>
      total(FinanceType.income) + total(FinanceType.capitalIn) + salesTotal;

  int get moneyOut =>
      total(FinanceType.expense) +
      total(FinanceType.ownerDraw) +
      total(FinanceType.stockPurchase);
}

/// Isian satu catatan baru. `requestId` mencegah tercatat dua kali.
class NewEntry {
  const NewEntry({
    required this.requestId,
    required this.type,
    required this.amount,
    required this.account,
    required this.date,
    this.category,
    this.description = '',
  });

  final String requestId;
  final FinanceType type;
  final int amount;
  final MoneyAccount account;
  final DateTime date;
  final String? category;
  final String description;

  Map<String, dynamic> toJson() => {
    'request_id': requestId,
    'type': type.code,
    'amount': amount,
    'account': account.name,
    'date': isoDay(date),
    'category': ?category,
    'description': description,
  };
}

/// Tim, HP, dan aktivitas terbaru.
class Monitor {
  const Monitor({
    required this.employees,
    required this.devices,
    required this.activity,
  });

  factory Monitor.fromJson(Map<String, dynamic> json) {
    List<Map<String, dynamic>> list(String key) =>
        (json[key] as List).cast<Map<String, dynamic>>();
    DateTime? time(Object? value) =>
        value == null ? null : DateTime.parse(value as String).toLocal();
    return Monitor(
      employees: [
        for (final e in list('employees'))
          TeamMember(
            e['name'] as String,
            e['role'] as String,
            time(e['last_login_at']),
          ),
      ],
      devices: [
        for (final d in list('devices'))
          DeviceStatus(
            d['code'] as String,
            d['name'] as String,
            time(d['last_seen_at']),
          ),
      ],
      activity: [
        for (final a in list('activity'))
          Activity(a['action'] as String, a['actor'] as String, time(a['at'])!),
      ],
    );
  }

  final List<TeamMember> employees;
  final List<DeviceStatus> devices;
  final List<Activity> activity;
}

class TeamMember {
  const TeamMember(this.name, this.role, this.lastLogin);

  final String name;
  final String role;
  final DateTime? lastLogin;
}

class DeviceStatus {
  const DeviceStatus(this.code, this.name, this.lastSeen);

  final String code;
  final String name;
  final DateTime? lastSeen;
}

class Activity {
  const Activity(this.action, this.actor, this.at);

  final String action;
  final String actor;
  final DateTime at;
}
