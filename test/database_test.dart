import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fnb_pos/core/database.dart';

void main() {
  test('database lokal bisa tulis dan baca', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    await db
        .into(db.appMeta)
        .insert(AppMetaCompanion.insert(key: 'device_code', value: 'HP01'));

    expect((await db.select(db.appMeta).getSingle()).value, 'HP01');
  });
}
