# patterns

Four patterns, one file each, and the sentence that matters more than the
pattern: where it earns its place and where it does not.

## The question

"Uses design patterns" is not a claim a reader can check. The checkable version
is: here is the problem, here is the shape that solves it, here is the test that
shows the shape working, and here is the case where the shape is the wrong
answer.

## The decision

**Four patterns, chosen because each one removes a specific kind of change.**

- **Strategy**, as a sealed `Discount` type rather than an interface with three
  implementations. A new rule is one class and one line in `discountFor`, and
  every rule is testable alone. It stops earning its place at two branches that
  will never grow: an `if` is clearer.
- **Decorator**, because retrying belongs to the boundary and not to the
  repository. `RetryingRates` wraps `Rates` and is still a `Rates`, so nothing
  upstream knows. It stops earning its place when the wrapper needs the wrapped
  type's internals, which is an adapter with a misleading name.
- **Adapter**, because a vendor's strings and nulls should stop at the edge.
  `LegacyRateSource` turns `{"rate":"12.40"}` into a `double?` and a malformed
  payload into `null` rather than a crash three layers up. It stops earning its
  place when it is a rename of every method, which hides nothing.
- **Builder**, because a search with required and optional parts can be invalid,
  and the type should refuse to exist in that state. `SearchQuery.build` trims,
  validates the limit, and is the only way to make one. It stops earning its
  place for a two-field object: a constructor is shorter.

## The failure mode each one handles

The change that arrives later. A new discount code, a retry policy that differs
per endpoint, a vendor that returns `"rate": "n/a"`, a limit of 0 from a slider.
Each of those lands in one file here, and the tests show what the boundary does
with it: a zero total instead of a negative price, a typed exception after the
attempts are spent, a null rate instead of a parse crash, and an `ArgumentError`
at construction rather than a 400 from the server.

## What it cost

- Four extra types for four small behaviours. A codebase of four screens would
  be worse with them.
- The sealed `Discount` needs a `switch` that is exhaustive, which is a
  compile-time win and also means adding a variant touches the compiler's list
  of places to fix. That is the trade.
- The decorator's `calls` counter exists for the tests. Production wrappers
  should not carry counters; they should emit metrics.

## What would make you choose the other option

- Two branches that will not grow: an `if` and a comment.
- A vendor you will replace within the quarter: adapt it in one function and
  skip the interface.
- A value object with two required fields: a constructor with asserts.

## What this module does not prove

- These are the small versions of each pattern. Real ones carry generics,
  disposal, and error handling that would obscure the point.
- No pattern here is exercised under concurrency, and the decorator does not do
  backoff or jitter; that is the cache and ai_seam modules' territory.
- Nothing here proves a pattern is right for a particular app. That is a
  judgement about expected change, and this module can only show the shape of
  the judgement.

## How to run it

```
cd modules/patterns
flutter pub get
flutter test          # 12 tests, 6 dart files in lib, 2 test files
flutter run           # one line per pattern on one screen
```

The counts above are the row this module has in `PROOF.md`, which
`tool/proof.sh` generates from the code.
