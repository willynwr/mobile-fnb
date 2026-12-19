import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fnb_pos/core/api_client.dart';
import 'package:fnb_pos/features/access/access_controller.dart';
import 'package:fnb_pos/features/pos/models.dart';
import 'package:fnb_pos/features/pos/register.dart';
import 'package:fnb_pos/features/pos/sales_sync.dart';
import 'package:fnb_pos/features/pos/sample_data.dart';

import 'support/fakes.dart';

void main() {
  test(
    'penjualan offline disimpan, lalu terkirim sekali saat online',
    () async {
      final api = FakeApi(online: false);
      final container = ProviderContainer(
        overrides: signedInOverrides(api),
        retry: (_, _) => null,
      );
      addTearDown(container.dispose);
      await container.read(accessProvider.future);
      container.listen(salesSyncProvider, (_, _) {});
      expect(container.read(apiClientProvider), api);

      final register = container.read(registerProvider.notifier);
      register.openShift(0);
      register.addLine(CartLine(item: sampleMenu.first));
      final total = container.read(registerProvider).totals.total;
      final sale = register.pay(PaymentMethod.cash, total);

      final sync = container.read(salesSyncProvider.notifier);
      await sync.add(sale);
      expect(container.read(salesSyncProvider), 1);
      expect(api.receivedSales, isEmpty);

      api.online = true;
      await sync.flush();
      await sync.flush();
      expect(container.read(salesSyncProvider), 0);
      expect(api.receivedSales.single['total'], total);
      expect(api.receivedSales.single['cashier_profile_id'], 'e1');
    },
  );
}
