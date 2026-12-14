import 'token.dart';

/// Where the pair lives between launches. The outbox module has the same shape
/// for the same reason: one small interface, and the implementation is somebody
/// else's decision.
abstract class TokenStore {
  Future<TokenPair?> read();

  Future<void> write(TokenPair? pair);
}

class MemoryTokenStore implements TokenStore {
  MemoryTokenStore([this._pair]);

  TokenPair? _pair;

  /// Every write, so a test can prove the rotated pair was persisted and the
  /// old one was not left behind.
  final List<TokenPair?> writes = <TokenPair?>[];

  @override
  Future<TokenPair?> read() async => _pair;

  @override
  Future<void> write(TokenPair? pair) async {
    _pair = pair;
    writes.add(pair);
  }
}
