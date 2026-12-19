import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fnb_pos/app/app.dart';
import 'package:fnb_pos/core/api_client.dart';
import 'package:fnb_pos/features/access/access_controller.dart';
import 'package:fnb_pos/features/access/models.dart';
import 'package:fnb_pos/features/access/session_store.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fakes.dart';

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _pin(WidgetTester tester, String pin) async {
  for (final d in pin.split('')) {
    await tester.tap(find.byKey(ValueKey('pin-$d')));
    await tester.pump();
  }
  await _tap(tester, find.byKey(const ValueKey('pin-OK')));
}

void main() {
  group('PinAuthenticator', () {
    late FakeApi api;
    late MemorySessionStore store;
    late PinAuthenticator auth;
    var now = DateTime.utc(2026, 12, 11, 8);

    setUp(() {
      now = DateTime.utc(2026, 12, 11, 8);
      api = FakeApi();
      store = MemorySessionStore();
      auth = PinAuthenticator(api, store, clock: () => now);
      api.pins['e-owner'] = '1234';
      api.employeeList[0] = const EmployeeInfo(
        id: 'e-owner',
        displayName: 'Owner',
        code: 'OWNER',
        role: RoleInfo(id: 'r-owner', name: 'Owner'),
        permissions: ['pos.sell'],
        isActive: true,
        hasPin: true,
      );
    });

    test('online: profil disimpan dan PIN benar masuk lewat server', () async {
      final list = await auth.loadProfiles(testDevice);
      expect(list.fromCache, isFalse);
      expect(await store.loadProfiles(), hasLength(1));

      final session = await auth.signIn(
        testDevice,
        list.profiles.first,
        '1234',
      );
      expect(session.offline, isFalse);
      expect(api.pinLoginCalls, 1);
    });

    test(
      'online: PIN salah dilempar apa adanya, tanpa mencoba offline',
      () async {
        final list = await auth.loadProfiles(testDevice);
        await expectLater(
          auth.signIn(testDevice, list.profiles.first, '0000'),
          throwsA(
            isA<ApiFailure>().having((e) => e.code, 'code', 'INVALID_PIN'),
          ),
        );
      },
    );

    test('offline: profil dari cache dan PIN diperiksa di HP', () async {
      final profiles = (await auth.loadProfiles(testDevice)).profiles;
      api.online = false;

      final list = await auth.loadProfiles(testDevice);
      expect(list.fromCache, isTrue);

      final session = await auth.signIn(testDevice, profiles.first, '1234');
      expect(session.offline, isTrue);
      expect(session.displayName, 'Owner');
    });

    test('offline: lima kali salah mengunci, PIN benar pun ditolak sampai waktunya lewat', () async {
      final profiles = (await auth.loadProfiles(testDevice)).profiles;
      api.online = false;

      for (var i = 1; i <= 4; i++) {
        await expectLater(
          auth.signIn(testDevice, profiles.first, '0000'),
          throwsA(
            isA<ApiFailure>()
                .having((e) => e.code, 'code', 'INVALID_PIN')
                .having((e) => e.attemptsLeft, 'sisa', 5 - i),
          ),
        );
      }
      await expectLater(
        auth.signIn(testDevice, profiles.first, '0000'),
        throwsA(isA<ApiFailure>().having((e) => e.code, 'code', 'PIN_LOCKED')),
      );
      await expectLater(
        auth.signIn(testDevice, profiles.first, '1234'),
        throwsA(isA<ApiFailure>().having((e) => e.code, 'code', 'PIN_LOCKED')),
      );

      now = now.add(const Duration(minutes: 16));
      expect(
        (await auth.signIn(testDevice, profiles.first, '1234')).offline,
        isTrue,
      );
    });

    test('offline tanpa verifier (profil tak dikenal) gagal jelas', () async {
      api.online = false;
      const unknown = EmployeeInfo(
        id: 'x',
        displayName: 'X',
        code: 'X',
        role: RoleInfo(id: 'r', name: 'Cashier'),
        permissions: [],
        isActive: true,
        hasPin: true,
      );
      await expectLater(
        auth.signIn(testDevice, unknown, '1234'),
        throwsA(isA<ApiFailure>().having((e) => e.isNetwork, 'network', true)),
      );
    });
  });

  Future<void> pumpApp(
    WidgetTester tester,
    FakeApi api,
    MemorySessionStore store,
  ) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: accessOverrides(api, store),
        child: const FnbPosApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'pairing: Owner masuk, buat PIN Settings, daftarkan HP, atur PIN, lalu kasir masuk',
    (tester) async {
      final api = FakeApi();
      final store = MemorySessionStore();
      await pumpApp(tester, api, store);

      expect(find.text('Langkah 1 dari 3 · Masuk Owner'), findsOneWidget);
      expect(find.text('Masuk dengan Google'), findsOneWidget);
      await _tap(tester, find.text('Masuk mode pengembangan'));

      // PIN Settings baru: harus sama dua kali.
      expect(find.text('Buat PIN Settings'), findsOneWidget);
      await tester.enterText(find.byType(TextField).at(0), '123456');
      await tester.enterText(find.byType(TextField).at(1), '654321');
      await _tap(tester, find.text('Buat PIN dan lanjut'));
      expect(find.text('Kedua PIN belum sama.'), findsOneWidget);
      await tester.enterText(find.byType(TextField).at(1), '123456');
      await _tap(tester, find.text('Buat PIN dan lanjut'));

      // Daftarkan HP.
      expect(find.text('Langkah 2 dari 3 · Daftarkan HP'), findsOneWidget);
      await _tap(tester, find.text('Daftarkan'));
      expect(find.text('Langkah 3 dari 3 · Atur karyawan'), findsOneWidget);
      expect((await store.loadDevice())?.code, 'HP01');

      // "Mulai pakai" terkunci sampai ada yang punya PIN.
      final start = find.widgetWithText(FilledButton, 'Mulai pakai');
      expect(tester.widget<FilledButton>(start).onPressed, isNull);

      await _tap(tester, find.byKey(const ValueKey('menu-OWNER')));
      await _tap(tester, find.text('Atur PIN'));
      await tester.enterText(find.byKey(const ValueKey('new-pin')), '1234');
      await tester.pump();
      await _tap(tester, find.text('Simpan'));
      expect(tester.widget<FilledButton>(start).onPressed, isNotNull);

      await _tap(tester, start);
      expect(find.text('Siapa yang bertugas?'), findsOneWidget);
      expect(
        find.text('Kopi Contoh'),
        findsNothing,
      ); // nama usaha default "Usaha Saya"
      expect(find.text('Usaha Saya'), findsOneWidget);

      // Pilih Owner, PIN salah lalu benar.
      await _tap(tester, find.byKey(const ValueKey('profile-OWNER')));
      await _pin(tester, '0000');
      expect(find.textContaining('PIN salah'), findsOneWidget);
      await _pin(tester, '1234');
      expect(find.text('Kasir'), findsWidgets); // masuk ke shell kasir
      expect(find.text('Siapa yang bertugas?'), findsNothing);
    },
  );

  testWidgets(
    'HP yang sudah terdaftar langsung minta PIN, dan bisa dikunci lagi',
    (tester) async {
      final api = FakeApi()..pins['e-owner'] = '1234';
      api.employeeList[0] = const EmployeeInfo(
        id: 'e-owner',
        displayName: 'Owner',
        code: 'OWNER',
        role: RoleInfo(id: 'r-owner', name: 'Owner'),
        permissions: ['pos.sell'],
        isActive: true,
        hasPin: true,
      );
      final store = MemorySessionStore()..device = testDevice;
      await pumpApp(tester, api, store);

      expect(find.text('Kopi Contoh'), findsOneWidget);
      await _tap(tester, find.byKey(const ValueKey('profile-OWNER')));
      await _pin(tester, '1234');

      await _tap(tester, find.text('Profil'));
      expect(find.text('Owner'), findsWidgets);
      await _tap(tester, find.text('Kunci / ganti karyawan'));
      expect(find.text('Siapa yang bertugas?'), findsOneWidget);
    },
  );

  testWidgets('tanpa internet: PIN tetap bisa dipakai dari data tersimpan', (
    tester,
  ) async {
    final api = FakeApi()..pins['e-owner'] = '1234';
    api.employeeList[0] = const EmployeeInfo(
      id: 'e-owner',
      displayName: 'Owner',
      code: 'OWNER',
      role: RoleInfo(id: 'r-owner', name: 'Owner'),
      permissions: ['pos.sell'],
      isActive: true,
      hasPin: true,
    );
    final store = MemorySessionStore()..device = testDevice;
    await store.saveProfiles(await api.employees('device-token'));
    api.online = false;
    await pumpApp(tester, api, store);

    expect(find.text('Mode offline: PIN diperiksa di HP ini.'), findsOneWidget);
    await _tap(tester, find.byKey(const ValueKey('profile-OWNER')));
    await _pin(tester, '1234');
    await _tap(tester, find.text('Profil'));
    expect(find.text('Owner · mode offline'), findsOneWidget);
  });

  testWidgets(
    'perangkat yang dicabut Owner kembali ke layar setup dengan pemberitahuan',
    (tester) async {
      final api = FakeApi()..deviceRevoked = true;
      final store = MemorySessionStore()..device = testDevice;
      await pumpApp(tester, api, store);

      expect(
        find.text('Perangkat ini sudah dicabut oleh Owner.'),
        findsOneWidget,
      );
      expect(find.text('Langkah 1 dari 3 · Masuk Owner'), findsOneWidget);
      expect(await store.loadDevice(), isNull);
    },
  );

  testWidgets('tombol mode pengembangan tersembunyi bila tidak diaktifkan', (
    tester,
  ) async {
    final api = FakeApi();
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: accessOverrides(api, MemorySessionStore(), devLogin: false),
        child: const FnbPosApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Masuk mode pengembangan'), findsNothing);
    expect(find.text('Masuk dengan Google'), findsOneWidget);
  });
}
