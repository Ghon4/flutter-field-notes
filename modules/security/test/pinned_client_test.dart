import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:security/pin_failure.dart';
import 'package:security/pin_set.dart';
import 'package:security/pinned_client.dart';

import 'support/pinned_server.dart';

void main() {
  final serverPin = pinOfFixture('server.pem');
  final otherPin = pinOfFixture('other.pem');

  late PinnedServer server;

  setUp(() async {
    server = await PinnedServer.start();
  });

  tearDown(() async {
    await server.stop();
  });

  test('a certificate whose pin is in the set is accepted', () async {
    final client = PinnedHttpClient(
      host: 'localhost',
      pins: PinSet(current: serverPin, backup: otherPin),
      client: HttpClient(context: contextTrustingTestCa()),
    );

    final response = await client.get(server.uri);

    expect(response.statusCode, 200);
    expect(response.body, 'pinned body');
    expect(response.verdict, PinVerdict.current);
    expect(response.rotationDue, isFalse);
  });

  test('a certificate the device already trusts is still refused when its pin is unknown', () async {
    // The CA signs this server's certificate and the client trusts that CA,
    // so platform validation passes and badCertificateCallback never runs. If
    // the pin were checked only there, this request would succeed against a
    // proxy holding a trusted certificate.
    final client = PinnedHttpClient(
      host: 'localhost',
      pins: PinSet(current: otherPin),
      client: HttpClient(context: contextTrustingTestCa()),
    );

    await expectLater(
      client.get(server.uri),
      throwsA(
        isA<PinException>().having(
          (error) => error.failure,
          'failure',
          PinFailure.mismatch,
        ),
      ),
    );
  });

  test('a self-signed certificate the platform rejects gets through only because the pin matches', () async {
    // No trusted CA here, so the platform rejects the certificate and the
    // callback decides. Same pin, so the request is allowed.
    final client = PinnedHttpClient(
      host: 'localhost',
      pins: PinSet(current: serverPin, backup: otherPin),
    );

    final response = await client.get(server.uri);

    expect(response.statusCode, 200);
    expect(response.verdict, PinVerdict.current);
  });

  test('a self-signed certificate with an unknown pin is refused', () async {
    final client = PinnedHttpClient(
      host: 'localhost',
      pins: PinSet(current: otherPin),
    );

    await expectLater(
      client.get(server.uri),
      throwsA(
        isA<PinException>().having(
          (error) => error.failure,
          'failure',
          PinFailure.mismatch,
        ),
      ),
    );
  });

  test(
    'the backup pin lets a rotated certificate through and says so',
    () async {
      final client = PinnedHttpClient(
        host: 'localhost',
        pins: PinSet(current: otherPin, backup: serverPin),
        client: HttpClient(context: contextTrustingTestCa()),
      );

      final response = await client.get(server.uri);

      expect(response.verdict, PinVerdict.backup);
      expect(response.rotationDue, isTrue);
    },
  );

  test('a plain HTTP URL is refused before a socket opens', () async {
    final client = PinnedHttpClient(
      host: 'localhost',
      pins: PinSet(current: serverPin),
    );

    await expectLater(
      client.get(Uri.parse('http://localhost:1/rates')),
      throwsA(
        isA<PinException>().having(
          (error) => error.failure,
          'failure',
          PinFailure.notTls,
        ),
      ),
    );
  });

  test('a host the client is not pinned to is refused', () async {
    final client = PinnedHttpClient(
      host: 'localhost',
      pins: PinSet(current: serverPin),
    );

    await expectLater(
      client.get(Uri.parse('https://example.com/rates')),
      throwsA(
        isA<PinException>().having(
          (error) => error.failure,
          'failure',
          PinFailure.wrongHost,
        ),
      ),
    );
  });

  test('the refusal names the host and carries no pin', () async {
    final client = PinnedHttpClient(
      host: 'localhost',
      pins: PinSet(current: otherPin),
      client: HttpClient(context: contextTrustingTestCa()),
    );

    try {
      await client.get(server.uri);
      fail('the request should not have produced a response');
    } on PinException catch (error) {
      expect(error.sentence, contains('localhost'));
      expect(error.sentence, isNot(contains(otherPin.hex)));
      expect(error.sentence, isNot(contains(serverPin.hex)));
    }
  });
}
