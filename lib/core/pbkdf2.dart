import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';

/// PBKDF2-HMAC-SHA256 satu blok (32 byte) dalam heks, sama dengan
/// `hash_pbkdf2('sha256', pin, salt, iterations, 64)` di server.
/// `salt` dipakai apa adanya sebagai teks.
String pbkdf2Sha256Hex(String password, String salt, int iterations) {
  final hmac = Hmac(sha256, utf8.encode(password));
  final first = Uint8List.fromList([...utf8.encode(salt), 0, 0, 0, 1]);
  var u = Uint8List.fromList(hmac.convert(first).bytes);
  final t = Uint8List.fromList(u);
  for (var i = 1; i < iterations; i++) {
    u = Uint8List.fromList(hmac.convert(u).bytes);
    for (var j = 0; j < t.length; j++) {
      t[j] ^= u[j];
    }
  }
  return t.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
}

String _derive((String, String, int) args) =>
    pbkdf2Sha256Hex(args.$1, args.$2, args.$3);

/// Iterasi besar dijalankan di isolate supaya layar tidak macet.
Future<String> derivePinHash(String pin, String salt, int iterations) =>
    iterations > 20000
    ? compute(_derive, (pin, salt, iterations))
    : Future.value(pbkdf2Sha256Hex(pin, salt, iterations));
