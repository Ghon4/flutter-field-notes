/// Why a pinned request did not produce a body.
enum PinFailure {
  /// The URL was not HTTPS. Pinning a plain connection means nothing, so this
  /// is refused before a socket opens.
  notTls,

  /// The URL went to a host this client was not pinned to.
  wrongHost,

  /// The certificate was not one of the pins. This is the case the module
  /// exists for: the connection is good by every other measure and still wrong.
  mismatch,

  /// The handshake failed for a reason other than the pin.
  handshake,

  /// The socket connected but presented no certificate to check.
  noCertificate,
}

/// The typed failure a pinned request throws, with a sentence a screen can show.
///
/// It carries the host and the reason, and nothing else: no pin, no
/// certificate, no URL with a token in it.
class PinException implements Exception {
  PinException(this.failure, {required this.host, this.detail});

  final PinFailure failure;
  final String host;

  /// For a log line, never for a screen.
  final String? detail;

  /// What the user is told. A pin mismatch is not "check your connection":
  /// the network answered, and the answer was not the server this build
  /// trusts.
  String get sentence => switch (failure) {
    PinFailure.notTls => 'This build only talks to $host over HTTPS.',
    PinFailure.wrongHost =>
      'This build is pinned to another server, so it will not call $host.',
    PinFailure.mismatch =>
      'The certificate from $host is not the one this build expects.',
    PinFailure.handshake =>
      'The secure connection to $host could not be opened.',
    PinFailure.noCertificate =>
      '$host did not present a certificate this build could check.',
  };

  @override
  String toString() => 'PinException(${failure.name}, host: $host)';
}
