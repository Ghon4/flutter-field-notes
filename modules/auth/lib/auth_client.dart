import 'api.dart';
import 'token.dart';
import 'token_store.dart';

/// Why the session ended.
enum AuthFailure {
  /// There was no session to begin with.
  noSession,

  /// The server refused the refresh token: revoked, expired or reused.
  refreshRefused,

  /// The refresh worked and the retry was still refused, which means the
  /// problem is not the token. Retrying again would be a loop.
  retryRefused,
}

class AuthException implements Exception {
  AuthException(this.failure, {required this.path});

  final AuthFailure failure;
  final String path;

  String get sentence => switch (failure) {
    AuthFailure.noSession => 'Sign in to continue.',
    AuthFailure.refreshRefused => 'Your session has ended. Sign in again.',
    AuthFailure.retryRefused => 'The server would not accept this session.',
  };

  @override
  String toString() => 'AuthException(${failure.name}, path: $path)';
}

/// A client that keeps a session alive across an expired access token without
/// turning a screen into a storm of refreshes.
///
/// The three rules:
///
/// 1. A 401 buys exactly one refresh and exactly one retry. A second 401 ends
///    the session, because the token was not the problem.
/// 2. Concurrent 401s share one refresh. Ten requests that fail together must
///    not rotate the refresh token ten times: the server rotates on every use,
///    so nine of those would invalidate each other and log the user out.
/// 3. A refused refresh clears the session and says so. Holding a dead refresh
///    token and retrying it is how an app gets stuck on a blank screen.
class AuthClient {
  AuthClient({required this.api, required this.store, this.onLoggedOut});

  final Api api;
  final TokenStore store;

  /// Called once when the session ends, so the app can send the user to sign-in
  /// instead of leaving them on a screen that will never load.
  final void Function(AuthFailure failure)? onLoggedOut;

  Future<TokenPair?>? _refreshing;

  Future<ApiResponse> get(String path) async {
    final tokens = await store.read();
    if (tokens == null) {
      await _logOut(AuthFailure.noSession);
      throw AuthException(AuthFailure.noSession, path: path);
    }

    var response = await api.send(path, tokens.access);
    if (!response.isUnauthorized) {
      return response;
    }

    final refreshed = await _refreshOnce();
    if (refreshed == null) {
      await _logOut(AuthFailure.refreshRefused);
      throw AuthException(AuthFailure.refreshRefused, path: path);
    }

    response = await api.send(path, refreshed.access);
    if (response.isUnauthorized) {
      await _logOut(AuthFailure.retryRefused);
      throw AuthException(AuthFailure.retryRefused, path: path);
    }
    return response;
  }

  /// One refresh at a time. Everyone who needs it while it is in flight gets the
  /// same future, and therefore the same rotated pair.
  Future<TokenPair?> _refreshOnce() {
    final existing = _refreshing;
    if (existing != null) {
      return existing;
    }
    final run = _refresh();
    _refreshing = run;
    return run.whenComplete(() => _refreshing = null);
  }

  Future<TokenPair?> _refresh() async {
    final tokens = await store.read();
    if (tokens == null) {
      return null;
    }
    final next = await api.refresh(tokens.refresh);
    if (next == null) {
      return null;
    }
    // The rotated pair replaces the old one before anything else uses it: the
    // refresh token that was just spent is already dead on the server.
    await store.write(next);
    return next;
  }

  Future<void> _logOut(AuthFailure failure) async {
    await store.write(null);
    onLoggedOut?.call(failure);
  }
}
