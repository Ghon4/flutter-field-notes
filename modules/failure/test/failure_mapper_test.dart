import 'package:failure/app_failure.dart';
import 'package:failure/failure_mapper.dart';
import 'package:flutter_test/flutter_test.dart';

const mapper = FailureMapper();

void main() {
  test('a 503 is a server failure that is worth retrying', () {
    final failure = mapper.fromHttp(503);

    expect(failure, isA<ServerFailure>());
    expect(failure.retryable, isTrue);
    expect(failure.sentence, contains('Try again'));
  });

  test('a 401 is an auth failure that is not worth retrying', () {
    final failure = mapper.fromHttp(401);

    expect(failure, isA<AuthFailure>());
    expect(failure.retryable, isFalse);
  });

  test('a 422 names the field the server complained about', () {
    final failure = mapper.fromHttp(
      422,
      body: '{"error":{"field":"email","message":"is not an email"}}',
    );

    expect(failure, isA<ValidationFailure>());
    expect((failure as ValidationFailure).field, 'email');
    expect(failure.sentence, contains('email'));
  });

  test('a 404 is gone, and retrying will not bring it back', () {
    final failure = mapper.fromHttp(404);

    expect(failure, isA<NotFoundFailure>());
    expect(failure.retryable, isFalse);
  });

  test('a 409 is a conflict the user can resolve by reloading', () {
    final failure = mapper.fromHttp(409);

    expect(failure, isA<ConflictFailure>());
    expect(failure.retryable, isTrue);
  });

  test('the provider message is kept in the hint and never in the sentence', () {
    final failure = mapper.fromHttp(
      500,
      body:
          '{"error":{"message":"NullPointerException at OrderService.kt:88"}}',
    );

    expect(failure.hint, contains('NullPointerException'));
    expect(failure.sentence, isNot(contains('NullPointerException')));
    expect(failure.sentence, isNot(contains('500')));
  });

  test('a unique constraint is a conflict, not a crash', () {
    final failure = mapper.fromDatabase(
      Exception('SqliteException(2067): UNIQUE constraint failed: orders.id'),
    );

    expect(failure, isA<ConflictFailure>());
    expect(failure.hint, contains('unique'));
  });

  test('a full disk is storage, and retrying will not make space', () {
    final failure = mapper.fromDatabase(
      Exception('SqliteException: database or disk is full'),
    );

    expect(failure, isA<StorageFailure>());
    expect((failure as StorageFailure).full, isTrue);
    expect(failure.retryable, isFalse);
    expect(failure.sentence, contains('no space'));
  });

  test('a locked database is worth another attempt', () {
    final failure = mapper.fromDatabase(Exception('database is locked'));

    expect(failure, isA<ServerFailure>());
    expect(failure.retryable, isTrue);
  });

  test('a platform error keeps its code for the log', () {
    final failure = mapper.fromPlatform(
      'PERMISSION_DENIED',
      message: 'no access',
    );

    expect(failure, isA<PlatformFailure>());
    expect((failure as PlatformFailure).code, 'PERMISSION_DENIED');
    expect(failure.hint, contains('PERMISSION_DENIED'));
    expect(failure.sentence, isNot(contains('PERMISSION_DENIED')));
  });

  test('something nobody mapped is still a failure with a sentence', () {
    final failure = mapper.fromUnknown(StateError('bad state'));

    expect(failure, isA<UnknownFailure>());
    expect(failure.sentence, isNotEmpty);
    expect(failure.hint, contains('StateError'));
  });

  test('every failure has a sentence a person can read, and none of them leak '
      'detail', () {
    final failures = <AppFailure>[
      mapper.fromHttp(500, body: '{"error":{"message":"stack trace here"}}'),
      mapper.fromHttp(401),
      mapper.fromHttp(404),
      mapper.fromHttp(409),
      mapper.fromHttp(422),
      mapper.fromDatabase(Exception('SqliteException: disk full')),
      mapper.fromPlatform('CHANNEL_ERROR'),
      mapper.fromUnknown(Object()),
    ];

    for (final failure in failures) {
      expect(failure.sentence, isNotEmpty);
      expect(failure.sentence.length, lessThan(120));
      expect(failure.sentence, isNot(contains('Exception')));
      expect(failure.sentence, isNot(contains('status')));
      expect(failure.sentence, isNot(contains('stack')));
      // A sentence ends like a sentence.
      expect(failure.sentence.endsWith('.'), isTrue);
    }
  });

  test('an empty or unreadable body does not change the mapping', () {
    expect(mapper.fromHttp(500, body: ''), isA<ServerFailure>());
    expect(mapper.fromHttp(500, body: '<html>'), isA<ServerFailure>());
    expect(mapper.fromHttp(422, body: 'not json'), isA<ValidationFailure>());
  });
}
