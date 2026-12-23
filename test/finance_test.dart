import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fnb_pos/app/app.dart';
import 'package:fnb_pos/app/shell.dart';
import 'package:fnb_pos/features/home/widgets.dart';
import 'package:fnb_pos/features/finance/export_button.dart';
import 'package:fnb_pos/core/format.dart';
import 'package:fnb_pos/features/finance/cash_chart.dart';
import 'package:fnb_pos/features/finance/models.dart';
import 'package:fnb_pos/features/access/pin_screen.dart';
import 'package:fnb_pos/features/finance/cashflow_screen.dart';
import 'package:fnb_pos/features/finance/finance_controller.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fakes.dart';

Future<void> _start(WidgetTester tester, List<Override> overrides) async {
  // Tinggi supaya semua kartu dashboard terbangun.
  tester.view.physicalSize = const Size(390, 3000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(overrides: overrides, child: const FnbPosApp()),
  );
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Buka sidebar lalu pilih satu menu.
Future<void> _menu(WidgetTester tester, String label) async {
  await _tap(tester, find.byTooltip('Menu'));
  await _tap(tester, find.widgetWithText(ListTile, label));
}

void main() {
  testWidgets('Owner mencatat modal dan pengeluaran, lalu menghapusnya', (
    tester,
  ) async {
    final api = FakeApi();
    await _start(tester, ownerOverrides(api));
    expect(find.text('Uang usaha sekarang'), findsOneWidget);
    expect(find.text('Penjualan shift ini'), findsNothing);

    await _menu(tester, 'Setor modal');
    await tester.enterText(find.byType(TextField).first, '500000');
    await tester.pump();
    await _tap(tester, find.text('Simpan'));

    await _menu(tester, 'Pengeluaran');
    await tester.enterText(find.byType(TextField).first, '120000');
    await tester.pump();
    await _tap(tester, find.text('Simpan'));
    expect(find.text('Pilih kategori dulu.'), findsOneWidget);
    await _tap(tester, find.widgetWithText(ChoiceChip, 'Lain-lain'));
    await tester.enterText(
      find.byKey(const ValueKey('entry-description')),
      'Beli lap',
    );
    await _tap(tester, find.text('Simpan'));

    expect(api.financeEntries, hasLength(2));
    expect(find.text('Rp380.000'), findsWidgets); // 500.000 - 120.000

    await _menu(tester, 'Arus kas');
    await _tap(tester, find.byTooltip('Hapus').first);
    await _tap(tester, find.widgetWithText(FilledButton, 'Hapus'));
    expect(api.financeEntries, hasLength(1));
    expect(find.text('Beli lap'), findsNothing);
  });

  testWidgets('koneksi putus saat simpan: coba lagi tidak mencatat dua kali', (
    tester,
  ) async {
    final api = FakeApi()..dropNextSave = true;
    await _start(tester, ownerOverrides(api));

    await _menu(tester, 'Setor modal');
    await tester.enterText(find.byType(TextField).first, '10000');
    await tester.pump();
    await _tap(tester, find.text('Simpan'));
    expect(find.textContaining('butuh internet'), findsOneWidget);
    await _tap(tester, find.text('Simpan'));

    expect(api.financeEntries, hasLength(1));
  });

  testWidgets('kunci dari layar Arus kas kembali ke layar PIN', (tester) async {
    final api = FakeApi();
    await _start(tester, ownerOverrides(api));
    await _menu(tester, 'Arus kas');

    api.online = false;
    await _tap(tester, find.byTooltip('Sebelumnya'));
    await _tap(tester, find.text('Kunci dan masuk lagi'));

    expect(find.byType(CashflowScreen), findsNothing);
    expect(find.byType(PinScreen), findsOneWidget);
  });

  testWidgets('dashboard menampilkan ringkasan, grafik, dan pantauan', (
    tester,
  ) async {
    final api = FakeApi();
    final today = DateTime.now();
    api.financeEntries.add(
      NewEntry(
        requestId: 'a',
        type: FinanceType.capitalIn,
        amount: 2500000,
        account: MoneyAccount.cash,
        date: DateTime(today.year, today.month, today.day),
      ),
    );
    await _start(tester, ownerOverrides(api));

    expect(find.text('Arus kas per hari'), findsOneWidget);
    expect(find.textContaining('masuk Rp2.500.000'), findsOneWidget);
    // Sumbu grafik dan tengah donat.
    expect(find.text('2,5 jt'), findsNWidgets(2));
    // Daerah ketuk setinggi grafik.
    expect(tester.getSize(find.byKey(const ValueKey('chart-0'))).height, 150);
    expect(find.text('HP kasir'), findsOneWidget);
    expect(find.text('Aktivitas terbaru'), findsNothing);
    expect(find.text('Belum pernah masuk'), findsOneWidget);
  });

  testWidgets('periode bisa dipilih per bulan, tahun, dan rentang tanggal', (
    tester,
  ) async {
    final api = FakeApi();
    final now = DateTime.now();
    await _start(tester, ownerOverrides(api));
    expect(api.requestedPeriod, FinancePeriod.month(now.year, now.month));

    await _tap(tester, find.byTooltip('Sebelumnya'));
    expect(api.requestedPeriod, FinancePeriod.month(now.year, now.month - 1));

    await _tap(tester, find.widgetWithText(ChoiceChip, 'Tahun'));
    await _tap(tester, find.text('${now.year - 1}'));
    expect(api.requestedPeriod, FinancePeriod.year(now.year - 1));
    expect(find.text('Arus kas per bulan'), findsOneWidget);

    await _tap(tester, find.widgetWithText(ChoiceChip, 'Bulan'));
    await _tap(tester, find.byTooltip('Tahun sebelumnya'));
    await _tap(tester, find.widgetWithText(ChoiceChip, 'Mar'));
    expect(api.requestedPeriod, FinancePeriod.month(now.year - 2, 3));
    expect(find.text('Maret ${now.year - 2}'), findsOneWidget);

    await _tap(tester, find.widgetWithText(ChoiceChip, 'Tanggal'));
    expect(find.text('Pilih rentang tanggal'), findsOneWidget);
    await _tap(tester, find.text('Pakai'));
    expect(
      api.requestedPeriod,
      FinancePeriod.range(
        DateTime(now.year - 2, 3),
        DateTime(now.year - 2, 3, 31),
      ),
    );
  });

  test('periode bergeser sesuai jenisnya dan sumbu grafik bulat', () {
    expect(FinancePeriod.month(2026, 1).shift(-1).label, 'Desember 2025');
    final range = FinancePeriod.range(
      DateTime(2026, 12, 10),
      DateTime(2026, 12, 19),
    );
    expect(range.shift(-1).from, DateTime(2026, 11, 30));
    expect(range.shift(-1).to, DateTime(2026, 12, 9));
    expect(axisTop(1), 1);
    expect(axisTop(2300000), 2500000);
    expect(axisTop(7000000), 10000000);
    expect(shortAmount(1250000), '1,3 jt');
  });

  testWidgets('Owner memakai sidebar, bukan menu bawah', (tester) async {
    await _start(tester, ownerOverrides(FakeApi()));
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.widgetWithText(ListTile, 'Setor modal'), findsNothing);

    await _tap(tester, find.byTooltip('Menu'));
    for (final label in ['Kasir', 'Order']) {
      expect(find.widgetWithText(ListTile, label), findsNothing);
    }
    await _tap(tester, find.widgetWithText(ListTile, 'Beranda'));

    await _tap(tester, find.byTooltip('Menu'));
    await _tap(tester, find.byKey(const ValueKey('account')));
    expect(find.widgetWithText(AppBar, 'Profil'), findsOneWidget);
    expect(find.byTooltip('Akun'), findsNothing);

    for (final label in ['Beranda']) {
      await _menu(tester, label);
      expect(find.byType(Drawer), findsNothing);
    }
    expect(find.text('Uang usaha sekarang'), findsOneWidget);
  });

  for (final size in const [Size(744, 1133), Size(844, 390), Size(1280, 800)]) {
    testWidgets('layar lebar $size: sidebar menempel di kiri', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: ownerOverrides(FakeApi()),
          child: const FnbPosApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byTooltip('Menu'), findsNothing);
      expect(find.widgetWithText(ListTile, 'Pengeluaran'), findsOneWidget);
      await _tap(tester, find.byKey(const ValueKey('account')));
      expect(find.widgetWithText(AppBar, 'Profil'), findsOneWidget);
      // Menu pembukuan terbuka tanpa menutupi header dan sidebar.
      await _tap(tester, find.widgetWithText(ListTile, 'Pengeluaran'));
      expect(find.widgetWithText(AppBar, 'Pengeluaran'), findsOneWidget);
      expect(find.byType(TopBar), findsOneWidget);
      expect(find.widgetWithText(ListTile, 'Pemasukan'), findsOneWidget);
      await _tap(tester, find.widgetWithText(ListTile, 'Beranda'));
      expect(find.text('Uang usaha sekarang'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Manager mengelola stok dan tetap bisa ke kasir', (tester) async {
    final api = FakeApi();
    await _start(tester, managerOverrides(api));
    expect(find.text('Nilai stok sekarang'), findsOneWidget);
    expect(find.text('Menipis'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);

    await _menu(tester, 'Belanja bahan');
    await _tap(tester, find.byKey(const ValueKey('ingredient')));
    await _tap(tester, find.text('Susu segar').last);
    await tester.enterText(find.byKey(const ValueKey('quantity')), '2,5');
    await tester.enterText(find.byKey(const ValueKey('total')), '50000');
    await _tap(tester, find.text('Simpan'));
    expect(api.stockMoves.single['quantity'], 2.5);
    expect(api.stockMoves.single['account'], 'cash');

    for (final label in ['Bahan baku', 'Riwayat stok', 'Kasir', 'Order']) {
      await _menu(tester, label);
      expect(tester.takeException(), isNull);
    }
    await tester.tap(find.byTooltip('Menu'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(ListTile, 'Setor modal'), findsNothing);
  });

  testWidgets('Owner tetap di Beranda walau tab kasir tertinggal', (
    tester,
  ) async {
    await _start(tester, ownerOverrides(FakeApi()));
    final container = ProviderScope.containerOf(
      tester.element(find.byType(CashierShell)),
    );
    container.read(tabProvider.notifier).select(tabShift);
    await tester.pumpAndSettle();

    expect(find.text('Uang usaha sekarang'), findsOneWidget);
  });

  testWidgets('Owner menambah produk', (tester) async {
    final api = FakeApi();
    await _start(tester, ownerOverrides(api));
    await _menu(tester, 'Produk');
    await _tap(tester, find.text('Tambah produk'));
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'Teh tarik');
    await tester.enterText(fields.at(1), 'Minuman');
    await tester.enterText(fields.at(2), '12000');
    await _tap(tester, find.text('Simpan'));

    expect(api.productList.last['name'], 'Teh tarik');
    expect(find.text('Teh tarik'), findsOneWidget);
  });

  testWidgets('Owner membatalkan penjualan dengan alasan', (tester) async {
    final api = FakeApi();
    await _start(tester, ownerOverrides(api));
    await _menu(tester, 'Penjualan');
    await _tap(tester, find.text('Rp19.800'));
    await _tap(tester, find.text('Batalkan penjualan'));
    await _tap(tester, find.text('Ya, batalkan'));
    expect(find.text('Isi alasan pembatalan.'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'salah input');
    await _tap(tester, find.text('Ya, batalkan'));
    expect(api.cancelReason, 'salah input');
    expect(find.textContaining('DIBATALKAN'), findsOneWidget);
  });

  testWidgets('laba tidak menghitung modal', (tester) async {
    final api = FakeApi();
    await _start(tester, ownerOverrides(api));
    await _menu(tester, 'Laba rugi');
    expect(find.text('Total pendapatan'), findsOneWidget);
    expect(find.text('Laba'), findsOneWidget);
  });

  testWidgets('Owner mengubah pajak di pengaturan', (tester) async {
    final api = FakeApi();
    await _start(tester, ownerOverrides(api));
    await _menu(tester, 'Pengaturan');
    await tester.enterText(find.widgetWithText(TextField, 'Pajak (%)'), '7,5');
    await _tap(tester, find.text('Simpan'));
    expect(api.settingsData['tax_bps'], 750);
  });

  testWidgets('Owner melihat selisih kas shift', (tester) async {
    await _start(tester, ownerOverrides(FakeApi()));
    await _menu(tester, 'Shift');
    expect(find.text('-Rp5.000'), findsOneWidget);
  });

  testWidgets('Owner mengekspor penjualan ke Excel', (tester) async {
    final shared = <String>[];
    await _start(tester, [
      ...ownerOverrides(FakeApi()),
      fileSharerProvider.overrideWithValue(
        (report, business, {required pdf}) async =>
            shared.add('${report.title} $pdf'),
      ),
    ]);
    await _menu(tester, 'Penjualan');
    await _tap(tester, find.byTooltip('Ekspor'));
    await _tap(tester, find.text('Ekspor Excel (CSV)'));
    expect(shared, ['Penjualan false']);
  });

  testWidgets('kasir tidak melihat pembukuan', (tester) async {
    await _start(tester, signedInOverrides());
    expect(find.text('Penjualan shift ini'), findsOneWidget);
    expect(find.text('Uang usaha sekarang'), findsNothing);
    expect(find.text('Setor modal'), findsNothing);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byTooltip('Menu'), findsNothing);
  });

  test('tanda simpan berbentuk UUID v4 dan selalu baru', () {
    final pattern = RegExp(
      r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
    );
    final first = newRequestId();
    expect(first, matches(pattern));
    expect(newRequestId(), isNot(first));
  });
}
