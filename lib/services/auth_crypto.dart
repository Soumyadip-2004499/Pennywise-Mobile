import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';

/// Generates an RFC 4122 v4 UUID cleanly across Android devices.
String generateUuidV4() {
  final rng = Random.secure();
  final bytes = List<int>.generate(16, (_) => rng.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
      '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}

String generateEntityId(String prefix) {
  final ms = DateTime.now().millisecondsSinceEpoch;
  final rng = Random.secure().nextInt(0xffffff).toRadixString(36);
  return '$prefix-$ms-$rng';
}

String _randomHex(int byteLength) {
  final rng = Random.secure();
  return List<int>.generate(byteLength, (_) => rng.nextInt(256))
      .map((b) => b.toRadixString(16).padLeft(2, '0'))
      .join();
}

String _sha256Hex(String input) {
  return sha256.convert(utf8.encode(input)).toString();
}

/// Computes the exact same `sha256$1024$salt$digest` format used in the PennyWise web app,
/// so accounts created on Web can log into Android and vice versa.
String computeSaltedDigest(String password, String salt, {int rounds = 1024}) {
  var digest = _sha256Hex('$salt:$password');
  for (var i = 1; i < rounds; i++) {
    digest = _sha256Hex('$salt:$digest');
  }
  return digest;
}

String hashPassword(String password) {
  final salt = _randomHex(16);
  const rounds = 1024;
  final digest = computeSaltedDigest(password, salt, rounds: rounds);
  return 'sha256\$$rounds\$$salt\$$digest';
}

bool verifyPassword(String password, String storedHash) {
  if (storedHash.isEmpty) return false;
  if (storedHash.startsWith('sha256\$')) {
    final parts = storedHash.split('\$');
    if (parts.length != 4) return false;
    final rounds = int.tryParse(parts[1]) ?? 1024;
    final salt = parts[2];
    final expected = parts[3];
    final actual = computeSaltedDigest(password, salt, rounds: rounds);
    if (actual.length != expected.length) return false;
    var diff = 0;
    for (var i = 0; i < actual.length; i++) {
      diff |= actual.codeUnitAt(i) ^ expected.codeUnitAt(i);
    }
    return diff == 0;
  }
  return password == storedHash;
}
