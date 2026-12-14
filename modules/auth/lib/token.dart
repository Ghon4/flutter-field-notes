/// What the server handed back at sign-in, and what it hands back on every
/// refresh after that.
///
/// The refresh token is the dangerous half: it is the one that can be exchanged
/// for a new access token, so it is rotated on every use and the previous one
/// stops working. That is what makes a stolen refresh token worth less than it
/// used to be.
class TokenPair {
  const TokenPair({
    required this.access,
    required this.refresh,
    required this.expiresAt,
  });

  final String access;
  final String refresh;
  final DateTime expiresAt;

  /// True when the access token is already past its expiry, which is a reason
  /// to refresh before spending a request on a 401.
  bool isExpiredAt(DateTime now) => !now.isBefore(expiresAt);

  Map<String, Object?> toJson() => <String, Object?>{
    'access': access,
    'refresh': refresh,
    'expires_at': expiresAt.toIso8601String(),
  };

  factory TokenPair.fromJson(Map<String, Object?> json) => TokenPair(
    access: json['access']! as String,
    refresh: json['refresh']! as String,
    expiresAt: DateTime.parse(json['expires_at']! as String),
  );

  @override
  String toString() => 'TokenPair(access: $access)';
}
