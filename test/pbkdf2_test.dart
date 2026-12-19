import 'package:flutter_test/flutter_test.dart';
import 'package:fnb_pos/core/pbkdf2.dart';

void main() {
  test('PBKDF2 sama dengan hash_pbkdf2 di server (PHP)', () {
    // php -r 'echo hash_pbkdf2("sha256","1234","00112233445566778899aabbccddeeff",1000,64);'
    const expected =
        '181d3d346b16a08b15822de7be8972c1c68da2b1d6d1a7589d937321c25f0f29';
    expect(
      pbkdf2Sha256Hex('1234', '00112233445566778899aabbccddeeff', 1000),
      expected,
    );
    expect(
      pbkdf2Sha256Hex('9999', '00112233445566778899aabbccddeeff', 1000),
      isNot(expected),
    );
  });

  test('vektor RFC 7914 (password/NaCl, 1 iterasi)', () {
    // Blok pertama PBKDF2-HMAC-SHA256("passwd","salt",1) dari RFC 7914 bagian 11.
    expect(
      pbkdf2Sha256Hex('passwd', 'salt', 1),
      '55ac046e56e3089fec1691c22544b605f94185216dde0465e68b9d57c20dacbc',
    );
  });
}
