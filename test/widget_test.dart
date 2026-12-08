import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fnb_pos/app/app.dart';
import 'package:fnb_pos/core/api_client.dart';

class FakeApi implements ApiClient {
  FakeApi(this.online);

  bool online;

  @override
  Future<ServerHealth> health() async {
    if (!online) throw Exception('offline');
    return ServerHealth(database: true, serverTime: DateTime.utc(2026));
  }
}

void main() {
  testWidgets('menampilkan offline lalu terhubung setelah dicek lagi', (
    tester,
  ) async {
    final api = FakeApi(false);
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [apiClientProvider.overrideWithValue(api)],
        child: const FnbPosApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Server tidak terjangkau'), findsOneWidget);

    api.online = true;
    await tester.tap(find.text('Cek lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Server terhubung'), findsOneWidget);
  });
}
