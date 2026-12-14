# offline

What the app does with a change the user made while the network was not there,
and what it does when the server dies halfway through accepting it.

## The question

The user taps "pay", the request leaves, and the answer never comes back. Did it
land? A retry that guesses wrong charges them twice. A retry that refuses to
guess loses the order. There is no version of this that is safe without the
server's help, so the client's job is to make the retry answerable.

## The decision

**Write the change down first, give it a key once, and retry with that key.**

- The mutation is persisted before the request leaves. A crash costs a retry,
  never the change. The test asserts the queue already held the mutation at the
  moment the sender was called.
- The idempotency key is minted when the user acts and reused on every attempt,
  including after a restart. A fresh key per retry is the same as having no key:
  the server cannot tell a retry from a second order.
- The server's answer is reduced to four cases. `accepted` and `duplicate` both
  clear the queue, because in both the change exists exactly once. `retryable`
  keeps it and stops the pass, so the next change cannot overtake it.
  `rejected` dead-letters it, because retrying a 422 forever blocks the queue.
- Attempts are counted in the persisted record before the request goes out, and
  a mutation past `maxAttempts` is dead-lettered. One poison change cannot stop
  the queue from ever draining.
- Two flushes at once share one pass, so the network never sees the same key
  twice from two callers.

## The failure mode it handles

The server applies the write, then the connection drops before the answer. The
client cannot know whether it landed. On the next attempt the server recognises
the key, answers `duplicate`, and the change is cleared with exactly one effect
on the server. The test does this against a simulated server and asserts both
numbers: two attempts, one application.

The second failure it handles is the app being killed mid-flight. The queue is
on disk before the request, and the attempt count is on disk before the retry,
so a crash loop cannot retry forever and a crash cannot lose the change.

## What it cost

- Every mutation needs a stable id that survives a restart, which means the id
  is data, not a runtime object. Anything that regenerates it on the way out
  quietly breaks the guarantee.
- The server has to honour the key. If it does not, this module is at-least-once
  delivery with extra steps, and the honest description of it is "may duplicate".
- Ordering is per device and per queue. Two devices each keep their own order,
  and the server sees whatever arrives.
- No backoff lives here. A `retryable` answer stops the pass and the app decides
  when to try again, because the right cadence depends on the app's lifecycle
  and this module does not pretend to know it.

## What would make you choose the other option

- If the server can own it, a transactional outbox on the server side is
  stronger: the change and the queue entry commit together, and the client never
  needs a key.
- If the whole queue can be sent in one atomic call, do that instead of per-item
  retries. It is one round trip and one place for the ordering to be wrong.
- If the changes are naturally mergeable (counters, sets, edits to independent
  fields), a CRDT removes the need for exactly-once entirely.

## What this module does not prove

- The sender is a simulated server, not HTTP. The four outcomes are the
  contract; mapping 2xx, 409, 5xx and 4xx onto them is the app's job, and the
  module does not claim a real network was exercised.
- The store is in memory. It has the right interface for a file or a table, and
  the tests prove the outbox's behaviour through that interface, not the
  durability of any particular storage engine.
- It does not test clock skew, which is the usual reason a key that "never
  changes" turns out to change.

## How to run it

```
cd modules/offline
flutter pub get
flutter test          # 11 tests, 7 dart files in lib, 3 test files
flutter run           # the demo screen; the server takes the first write and
                      # drops the answer, so the first sync leaves it waiting
```

The counts above are the row this module has in `PROOF.md`, which
`tool/proof.sh` generates from the code.
