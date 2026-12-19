import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:kickoff/core/utils/password_hasher.dart';
import 'package:kickoff/core/utils/sha256.dart';

String a(int n) => 'a' * n;

void main() {
  group('Sha256', () {
    test('matches the official FIPS test vectors', () {
      expect(
        Sha256.hex(utf8.encode('')),
        equals(
          'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855',
        ),
      );
      expect(
        Sha256.hex(utf8.encode('abc')),
        equals(
          'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad',
        ),
      );
      expect(
        Sha256.hex(
          utf8.encode(
            'abcdbcdecdefdefgefghfghighijhijkijkljklmklmnlmnomnopnopq',
          ),
        ),
        equals(
          '248d6a61d20638b8e5c026930c3e6039a33ce45964ff2167f6ecedd419db06c1',
        ),
      );
    });

    test('is correct around the padding boundaries (checked against hashlib)', () {
      const expected = <int, String>{
        1: 'ca978112ca1bbdcafac231b39a23dc4da786eff8147c4e72b9807785afee48bb',
        55: '9f4390f8d30c2dd92ec9f095b65e2b9ae9b0a925a5258e241c9f1e910f734318',
        56: 'b35439a4ac6f0948b6d6f9e3c6af0f5f590ce20f1bde7090ef7970686ec6738a',
        57: 'f13b2d724659eb3bf47f2dd6af1accc87b81f09f59f2b75e5c0bed6589dfe8c6',
        63: '7d3e74a05d7db15bce4ad9ec0658ea98e3f06eeecf16b4c6fff2da457ddc2f34',
        64: 'ffe054fe7ae0cb6dc65c3af9b61d5209f439851db43d0ba5997337df154668eb',
        65: '635361c48bb9eab14198e76ea8ab7f1a41685d6ad62aa9146d301d4f17eb0ae0',
        119: '31eba51c313a5c08226adf18d4a359cfdfd8d2e816b13f4af952f7ea6584dcfb',
        120: '2f3d335432c70b580af0e8e1b3674a7c020d683aa5f73aaaedfdc55af904c21c',
        128: '6836cf13bac400e9105071cd6af47084dfacad4e5e302c94bfed24e013afb73e',
      };
      expected.forEach((length, digest) {
        expect(
          Sha256.hex(utf8.encode(a(length))),
          equals(digest),
          reason: 'length $length',
        );
      });
    });

    test('hashes a million bytes (many blocks)', () {
      expect(
        Sha256.hex(utf8.encode(a(1000000))),
        equals(
          'cdc76e5c9914fb9281a1c7e284d73e67f1809a48a497200e046d39ccc7112cd0',
        ),
      );
    });

    test('handles non-ASCII text', () {
      expect(
        Sha256.hex(utf8.encode('Muhammad Ahmad ✓')),
        equals(
          'a90778c8d6cfda89bbd37114066cd6ed9f391634e5dfc47914e635f274cd43d8',
        ),
      );
    });

    test('digest is always 32 bytes', () {
      expect(Sha256.hash(<int>[]).length, equals(32));
      expect(Sha256.hash(<int>[1, 2, 3]).length, equals(32));
    });
  });

  group('PasswordHasher', () {
    test('same password and salt give the same hash', () {
      expect(
        PasswordHasher.hash('secret1', 'salt'),
        equals(PasswordHasher.hash('secret1', 'salt')),
      );
    });

    test('different salt or password gives a different hash', () {
      final base = PasswordHasher.hash('secret1', 'salt');
      expect(PasswordHasher.hash('secret1', 'salt2'), isNot(equals(base)));
      expect(PasswordHasher.hash('secret2', 'salt'), isNot(equals(base)));
    });

    test('verify accepts the right password and rejects others', () {
      final h = PasswordHasher.hash('secret1', 'abc');
      expect(PasswordHasher.verify('secret1', 'abc', h), isTrue);
      expect(PasswordHasher.verify('Secret1', 'abc', h), isFalse);
      expect(PasswordHasher.verify('secret1', 'abd', h), isFalse);
      expect(PasswordHasher.verify('secret1', 'abc', 'short'), isFalse);
    });

    test('the hash never contains the password', () {
      expect(
        PasswordHasher.hash('hunter2hunter2', 'salt').contains('hunter2'),
        isFalse,
      );
    });

    test('salts are 32 hex characters and unique', () {
      final salts = <String>{
        for (var i = 0; i < 50; i++) PasswordHasher.newSalt(),
      };
      expect(salts.length, equals(50));
      for (final s in salts) {
        expect(RegExp(r'^[0-9a-f]{32}$').hasMatch(s), isTrue);
      }
    });

    test('a seeded random gives a repeatable salt', () {
      expect(
        PasswordHasher.newSalt(math.Random(1)),
        equals(PasswordHasher.newSalt(math.Random(1))),
      );
    });
  });
}
