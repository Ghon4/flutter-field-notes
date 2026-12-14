import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

/// A SHA-256 fingerprint of a certificate, written the way pinning tools write
/// it: lowercase hex, no colons.
///
/// This is the pin. It is not a secret, and it is not a certificate: it is the
/// one value the app will accept from the network.
class Pin {
  /// Takes hex from anywhere a human or a build script wrote it, with colons,
  /// spaces or capital letters, and keeps only the digest.
  Pin(String raw)
    : hex = raw.toLowerCase().replaceAll(RegExp('[^0-9a-f]'), '') {
    if (hex.length != 64) {
      throw ArgumentError.value(
        raw,
        'pin',
        'a pin is 64 hex characters of a SHA-256 digest, and this one is ${hex.length}',
      );
    }
  }

  /// The pin of a certificate the socket presented.
  factory Pin.of(X509Certificate certificate) =>
      Pin(sha256.convert(certificate.der).toString());

  /// The pin of a PEM file, which is how a test or a release script holds one.
  factory Pin.ofPem(String pem) =>
      Pin(sha256.convert(derOfPem(pem)).toString());

  /// The 64 hex characters, lowercase.
  final String hex;

  /// The first twelve characters, for a log or a screen that has to show which
  /// pin is in use without printing the whole value.
  String get short => hex.substring(0, 12);

  /// The bytes a PEM block wraps, which is what gets hashed.
  static List<int> derOfPem(String pem) {
    final body = pem
        .split('\n')
        .where((line) => !line.contains('-----'))
        .join()
        .trim();
    if (body.isEmpty) {
      throw ArgumentError('this is not a PEM block: it has no body');
    }
    return base64.decode(body);
  }

  @override
  bool operator ==(Object other) => other is Pin && other.hex == hex;

  @override
  int get hashCode => hex.hashCode;

  @override
  String toString() => short;
}
