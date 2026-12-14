import 'dart:io';

import 'package:security/pin.dart';

/// A TLS server on loopback with a certificate from test/fixtures, so a test
/// can prove what the client does with a real handshake instead of a mock.
class PinnedServer {
  PinnedServer._(this._server);

  final HttpServer _server;

  static Future<PinnedServer> start({
    String certificate = 'server.pem',
    String key = 'server_key.pem',
  }) async {
    final context = SecurityContext()
      ..useCertificateChain('test/fixtures/$certificate')
      ..usePrivateKey('test/fixtures/$key');
    final server = await HttpServer.bindSecure(
      InternetAddress.loopbackIPv4,
      0,
      context,
    );
    server.listen((request) async {
      request.response
        ..statusCode = 200
        ..write('pinned body');
      await request.response.close();
    });
    return PinnedServer._(server);
  }

  /// The address a client reaches this server on. The certificate in the
  /// fixtures is issued for localhost, which is what the hostname check needs.
  Uri get uri => Uri.parse('https://localhost:${_server.port}/rates');

  Future<void> stop() => _server.close(force: true);
}

/// The pin of a certificate in test/fixtures, read the way a build script would
/// read it.
Pin pinOfFixture(String name) =>
    Pin.ofPem(File('test/fixtures/$name').readAsStringSync());

/// A client context that trusts the test CA, which is how a proxy with a CA the
/// device already trusts gets past normal validation.
SecurityContext contextTrustingTestCa() =>
    SecurityContext()..setTrustedCertificates('test/fixtures/ca.pem');
