# dart_lab

Four pieces of Dart that are worth using, each shown next to the failure it
prevents.

## The question

"Isolates, streams, sealed classes, records" is a list of features. The useful
version is: what breaks when you do not use them, and what does using them cost.

## The decision

**Each feature is here because of one specific bug it removes.**

- **Isolates.** `sumOffTheMainIsolate` moves work that would drop a frame off the
  UI isolate. The trap is the copy: an isolate gets its own copy of what it
  captures, so anything unsendable fails at the boundary. That is the good
  failure, and it is why the work has to be a pure function of what you pass.
- **Streams.** `Ticker` builds either a single-subscription or a broadcast
  controller, because the two have different rules and the wrong one throws
  `Bad state: Stream has already been listened to` in production and nowhere in
  development. The test asserts the throw for one and two working listeners for
  the other.
- **Sealed classes.** `Fetch<T>` with `Ready`, `Loading` and `Failed`, and a
  `describe` with no `default`. Adding a variant breaks the switch at compile
  time, which is the whole point of the keyword.
- **Records.** `parseQuantity` returns `({int? value, String? error})` instead of
  returning `-1` for "not a number". A sentinel works until a real value is the
  sentinel, and a nullable plus an out-parameter is forgotten at the first call
  site.

## The failure each one prevents

A dropped frame nobody can reproduce; a stream that throws the second time it is
listened to; a result type that grows a variant and a screen that quietly shows
the wrong message; a parser that returns `-1` and a total that is off by one. All
four are the kind of bug that survives review and shows up in a bug report with
no stack trace.

## What it cost

- `Isolate.run` copies its result, so a big object graph costs a copy. For a
  100k-element list this is fine; for a 50MB payload it is the wrong tool.
- The broadcast controller drops events when nobody is listening. That is the
  semantics, and a screen that subscribes late misses the first tick.
- Sealed classes mean a new variant is a compile error in every switch, which is
  a feature until there are twenty switches.
- Records are anonymous, so a public API returning one has no name to document.

## What would make you choose the other option

- If the work is under a few milliseconds, keep it on the isolate; a copy costs
  more than the work.
- If a stream is a single consumer by design, use a `Future` and stop pretending
  it is a stream.
- If the result needs methods, use a sealed class hierarchy instead of a record.

## What this module does not prove

- The isolate test compares answers; it does not measure frame times, so it does
  not prove the jank is gone, only that the work can leave the isolate.
- The stream tests use a controller and `Duration.zero`, not a real async source.
- There is no test that a missing switch case fails to compile: that is the
  analyzer's job, and `dart analyze --fatal-infos` is what enforces it here.

## How to run it

```
cd modules/dart_lab
flutter pub get
flutter test          # 8 tests, 6 dart files in lib, 2 test files
flutter run           # the record and sealed-class demos on one screen
```

The counts above are the row this module has in `PROOF.md`, which
`tool/proof.sh` generates from the code.
