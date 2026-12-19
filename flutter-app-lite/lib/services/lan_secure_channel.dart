import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';

class LanSecureChannel {
  static final _hkdf = Hkdf(
    hmac: Hmac.sha256(),
    outputLength: 32,
  );
  static final _hmac = Hmac.sha256();
  static final _cipher = AesGcm.with256bits();

  final SecretKey _key;
  final bool _isHost;
  Future<void> _sendQueue = Future<void>.value();
  int _nextSendSequence = 0;
  int _nextReceiveSequence = 0;

  LanSecureChannel._(this._key, this._isHost);

  static List<int> randomBytes(int length) {
    final random = Random.secure();
    return List<int>.generate(length, (_) => random.nextInt(256));
  }

  static String encodeBytes(List<int> bytes) => base64Url.encode(bytes);

  static List<int> decodeBytes(String value) => base64Url.decode(value);

  static Future<LanSecureChannel> derive({
    required String code,
    required List<int> hostNonce,
    required List<int> clientNonce,
    required bool isHost,
  }) async {
    if (hostNonce.length != 32 || clientNonce.length != 32) {
      throw const FormatException('Invalid LAN handshake nonce.');
    }
    final salt = [...hostNonce, ...clientNonce];
    final key = await _hkdf.deriveKey(
      secretKey: SecretKey(utf8.encode(code)),
      nonce: salt,
      info: utf8.encode('LOKAL LAN channel v2'),
    );
    return LanSecureChannel._(key, isHost);
  }

  Future<String> createProof(String role) async {
    final message = utf8.encode('LOKAL LAN v2 $role');
    final mac = await _hmac.calculateMac(message, secretKey: _key);
    return encodeBytes(mac.bytes);
  }

  Future<bool> verifyProof(String role, String proof) async {
    try {
      final expected = await createProof(role);
      return _constantTimeEquals(
        decodeBytes(expected),
        decodeBytes(proof),
      );
    } on FormatException {
      return false;
    }
  }

  Future<Map<String, dynamic>> seal(Map<String, dynamic> message) {
    final completer = Completer<Map<String, dynamic>>();
    _sendQueue = _sendQueue.then((_) async {
      try {
        final sequence = _nextSendSequence++;
        final nonce = randomBytes(12);
        final direction = _isHost ? 'host' : 'client';
        final box = await _cipher.encrypt(
          utf8.encode(jsonEncode(message)),
          secretKey: _key,
          nonce: nonce,
          aad: utf8.encode('$direction:$sequence'),
        );
        completer.complete({
          'type': 'secure',
          'sequence': sequence,
          'nonce': encodeBytes(box.nonce),
          'ciphertext': encodeBytes(box.cipherText),
          'mac': encodeBytes(box.mac.bytes),
        });
      } catch (error, stackTrace) {
        completer.completeError(error, stackTrace);
      }
    });
    return completer.future;
  }

  Future<Map<String, dynamic>?> open(Map<String, dynamic> envelope) async {
    final sequence = (envelope['sequence'] as num?)?.toInt();
    if (envelope['type'] != 'secure' || sequence != _nextReceiveSequence) {
      return null;
    }
    try {
      final nonce = decodeBytes(envelope['nonce']?.toString() ?? '');
      final ciphertext = decodeBytes(envelope['ciphertext']?.toString() ?? '');
      final mac = decodeBytes(envelope['mac']?.toString() ?? '');
      if (nonce.length != 12 || mac.length != 16) return null;
      final direction = _isHost ? 'client' : 'host';
      final cleartext = await _cipher.decrypt(
        SecretBox(ciphertext, nonce: nonce, mac: Mac(mac)),
        secretKey: _key,
        aad: utf8.encode('$direction:$sequence'),
      );
      final decoded = jsonDecode(utf8.decode(cleartext));
      if (decoded is! Map) return null;
      _nextReceiveSequence++;
      return decoded.cast<String, dynamic>();
    } on FormatException {
      return null;
    } on SecretBoxAuthenticationError {
      return null;
    }
  }

  static bool _constantTimeEquals(List<int> left, List<int> right) {
    if (left.length != right.length) return false;
    var difference = 0;
    for (var index = 0; index < left.length; index++) {
      difference |= left[index] ^ right[index];
    }
    return difference == 0;
  }
}
