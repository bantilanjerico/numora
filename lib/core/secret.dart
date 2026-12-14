import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';

/// Salted SHA-256 secret-code hashing, wire-compatible with the
/// React Native app's utils/secret.js implementation.
String sha256Hex(String input) => sha256.convert(utf8.encode(input)).toString();

String randomHex(int bytes) {
  final rand = Random.secure();
  return List.generate(bytes, (_) => rand.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
}

class SecretRecord {
  const SecretRecord({required this.codeSalt, required this.codeHash});
  final String codeSalt;
  final String codeHash;
}

SecretRecord makeSecretRecord(String secret) {
  final salt = randomHex(16);
  return SecretRecord(codeSalt: salt, codeHash: sha256Hex('$salt:$secret'));
}

String? validateSecret(String? secret) {
  final value = (secret ?? '').trim();
  if (value.isEmpty) return 'Please choose a secret code.';
  if (!RegExp(r'^\d{4,8}$').hasMatch(value)) {
    return 'Use 4 to 8 numbers for your secret code.';
  }
  return null;
}

bool verifySecret(SecretRecord record, String secret) {
  if (record.codeSalt.isEmpty) return false;
  return sha256Hex('${record.codeSalt}:$secret') == record.codeHash;
}
