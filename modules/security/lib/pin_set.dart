import 'dart:io';

import 'pin.dart';

/// What a certificate turned out to be.
enum PinVerdict {
  /// The pin the app was built for.
  current,

  /// The pin it will be built for next. Letting this through is what makes a
  /// rotation possible without shipping a broken app first.
  backup,

  /// Neither pin. The connection is not used.
  mismatch,
}

/// The pins a build accepts, and the order it accepts them in.
///
/// Two pins, never one. With a single pin, the day the certificate rotates the
/// app stops talking to its own server for every user who has not updated,
/// which is the failure this module is about.
class PinSet {
  PinSet({required this.current, this.backup});

  /// Both pins from hex, for a build script or a test.
  PinSet.fromHex({required String current, String? backup})
    : this(current: Pin(current), backup: backup == null ? null : Pin(backup));

  final Pin current;
  final Pin? backup;

  /// The verdict for a certificate the socket presented.
  PinVerdict check(X509Certificate certificate) =>
      checkPin(Pin.of(certificate));

  /// The verdict for a pin that was already computed.
  PinVerdict checkPin(Pin seen) {
    if (seen == current) {
      return PinVerdict.current;
    }
    if (backup != null && seen == backup) {
      return PinVerdict.backup;
    }
    return PinVerdict.mismatch;
  }

  /// True when the set is complete enough to survive a rotation.
  bool get survivesRotation => backup != null;

  @override
  String toString() =>
      'PinSet(current: ${current.short}, backup: ${backup?.short ?? 'none'})';
}
