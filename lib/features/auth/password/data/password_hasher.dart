import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

/// Secure password hashing contract.
///
/// TODO(security-password): Prefer Firebase Auth password linking + Cloud
/// Functions for production secret handling. Client-side hashing is prepared
/// for architecture only and must not be wired into login until reviewed.
abstract class PasswordHasher {
  /// Returns a storage string that includes algorithm, iterations, salt, hash.
  String hashPassword(String plainPassword);

  /// Constant-time verification against a previously produced hash string.
  bool verifyPassword({
    required String plainPassword,
    required String storedHash,
  });
}

/// PBKDF2-HMAC-SHA256 password hasher.
///
/// Stored format:
/// `pbkdf2-sha256$<iterations>$<saltB64>$<hashB64>`
class Pbkdf2PasswordHasher implements PasswordHasher {
  Pbkdf2PasswordHasher({
    this.iterations = 120000,
    this.saltLengthBytes = 16,
    this.derivedKeyLengthBytes = 32,
    Random? random,
  }) : _random = random ?? Random.secure();

  final int iterations;
  final int saltLengthBytes;
  final int derivedKeyLengthBytes;
  final Random _random;

  static const _prefix = 'pbkdf2-sha256';

  @override
  String hashPassword(String plainPassword) {
    final salt = _randomBytes(saltLengthBytes);
    final derived = _pbkdf2(
      password: utf8.encode(plainPassword),
      salt: salt,
      iterations: iterations,
      keyLength: derivedKeyLengthBytes,
    );

    return '$_prefix\$$iterations\$${base64Encode(salt)}\$${base64Encode(derived)}';
  }

  @override
  bool verifyPassword({
    required String plainPassword,
    required String storedHash,
  }) {
    final parts = storedHash.split('\$');
    if (parts.length != 4 || parts[0] != _prefix) {
      return false;
    }

    final parsedIterations = int.tryParse(parts[1]);
    if (parsedIterations == null || parsedIterations <= 0) {
      return false;
    }

    late final Uint8List salt;
    late final Uint8List expected;
    try {
      salt = Uint8List.fromList(base64Decode(parts[2]));
      expected = Uint8List.fromList(base64Decode(parts[3]));
    } on FormatException {
      return false;
    }

    final actual = _pbkdf2(
      password: utf8.encode(plainPassword),
      salt: salt,
      iterations: parsedIterations,
      keyLength: expected.length,
    );

    return _constantTimeEquals(actual, expected);
  }

  Uint8List _randomBytes(int length) {
    final bytes = Uint8List(length);
    for (var i = 0; i < length; i++) {
      bytes[i] = _random.nextInt(256);
    }
    return bytes;
  }

  /// PBKDF2 with HMAC-SHA256 (RFC 8018).
  Uint8List _pbkdf2({
    required List<int> password,
    required List<int> salt,
    required int iterations,
    required int keyLength,
  }) {
    final hmac = Hmac(sha256, password);
    final blockSize = sha256.convert([]).bytes.length;
    final blockCount = (keyLength + blockSize - 1) ~/ blockSize;
    final output = BytesBuilder(copy: false);

    for (var blockIndex = 1; blockIndex <= blockCount; blockIndex++) {
      final block = _f(
        hmac: hmac,
        salt: salt,
        iterations: iterations,
        blockIndex: blockIndex,
      );
      output.add(block);
    }

    return Uint8List.fromList(output.takeBytes().sublist(0, keyLength));
  }

  Uint8List _f({
    required Hmac hmac,
    required List<int> salt,
    required int iterations,
    required int blockIndex,
  }) {
    final blockIndexBytes = Uint8List(4)
      ..[0] = (blockIndex >> 24) & 0xff
      ..[1] = (blockIndex >> 16) & 0xff
      ..[2] = (blockIndex >> 8) & 0xff
      ..[3] = blockIndex & 0xff;

    var u = Uint8List.fromList(
      hmac.convert(<int>[...salt, ...blockIndexBytes]).bytes,
    );
    final result = Uint8List.fromList(u);

    for (var i = 1; i < iterations; i++) {
      u = Uint8List.fromList(hmac.convert(u).bytes);
      for (var j = 0; j < result.length; j++) {
        result[j] ^= u[j];
      }
    }

    return result;
  }

  bool _constantTimeEquals(List<int> a, List<int> b) {
    if (a.length != b.length) {
      return false;
    }
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a[i] ^ b[i];
    }
    return diff == 0;
  }
}
