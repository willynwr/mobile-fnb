import 'package:flutter_test/flutter_test.dart';
import 'package:fnb_pos/core/api_client.dart';
import 'package:fnb_pos/core/config.dart';

void main() {
  test('klien API membaca health dari server lokal', () async {
    final health = await ApiClient(apiBaseUrl).health();
    expect(health.database, isTrue);
  });
}
