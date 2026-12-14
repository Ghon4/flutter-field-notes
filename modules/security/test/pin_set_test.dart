import 'package:flutter_test/flutter_test.dart';
import 'package:security/pin.dart';
import 'package:security/pin_set.dart';

void main() {
  // Two pins of the right shape: 64 hex characters each.
  final current = 'a3' * 32;
  final backup = 'b4' * 32;

  test('a pin written with colons and capitals is the same pin', () {
    final written = current.toUpperCase().replaceAllMapped(
      RegExp('..'),
      (match) => '${match[0]}:',
    );

    expect(Pin(written), Pin(current));
    expect(Pin(written).hex, current);
  });

  test('a pin that is not a SHA-256 digest is refused', () {
    expect(() => Pin('a3f1c1b7'), throwsArgumentError);
    expect(() => Pin('not a pin at all'), throwsArgumentError);
  });

  test('the current pin is a current match', () {
    final pins = PinSet.fromHex(current: current, backup: backup);

    expect(pins.checkPin(Pin(current)), PinVerdict.current);
  });

  test('the backup pin is accepted and says a rotation is due', () {
    final pins = PinSet.fromHex(current: current, backup: backup);

    expect(pins.checkPin(Pin(backup)), PinVerdict.backup);
    expect(pins.survivesRotation, isTrue);
  });

  test('a set with one pin does not survive a rotation', () {
    final pins = PinSet.fromHex(current: current);

    expect(pins.survivesRotation, isFalse);
    expect(pins.checkPin(Pin(backup)), PinVerdict.mismatch);
  });

  test('anything else is a mismatch', () {
    final pins = PinSet.fromHex(current: current, backup: backup);
    final stranger = Pin('c' * 64);

    expect(pins.checkPin(stranger), PinVerdict.mismatch);
  });
}
