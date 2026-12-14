# failure

One model for every way this app can fail, with a sentence for the person and a
hint for the log.

## The question

A screen can be handed an HTTP status, a SQLite exception, a platform channel
code, or a `TypeError` from a null nobody expected. Four shapes of error become
four different dialogs, and one of them shows a stack trace to a user. The
question is what the screen actually receives.

## The decision

**A failure is a value, not a throw, and it carries two strings: one for the
person, one for the log.**

- `AppFailure` is sealed: network, server, auth, validation, not found, conflict,
  storage, platform, unknown. A screen that switches on it cannot forget a case,
  because the compiler checks.
- `sentence` is short, specific and about what the person can do. It never
  contains a status code, a provider message, a constraint name or a stack.
- `hint` is the opposite: the status, the provider's message, the platform code.
  It goes to the log and never to the screen. A test asserts a
  `NullPointerException` from the provider appears in the hint and not in the
  sentence.
- `retryable` is part of the type, so the retry button exists only when retrying
  could work. A 404 and a full disk get no button; a 503 and a locked database
  do.
- The mappers are total. `fromHttp`, `fromDatabase`, `fromPlatform` and
  `fromUnknown` always answer, because a mapper that can throw is one more
  failure path with no model.
- A body that is not JSON, or not there at all, does not change the mapping: the
  status still decides, and the hint is simply thinner.

## The failure mode it handles

The provider returns `{"error":{"message":"NullPointerException at
OrderService.kt:88"}}` with a 500. The naive app shows that message, which tells
the user nothing and tells an attacker where the code is. Here the screen says
"the service is having trouble", the log gets the message, and the retry button
is there because a 500 might pass.

The second is the unmapped error. Something throws that nobody classified. It
still becomes an `UnknownFailure` with a sentence, and the hint records the
runtime type so the next person knows what to map.

## What it cost

- Every call site now converts before it renders. A helper that throws is still
  possible, and nothing here stops a `try/catch` that rethrows.
- Sentences are generic by design: "the service is having trouble" is honest and
  less useful than "the rates service is down". Making them specific needs the
  context of the call, which the mapper does not have.
- The database codes are string matches on the exception text. That is what the
  Dart SQLite drivers give you, and it is brittle in a way the tests only partly
  cover: a driver that changes its wording silently becomes `StorageFailure`.

## What would make you choose the other option

- If the app has one call and one screen, a `try/catch` with two messages is
  less machinery for the same result.
- If the backend already returns typed problem documents (RFC 9457), map those
  fields instead of status codes; the type stays, the mapper gets shorter.
- If the app is a CLI or a library, throwing is the right contract and this
  module is a UI concern.

## What this module does not prove

- The database and platform errors are strings the tests feed in, shaped like
  the real ones. No SQLite driver runs in these tests and no platform channel is
  called.
- No HTTP client is involved; `fromHttp` takes a status and a body.
- Localisation: the sentences are English and live in code. An app that ships in
  Arabic needs them in ARB files, and that is a different module's problem.

## How to run it

```
cd modules/failure
flutter pub get
flutter test          # 16 tests, 4 dart files in lib, 2 test files
flutter run           # the demo shows a mapped 503: a sentence and a retry
```

The counts above are the row this module has in `PROOF.md`, which
`tool/proof.sh` generates from the code.
