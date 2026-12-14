# cache

Memory, then disk with a TTL, then the network, and what to show when the
network is the part that failed.

## The question

Every app caches something. The decision that matters is not where the cache
lives, it is what a read does when the value is old and the network is gone.
Returning an error there throws away the only answer the app has.

## The decision

**Three layers, and a stale answer is a result rather than a failure.**

- A read walks memory, then disk, then the network, and stops at the first layer
  that has something inside its TTL. A disk hit is promoted to memory, so the
  second read in a process does not touch the disk.
- The expiry is stored with the value as a date, not recomputed from a TTL on
  read. "Five minutes from when it was written" has to survive the app being
  closed, and a stored TTL cannot.
- A failed load with a stale entry returns `CacheStale`: the old value, its age,
  and the reason for a log. A failed load with nothing cached returns
  `CacheMiss`. Neither throws, so the screen decides what to say and can say
  "showing saved data".
- `refreshOnReconnect` replaces every entry past its TTL, and a failure on one
  leaves the stale entry in place instead of clearing it. Clearing it would turn
  a partial refresh into data loss.
- Two reads of the same key at the same time share one load, so a screen that
  rebuilds twice does not send two requests.

## The failure mode it handles

The user opens the app on a train. The disk has a rate from an hour ago, the
network times out. Without the stale branch the app shows an error and a blank
screen; with it, the app shows the rate, says it is an hour old, and refreshes
when the connection comes back. The test does exactly that: load, move the clock
past the TTL, fail the loader, and assert the value, its age and the reason.

The second failure is the cache that quietly never expires because the TTL was
recomputed at read time. The test asserts the stored expiry date, so a restart
cannot extend an entry's life.

## What it cost

- Every read is a type with three cases, and every screen has to decide what to
  show for `CacheStale`. That is the point, but it is more code than `??=`.
- The cache owns the TTL for every key. A screen that needs a different TTL for
  one endpoint needs a second cache or a per-key TTL, which this does not have.
- Memory is unbounded here. A real app needs an eviction policy, and pretending
  otherwise in a module would be the sort of thing this repo is trying not to
  do.

## What would make you choose the other option

- If the data must be correct rather than available, do not serve stale. Show
  the error and let the user retry, and say so in the README so the next person
  knows it was a choice.
- If the app is a single screen with one request, the HTTP client's own cache
  and an `if (cached != null)` is honest.
- If you need offline writes, that is the outbox module, not this one. A cache
  answers reads; it does not keep changes.

## What this module does not prove

- The disk store is in memory. The interface is the shape a file or a database
  would implement, and the tests prove the cache's behaviour through it, not the
  durability of any particular storage.
- The clock is injected, which is what makes the TTL testable and also means
  nothing here tests behaviour against a real device clock that jumps.
- No eviction, no size limit, no encryption at rest. A real cache decides all
  three, and this one says it does not.

## How to run it

```
cd modules/cache
flutter pub get
flutter test          # 12 tests, 5 dart files in lib, 2 test files
flutter run           # the demo loader fails after the first call, so a read
                      # past the TTL shows the stale branch
```

The counts above are the row this module has in `PROOF.md`, which
`tool/proof.sh` generates from the code.
