import 'dart:math';

/// One change the app owes the server, and the key that makes sending it twice
/// safe.
///
/// The key is minted once, when the user acts, and never changes across
/// retries or restarts. That is the whole trick: a server that has seen the key
/// can drop the duplicate instead of applying the change twice, and the client
/// can retry without knowing whether the last attempt landed.
class Mutation {
  Mutation({
    required this.id,
    required this.endpoint,
    required this.body,
    required this.idempotencyKey,
    required this.createdAt,
    this.attempts = 0,
  });

  /// Minted on the device. Two devices must not produce the same one, which is
  /// why it carries the time as well as the random part.
  factory Mutation.create({
    required String endpoint,
    required String body,
    DateTime? now,
  }) {
    final at = now ?? DateTime.now().toUtc();
    final key =
        '${at.microsecondsSinceEpoch.toRadixString(16)}-'
        '${_random.nextInt(1 << 32).toRadixString(16)}';
    return Mutation(
      id: key,
      endpoint: endpoint,
      body: body,
      idempotencyKey: key,
      createdAt: at,
    );
  }

  final String id;
  final String endpoint;
  final String body;

  /// Sent as `Idempotency-Key`. It is the mutation's identity, not a per-attempt
  /// value: a new key on every retry is the same as having no key at all.
  final String idempotencyKey;

  final DateTime createdAt;

  /// How many times this mutation has been handed to the network.
  final int attempts;

  Mutation attempted() => Mutation(
    id: id,
    endpoint: endpoint,
    body: body,
    idempotencyKey: idempotencyKey,
    createdAt: createdAt,
    attempts: attempts + 1,
  );

  Map<String, Object?> toJson() => <String, Object?>{
    'id': id,
    'endpoint': endpoint,
    'body': body,
    'idempotency_key': idempotencyKey,
    'created_at': createdAt.toIso8601String(),
    'attempts': attempts,
  };

  factory Mutation.fromJson(Map<String, Object?> json) => Mutation(
    id: json['id']! as String,
    endpoint: json['endpoint']! as String,
    body: json['body']! as String,
    idempotencyKey: json['idempotency_key']! as String,
    createdAt: DateTime.parse(json['created_at']! as String),
    attempts: (json['attempts'] as int?) ?? 0,
  );

  @override
  String toString() => 'Mutation($idempotencyKey, attempts: $attempts)';
}

final _random = Random();
