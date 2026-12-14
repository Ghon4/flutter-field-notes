# lists

Cursor pagination that ends on the right page, and a measurement of what a page
append costs instead of a claim that it is fast.

## The question

A paginated list is three decisions, and every hand-rolled one gets at least one
of them wrong: when does the list end, what happens when the server sends a row
twice, and what does scrolling to the bottom do when a request is already in
flight.

## The decision

**End on the server's cursor, dedupe by id, and share the load in flight.**

- The list ends when the server returns no cursor. Not when a page is shorter
  than the page size: servers return short pages for filtered queries, and a
  client that guesses stops early and looks broken. A test feeds it a two-row
  page followed by another page and asserts the list keeps going.
- An empty page with a cursor is not the end either. The list keeps the cursor
  and asks again.
- Items are deduped by id, because a server whose data shifts under the cursor
  will send the same row twice. Without it, the duplicate key crash is a matter
  of time.
- Two loads at once share one request. The scroll listener fires more than once
  near the bottom, and the naive version fetches the same page twice.
- A failed page does not move the cursor, so the retry asks for the page that
  failed rather than skipping it. A test asserts the cursor sequence is
  `null, '1', '1'`.

## The measurement, not the claim

The module measures two things a reader can check by running the tests:

- **How many rows a page builds.** With 200 rows and pages of 50, a page append
  builds the rows that fit on the screen, not the page and not the list. The
  test asserts the count, and fails if a change makes the list build everything.
- **How long the append frame took.** A `Stopwatch` around the frame is printed
  by the test run, with a loose bound so it cannot go flaky.

The printed number is the widget tester's frame on the machine running the
tests, not a device's. It is in the test output rather than in this file,
because a number typed into a README is a claim and a number printed by a test
is a measurement. `PROOF.md` carries the counts; the timing lives in the log.

## The failure mode it handles

Infinite scroll that never ends, or ends too early. The first is a client that
keeps asking for the same page because it never stored the cursor; the second is
a client that decided a short page meant the end. Both look like a bug in the
server to whoever is using the app. The tests pin both behaviours with a fake
server that records every cursor it was asked for.

## What it cost

- `PagedList` owns the cursor, the seen-set and the in-flight future. A screen
  that keeps its own list alongside it will drift.
- Dedupe needs a stable id from the item, so the caller passes `idOf`. An API
  without one forces a composite key at the call site.
- The scroll threshold is a guess (200 pixels here). Too small and the list
  stalls at the bottom; too large and it loads pages nobody reads.

## What would make you choose the other option

- If the API is offset-paginated, a cursor buys nothing and the client can be
  simpler; offset has its own bug (rows shift between pages) and this module
  would not fix it.
- If the list is short and known, load it all and skip this.
- If the backend can push updates, a paginated pull is the wrong shape: a
  stream of changes with a local merge is the honest version.

## What this module does not prove

- The server is a fake in the tests. No real cursor, no real network, no
  server-side ordering guarantees are exercised.
- The timing is the widget tester's frame. A device frame, with a real raster
  thread, is a different number, and this repo does not claim it.
- There is no pull-to-refresh, no cache, and no state restoration; those are the
  cache and lifecycle modules.

## How to run it

```
cd modules/lists
flutter pub get
flutter test          # 9 tests, 5 dart files in lib, 2 test files
flutter test test/frame_cost_test.dart   # prints the append timing it measured
flutter run           # the demo: forty fake rows in pages of ten
```

The counts above are the row this module has in `PROOF.md`, which
`tool/proof.sh` generates from the code.
