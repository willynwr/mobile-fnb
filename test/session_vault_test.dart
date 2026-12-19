import 'package:flutter_test/flutter_test.dart';
import 'package:fnb_pos/features/access/models.dart';
import 'package:fnb_pos/features/access/session_vault.dart';

void main() {
  const session = EmployeeSession(
    employeeId: 'e1',
    displayName: 'Sari',
    roleName: 'Cashier',
    permissions: ['pos.sell'],
    token: 't',
  );

  test('sesi diingat 15 menit, hanya untuk HP yang sama', () async {
    var now = DateTime.utc(2026, 1, 1, 8);
    final vault = MemorySessionVault();
    final remembered = RememberedSession(vault, clock: () => now);

    await remembered.save('d1', session);
    now = now.add(const Duration(minutes: 14));
    expect((await remembered.restore('d1'))?.token, 't');

    now = now.add(const Duration(minutes: 2));
    expect(await remembered.restore('d1'), isNull);
    expect(vault.value, isNull);

    await remembered.save('d1', session);
    expect(await remembered.restore('d2'), isNull);
  });
}
