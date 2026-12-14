# flutter-field-notes

One feature, built three ways, and what each one cost. Then the rest of the decisions a Flutter app forces on you: how to structure it, what happens when the network, the token or the model misbehaves, where native code earns its place, and how the thing ships.

Every claim in this file has to sit next to the thing that proves it. Nothing here is measured by hand.

## The three questions

1. How do I structure a Flutter feature so the tests survive a change of state management?
2. Which state management do I pick, and what does each one actually cost?
3. What does a mobile app do when the network drops, the token expires, or the device cannot answer?

## Status

Fifteen modules are built. Every other row says not built, because that is what it is. The proof table below each row is generated, so it cannot drift from the code without CI going red.

| Module | The question it answers | State | Evidence |
| --- | --- | --- | --- |
| [`modules/state_management`](modules/state_management/README.md) | One feature in BLoC, Riverpod and GetX, one shared suite above them | built | [green run](https://github.com/Ghon4/flutter-field-notes/actions/runs/49305905616), and the [PROOF.md](PROOF.md) row it generated: 9 dart files, 4 test files, 12 tests, analyze clean, format clean, tests pass |
| [`modules/patterns`](modules/patterns/README.md) | Where each pattern earns its place, one file and one test each | built | [PROOF.md](PROOF.md) row: 6 dart files, 2 test files, 12 tests, analyze clean, format clean, tests pass |
| [`modules/failure`](modules/failure/README.md) | One failure model from HTTP, database and platform errors to a sentence a user can read | built | [PROOF.md](PROOF.md) row: 4 dart files, 2 test files, 16 tests, analyze clean, format clean, tests pass |
| [`modules/wiring`](modules/wiring/README.md) | get_it, providers and plain constructors, and which makes fakes free | built | [PROOF.md](PROOF.md) row: 6 dart files, 1 test file, 8 tests, analyze clean, format clean, tests pass |
| [`modules/dart_lab`](modules/dart_lab/README.md) | Isolates, streams, sealed classes, records, each with the failure it prevents | built | [PROOF.md](PROOF.md) row: 6 dart files, 2 test files, 8 tests, analyze clean, format clean, tests pass |
| [`modules/offline`](modules/offline/README.md) | An outbox with idempotency keys against a server that dies mid-flight | built | [green run](https://github.com/Ghon4/flutter-field-notes/actions/runs/49336940237), and the [PROOF.md](PROOF.md) row it generated: 7 dart files, 3 test files, 11 tests, analyze clean, format clean, tests pass |
| [`modules/auth`](modules/auth/README.md) | Refresh rotation, single-flight refresh, one retry on 401, logout when refresh fails | built | [green run](https://github.com/Ghon4/flutter-field-notes/actions/runs/49337097276), and the [PROOF.md](PROOF.md) row it generated: 6 dart files, 2 test files, 10 tests, analyze clean, format clean, tests pass |
| [`modules/cache`](modules/cache/README.md) | Memory, then disk with a TTL, then network, and refresh on reconnect | built | [PROOF.md](PROOF.md) row: 5 dart files, 2 test files, 12 tests, analyze clean, format clean, tests pass |
| [`modules/lists`](modules/lists/README.md) | Cursor pagination with the frame timings measured, not claimed | built | [PROOF.md](PROOF.md) row: 5 dart files, 2 test files, 9 tests, analyze clean, format clean, tests pass |
| [`modules/lifecycle`](modules/lifecycle/README.md) | Background sync, a notification that routes, a cold start deep link | built | [PROOF.md](PROOF.md) row: 4 dart files, 3 test files, 16 tests, analyze clean, format clean, tests pass |
| [`modules/native_channel`](modules/native_channel/README.md) | A Kotlin platform channel behind a typed Dart API, with a mocked handler | built | [PROOF.md](PROOF.md) row: 4 dart files, 2 test files, 11 tests, analyze clean, format clean, tests pass |
| [`modules/native_java`](modules/native_java/README.md) | One Java Android module doing a job Flutter does badly | built | [PROOF.md](PROOF.md) row: 3 dart files, 2 test files, 9 tests, analyze clean, format clean, tests pass |
| [`modules/a11y_arabic`](modules/a11y_arabic/README.md) | RTL mirroring and Arabic numeral folding, asserted in a widget test | built | [green run](https://github.com/Ghon4/flutter-field-notes/actions/runs/49336793300), and the [PROOF.md](PROOF.md) row it generated: 6 dart files, 3 test files, 16 tests, analyze clean, format clean, tests pass |
| [`modules/security`](modules/security/README.md) | Certificate pinning and obfuscation, and the failure mode each one handles | built | [green run](https://github.com/Ghon4/flutter-field-notes/actions/runs/49334342991), and the [PROOF.md](PROOF.md) row it generated: 7 dart files, 4 test files, 21 tests, analyze clean, format clean, tests pass |
| [`modules/ai_seam`](modules/ai_seam/README.md) | A typed client against a real API, including its refusal case | built | [PROOF.md](PROOF.md) row: 5 dart files, 2 test files, 13 tests, analyze clean, format clean, tests pass |

When a row is built, its Evidence cell gets three things: the CI run that went green on it, the row in `PROOF.md` with the measured counts, and the module README that explains the decision.

## How this stays honest

- `PROOF.md` is generated by `tool/proof.sh` from the code in the commit. Nothing in it is typed by hand.
- CI regenerates it on every push and fails when the committed copy differs from what the code produces. A stale number cannot survive a commit.
- A claim with no link in the Evidence column does not belong in this file.
- A row that is not built says not built. It does not say planned, soon or coming.

## The rules a module must pass

See [RULES.md](RULES.md). Short version: analyzer clean, format clean, tests green in one command, no private dependencies, under fifteen files, and a README that states the decision the module makes.

## How to run it

Each module runs on its own: `cd modules/a11y_arabic && flutter test`, `cd modules/native_channel && flutter test`, `cd modules/ai_seam && flutter test`, `cd modules/cache && flutter test`, `cd modules/lists && flutter test`, `cd modules/failure && flutter test`, `cd modules/lifecycle && flutter test`, `cd modules/patterns && flutter test`, `cd modules/wiring && flutter test`, `cd modules/dart_lab && flutter test`, `cd modules/native_java && flutter test`, `cd modules/offline && flutter test`, `cd modules/auth && flutter test`, `cd modules/security && flutter test`, or `cd modules/state_management && flutter test`. `bash tool/proof.sh --check` regenerates the proof table and tells you whether this commit still matches it.

## Not here

Jetpack Compose, SwiftUI, GraphQL, React and React Native, Django, AWS, Kubernetes. None of them are work I have shipped, and a folder is a promise.
