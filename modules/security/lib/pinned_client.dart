import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'pin_failure.dart';
import 'pin_set.dart';

/// What a pinned request returned, and which pin let it through.
class PinnedResponse {
  PinnedResponse({
    required this.statusCode,
    required this.body,
    required this.verdict,
  });

  final int statusCode;
  final String body;
  final PinVerdict verdict;

  /// The request was let through on the backup pin, so this build should ship
  /// a new pin set before the next rotation.
  bool get rotationDue => verdict == PinVerdict.backup;
}

/// An HTTP client that only talks to one host, over TLS, with a certificate
/// whose SHA-256 is one of two known pins.
///
/// The important part is that the pin is checked twice, in two different
/// places, because checking it in only one of them pins nothing:
///
/// * [HttpClient.badCertificateCallback] runs only when the certificate fails
///   the platform's own validation. A proxy holding a CA the device already
///   trusts fails nothing, so the callback never runs.
/// * The certificate on the response is checked on every connection, whatever
///   the platform thought of it. That is the check that actually pins.
class PinnedHttpClient {
  PinnedHttpClient({required this.host, required this.pins, HttpClient? client})
    : _client = client ?? HttpClient();

  /// The only host this client will call.
  final String host;

  /// The pins it accepts.
  final PinSet pins;

  final HttpClient _client;

  Future<PinnedResponse> get(Uri uri) async {
    if (uri.scheme != 'https') {
      throw PinException(PinFailure.notTls, host: host);
    }
    if (uri.host != host) {
      throw PinException(PinFailure.wrongHost, host: uri.host);
    }

    var callbackVerdict = PinVerdict.mismatch;
    _client.badCertificateCallback = (certificate, _, _) {
      callbackVerdict = pins.check(certificate);
      return callbackVerdict != PinVerdict.mismatch;
    };

    final HttpClientResponse response;
    try {
      final request = await _client.getUrl(uri);
      response = await request.close();
    } on HandshakeException catch (error) {
      throw PinException(
        callbackVerdict == PinVerdict.mismatch
            ? PinFailure.mismatch
            : PinFailure.handshake,
        host: host,
        detail: error.message,
      );
    } on SocketException catch (error) {
      throw PinException(
        PinFailure.handshake,
        host: host,
        detail: error.message,
      );
    }

    final certificate = response.certificate;
    if (certificate == null) {
      _client.close(force: true);
      throw PinException(PinFailure.noCertificate, host: host);
    }

    final verdict = pins.check(certificate);
    if (verdict == PinVerdict.mismatch) {
      // Nothing from this response is read. The connection is dropped with the
      // headers still unread, so a proxy cannot answer the request either.
      _client.close(force: true);
      throw PinException(PinFailure.mismatch, host: host);
    }

    final body = await response.transform(utf8.decoder).join();
    return PinnedResponse(
      statusCode: response.statusCode,
      body: body,
      verdict: verdict,
    );
  }

  void close() => _client.close(force: true);
}
