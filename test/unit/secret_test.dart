import 'package:flutter_test/flutter_test.dart';
import 'package:numora_flutter/core/secret.dart';

void main() {
  group('secret code hashing', () {
    test('hash is salted and verifiable', () {
      final record = makeSecretRecord('1234');
      expect(record.codeSalt, isNotEmpty);
      expect(record.codeHash, sha256Hex('${record.codeSalt}:1234'));
      expect(verifySecret(record, '1234'), isTrue);
      expect(verifySecret(record, '0000'), isFalse);
      expect(verifySecret(record, ''), isFalse);
    });

    test('two records for the same secret differ by salt', () {
      final a = makeSecretRecord('4321');
      final b = makeSecretRecord('4321');
      expect(a.codeSalt, isNot(b.codeSalt));
      expect(a.codeHash, isNot(b.codeHash));
      expect(verifySecret(a, '4321'), isTrue);
      expect(verifySecret(b, '4321'), isTrue);
    });

    test('validation enforces 4-8 digits', () {
      expect(validateSecret(''), 'Please choose a secret code.');
      expect(validateSecret('123'), isNotNull);
      expect(validateSecret('12345'), isNull);
      expect(validateSecret('12345678'), isNull);
      expect(validateSecret('123456789'), isNotNull);
      expect(validateSecret('12a4'), isNotNull);
      expect(validateSecret('abcd'), isNotNull);
    });

    test('empty salt never verifies', () {
      expect(verifySecret(const SecretRecord(codeSalt: '', codeHash: 'abc'), '1234'), isFalse);
    });
  });
}
