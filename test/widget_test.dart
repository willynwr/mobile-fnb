import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fnb_pos/app/app.dart';
import 'package:fnb_pos/core/api_client.dart';
import 'package:fnb_pos/features/pos/models.dart';
import 'package:fnb_pos/features/pos/order_slip.dart';
import 'package:fnb_pos/features/pos/register.dart';
import 'package:fnb_pos/features/pos/sample_data.dart';
import 'package:fnb_pos/features/status/status_screen.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fakes.dart';

void main() {
  testWidgets('status: offline lalu terhubung setelah dicek lagi', (
    tester,
  ) async {
    final api = FakeApi(online: false);
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [apiClientProvider.overrideWithValue(api)],
        child: const MaterialApp(home: StatusScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Server tidak terjangkau'), findsOneWidget);

    api.online = true;
    await tester.tap(find.text('Cek lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Server terhubung'), findsOneWidget);
  });

  testWidgets('kasir: buka shift, pesan dengan modifier, bayar tunai', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(overrides: signedInOverrides(), child: const FnbPosApp()),
    );
    await tester.pumpAndSettle();

    Future<void> tap(Finder finder) async {
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    expect(find.text('Penjualan shift ini'), findsOneWidget);
    await tap(find.text('Kasir'));
    await tap(find.widgetWithText(TextButton, 'Buka shift'));
    await tester.enterText(find.byType(TextField).last, '100000');
    await tester.pump();
    await tap(find.widgetWithText(FilledButton, 'Buka shift'));
    await tap(find.text('Kasir').last);

    await tap(find.text('Es kopi susu'));
    expect(find.text('Pilih level gula dulu'), findsOneWidget);
    await tap(find.text('Gula sedikit'));
    await tap(find.text('Es normal'));
    await tap(find.text('Boba +Rp4.000'));
    await tap(find.text('Tambah Rp22.000'));

    await tap(find.text('Lihat pesanan (1)'));
    await tap(find.widgetWithText(FilledButton, 'Bayar'));
    await tap(find.text('Rp50.000'));
    expect(find.text('Rp25.800'), findsOneWidget); // 50.000 - 24.200
    await tap(find.text('Selesaikan pembayaran'));
    expect(find.text('Pembayaran selesai'), findsOneWidget);

    await tap(find.text('Pesanan baru'));
    expect(find.text('Lihat pesanan (1)'), findsNothing);
  });

  for (final size in const [Size(360, 640), Size(844, 390), Size(1280, 800)]) {
    testWidgets('pesanan tidak terpotong di layar $size', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(overrides: signedInOverrides(), child: const FnbPosApp()),
      );
      await tester.pumpAndSettle();

      final container = ProviderScope.containerOf(
        tester.element(find.byType(FnbPosApp)),
      );
      await tester.tap(find.text('Kasir'));
      await tester.pumpAndSettle();
      final register = container.read(registerProvider.notifier);
      for (final item in sampleMenu.take(5)) {
        register.addLine(CartLine(item: item));
      }
      await tester.pumpAndSettle();
      if (size.width < 840) {
        await tester.tap(find.text('Lihat pesanan (5)'));
        await tester.pumpAndSettle();
      }
      expect(tester.takeException(), isNull);

      // Tanpa shift, tombol bayar mengantar ke layar buka shift.
      final open = find.widgetWithText(FilledButton, 'Buka shift untuk bayar');
      if (open.evaluate().isEmpty) {
        // layar pendek: footer belum dibangun, gulir sampai ada
        await tester.drag(find.byType(OrderSlip), const Offset(0, -1000));
        await tester.pumpAndSettle();
      }
      await tester.ensureVisible(open);
      await tester.pumpAndSettle();
      await tester.tap(open);
      await tester.pumpAndSettle();
      expect(find.text('Modal kas awal'), findsOneWidget);
    });
  }
}
