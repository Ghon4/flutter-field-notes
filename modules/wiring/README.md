# wiring

The same feature wired three ways, and what a fake costs in each.

## The question

"How do you do dependency injection" has three honest answers in Flutter, and
the useful question is not which one is correct. It is what each one costs the
next person who has to test the screen.

## The decision

**Plain constructors by default, a scope when the tree owns the lifetime, a
locator only when something outside the tree needs the dependency.**

- **Plain constructors.** `buildRateLabel({Rates? rates})` is the whole graph. A
  fake costs nothing global, and two tests cannot see each other's fakes because
  there is nowhere for them to live. This is the default because most apps are
  not big enough for the other two.
- **A service locator**, the shape get_it has. A fake costs one registration and
  a reset between tests, and the module shows the failure that follows from
  forgetting the reset: the next test inherits the previous one's fake. That is
  the real cost, and it is invisible until it bites.
- **An InheritedWidget scope**, the shape provider wraps. A fake costs a widget
  in the tree, and in exchange the dependency cannot outlive the screen that
  needed it and nothing global has to be reset. A missing scope fails
  immediately with a named error rather than a null three frames later.

## The measurement

The tests count what the README claims instead of asserting it in prose:

- Plain constructors: **zero** global registrations before a fake is in use.
- Locator: **one** registration per dependency, plus a reset, and a test that
  proves the leak if the reset is skipped.
- Scope: the fake has to be a widget above the consumer, which a widget test
  demonstrates by removing it and asserting the exact error.

All three produce the same label from the same fake, which is the point: the
feature does not know how it was wired.

## The failure mode it handles

The leak. A locator without a reset makes test order matter, and a suite where
test order matters fails on someone else's machine at the worst time. The test
`without a reset the next test inherits the fake, which is the cost` does the
thing it warns about, on purpose, so the cost is visible in the code rather than
in a comment.

## What it cost

- Three ways to build the same object is three ways for the next person to be
  unsure which one is real. The module README is the answer, and the app must
  pick one per layer rather than all three.
- The locator's `registrations` counter exists for the tests.
- The scope needs the consumer to be below it in the tree, which is a constraint
  on where screens can live.

## What would make you choose the other option

- A team already standardised on get_it: use it, and put the reset in a
  `setUp`. Fighting a locator costs more than it saves.
- A dependency that must outlive every screen (a sync engine, an auth client):
  the scope is the wrong shape, and a locator or a constructor at the root is
  right.
- A one-screen app: constructors, and no module needed.

## What this module does not prove

- No package is used: `Locator` is not get_it and `RatesScope` is not provider.
  The shapes are the same; the packages have dispose hooks, async factories and
  scopes this does not model.
- No disposal, no lazy singletons, no async registration.
- It does not measure build performance or rebuild counts, which is where
  provider and InheritedWidget differ in practice.

## How to run it

```
cd modules/wiring
flutter pub get
flutter test          # 8 tests, 6 dart files in lib, 1 test file
flutter run           # the dependency is supplied at the root, once
```

The counts above are the row this module has in `PROOF.md`, which
`tool/proof.sh` generates from the code.
