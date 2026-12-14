import 'package:auth/api.dart';
import 'package:auth/auth_client.dart';
import 'package:auth/token.dart';
import 'package:auth/token_store.dart';
import 'package:flutter_test/flutter_test.dart';

TokenPair expiredPair() => TokenPair(
  access: 'stale',
  refresh: 'refresh-1',
  expiresAt: DateTime.now().subtract(const Duration(minutes: 1)),
);

void main() {
  test('a request that is accepted needs no refresh', () async {
    final api = FakeApi();
    final store = MemoryTokenStore(
      TokenPair(
        access: 'access-1',
        refresh: 'refresh-1',
        expiresAt: DateTime.now().add(const Duration(minutes: 15)),
      ),
    );
    final client = AuthClient(api: api, store: store);

    final response = await client.get('/orders');

    expect(response.status, 200);
    expect(api.refreshCalls, 0);
  });

  test('a 401 buys one refresh and one retry, and the retry carries the new '
      'token', () async {
    final api = FakeApi();
    final store = MemoryTokenStore(expiredPair());
    final client = AuthClient(api: api, store: store);

    final response = await client.get('/orders');

    expect(response.status, 200);
    expect(api.refreshCalls, 1);
    expect(api.accessTokensSeen, <String>['stale', 'access-2']);
  });

  test(
    'the rotated refresh token is persisted and the spent one is not reused',
    () async {
      final api = FakeApi();
      final store = MemoryTokenStore(expiredPair());
      final client = AuthClient(api: api, store: store);

      await client.get('/orders');

      final saved = await store.read();
      expect(saved?.refresh, 'refresh-2');
      expect(api.refreshTokensSeen, <String>['refresh-1']);

      // The next call uses the new access token and needs no refresh at all.
      await client.get('/orders');
      expect(api.refreshCalls, 1);
      expect(api.accessTokensSeen.last, 'access-2');
    },
  );

  test('ten requests that fail together share one refresh', () async {
    final api = FakeApi();
    final store = MemoryTokenStore(expiredPair());
    final client = AuthClient(api: api, store: store);

    final responses = await Future.wait(<Future<ApiResponse>>[
      for (var i = 0; i < 10; i++) client.get('/orders'),
    ]);

    expect(responses.every((response) => response.status == 200), isTrue);
    // One refresh, because ten would rotate the token ten times and invalidate
    // nine of them.
    expect(api.refreshCalls, 1);
  });

  test('a refused refresh clears the session and says so once', () async {
    final api = FakeApi(refuseRefresh: true);
    final store = MemoryTokenStore(expiredPair());
    var loggedOut = 0;
    final client = AuthClient(
      api: api,
      store: store,
      onLoggedOut: (_) => loggedOut++,
    );

    await expectLater(
      client.get('/orders'),
      throwsA(
        isA<AuthException>().having(
          (error) => error.failure,
          'failure',
          AuthFailure.refreshRefused,
        ),
      ),
    );
    expect(await store.read(), isNull);
    expect(loggedOut, 1);
    expect(api.refreshCalls, 1);
  });

  test('a refresh that works but still gets a 401 ends the session instead of '
      'looping', () async {
    final api = FakeApi(alwaysExpire: true);
    final store = MemoryTokenStore(expiredPair());
    var loggedOut = 0;
    final client = AuthClient(
      api: api,
      store: store,
      onLoggedOut: (_) => loggedOut++,
    );

    await expectLater(
      client.get('/orders'),
      throwsA(
        isA<AuthException>().having(
          (error) => error.failure,
          'failure',
          AuthFailure.retryRefused,
        ),
      ),
    );
    // One refresh, two sends, and then it stops.
    expect(api.refreshCalls, 1);
    expect(api.accessTokensSeen.length, 2);
    expect(await store.read(), isNull);
    expect(loggedOut, 1);
  });

  test('no session at all is a sign-in, not a refresh', () async {
    final api = FakeApi();
    final store = MemoryTokenStore();
    final client = AuthClient(api: api, store: store);

    await expectLater(
      client.get('/orders'),
      throwsA(
        isA<AuthException>().having(
          (error) => error.failure,
          'failure',
          AuthFailure.noSession,
        ),
      ),
    );
    expect(api.refreshCalls, 0);
    expect(api.accessTokensSeen, isEmpty);
  });

  test('the sentence the user sees does not carry a token', () async {
    final api = FakeApi(refuseRefresh: true);
    final store = MemoryTokenStore(expiredPair());
    final client = AuthClient(api: api, store: store);

    try {
      await client.get('/orders');
      fail('the request should not have succeeded');
    } on AuthException catch (error) {
      expect(error.sentence, contains('session'));
      expect(error.sentence, isNot(contains('refresh-1')));
      expect(error.sentence, isNot(contains('stale')));
    }
  });
}
