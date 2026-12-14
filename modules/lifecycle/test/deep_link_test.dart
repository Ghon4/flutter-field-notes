import 'package:flutter_test/flutter_test.dart';
import 'package:lifecycle/deep_link.dart';

void main() {
  test('an order link on the app scheme parses to its id', () {
    final link = DeepLink.parse('fieldnotes://orders/A-4471');

    expect(link, isA<OrderLink>());
    expect((link as OrderLink).orderId, 'A-4471');
  });

  test(
    'the same route over https parses too, because links arrive by message',
    () {
      final link = DeepLink.parse(
        'https://flutter-field-notes.example/orders/A-4471',
      );

      expect(link, isA<OrderLink>());
    },
  );

  test('settings parses', () {
    expect(DeepLink.parse('fieldnotes://settings'), isA<SettingsLink>());
  });

  test('a link to another host is unknown, not an order', () {
    final link = DeepLink.parse('https://evil.example/orders/A-4471');

    expect(link, isA<UnknownLink>());
  });

  test('an id with characters the app cannot use is refused', () {
    expect(
      DeepLink.parse('fieldnotes://orders/..%2F..%2Fetc'),
      isA<UnknownLink>(),
    );
  });

  test('nonsense is unknown rather than a crash', () {
    expect(DeepLink.parse(''), isA<UnknownLink>());
    expect(DeepLink.parse('::::'), isA<UnknownLink>());
    expect(DeepLink.parse('fieldnotes://nope/nope'), isA<UnknownLink>());
  });
}
