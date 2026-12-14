/// One cached value and the moment it stops being fresh.
///
/// The expiry is stored with the value, not computed from a TTL at read time,
/// because a stored TTL and a stored value drift apart the first time the app
/// is closed: "five minutes from when it was written" has to be a date.
class CacheEntry {
  const CacheEntry({
    required this.value,
    required this.writtenAt,
    required this.expiresAt,
  });

  factory CacheEntry.write(
    String value, {
    required Duration ttl,
    required DateTime now,
  }) => CacheEntry(value: value, writtenAt: now, expiresAt: now.add(ttl));

  final String value;
  final DateTime writtenAt;
  final DateTime expiresAt;

  bool isFreshAt(DateTime now) => now.isBefore(expiresAt);

  Duration ageAt(DateTime now) => now.difference(writtenAt);

  Map<String, Object?> toJson() => <String, Object?>{
    'value': value,
    'written_at': writtenAt.toIso8601String(),
    'expires_at': expiresAt.toIso8601String(),
  };

  factory CacheEntry.fromJson(Map<String, Object?> json) => CacheEntry(
    value: json['value']! as String,
    writtenAt: DateTime.parse(json['written_at']! as String),
    expiresAt: DateTime.parse(json['expires_at']! as String),
  );
}
