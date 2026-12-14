import 'token.dart';

/// What a request came back as. Status only, because that is all this module
/// reasons about.
class ApiResponse {
  const ApiResponse(this.status, this.body);

  final int status;
  final String body;

  bool get isUnauthorized => status == 401;
}

/// The network, behind an interface, so the tests can be a server that expires
/// tokens on purpose.
abstract class Api {
  /// Sends [path] with [accessToken]. Answers 401 when the token is no good.
  Future<ApiResponse> send(String path, String accessToken);

  /// Exchanges [refreshToken] for a new pair, or null when the server refuses.
  /// A refused refresh is the end of the session, not something to retry.
  Future<TokenPair?> refresh(String refreshToken);
}

/// A server that expires access tokens on a schedule, rotates refresh tokens on
/// every use, and can be told to refuse a refresh.
class FakeApi implements Api {
  FakeApi({
    this.refuseRefresh = false,
    this.alwaysExpire = false,
    this.validAccess = 'access-1',
    this.validRefresh = 'refresh-1',
  });

  /// The refresh endpoint answers null, the way it does when the session is
  /// revoked or the refresh token has been reused.
  bool refuseRefresh;

  /// Every access token is expired, so even a fresh one gets a 401. This is the
  /// "refresh worked and the retry still failed" case.
  bool alwaysExpire;

  /// The access token the server will accept.
  String validAccess;

  /// The refresh token the server will exchange. It rotates on every use.
  String validRefresh;

  int refreshCalls = 0;

  /// Every access token a request carried, in order.
  final List<String> accessTokensSeen = <String>[];

  /// Every refresh token the refresh endpoint was given, in order.
  final List<String> refreshTokensSeen = <String>[];

  @override
  Future<ApiResponse> send(String path, String accessToken) async {
    accessTokensSeen.add(accessToken);
    if (alwaysExpire || accessToken != validAccess) {
      return const ApiResponse(401, 'expired');
    }
    return ApiResponse(200, 'ok:$path');
  }

  @override
  Future<TokenPair?> refresh(String refreshToken) async {
    refreshCalls++;
    refreshTokensSeen.add(refreshToken);
    if (refuseRefresh || refreshToken != validRefresh) {
      return null;
    }
    validAccess = 'access-${refreshCalls + 1}';
    validRefresh = 'refresh-${refreshCalls + 1}';
    return TokenPair(
      access: validAccess,
      refresh: validRefresh,
      expiresAt: DateTime.now().add(const Duration(minutes: 15)),
    );
  }
}
