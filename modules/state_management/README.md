# state_management

One rates feature, built three times: BLoC, Riverpod and GetX. Same domain, same repository interface, same fake, one shared test suite above all three.

## The decision

The framework sits below a screen that knows nothing about it. `RatesScreen` takes a `RatesState` and a refresh callback. Each framework gets one thin adapter that turns its own state into that pair.

That is the whole trick, and it is the part people skip: a widget test binds to widgets, and `BlocBuilder`, `Consumer` and `GetBuilder` are different widgets. If the screen itself is framework free, the same test bodies run against all three, and the comparison stops being an opinion.

What it does not prove: that each framework's own state logic is right. Those need their own tests, and each one has them here: `blocTest`, a `ProviderContainer`, and a plain controller test for GetX.

## What each one cost

| | Files | Lines | What it needed that the others did not |
| --- | --- | --- | --- |
| Shared | 3 | 178 | the model, the fake repository, the screen, the app |
| BLoC | 2 | 64 | an event class per intent, and a provider above the builder |
| Riverpod | 2 | 78 | a scope wrapper, and a post-frame callback so the first load does not run inside `build` |
| GetX | 2 | 55 | `update()`, because `GetBuilder` rebuilds on that call and not on an Rx change |

Those numbers are the honest ones. The GetX adapter is the shortest and it is also the one that surprised me: the screen stayed on the spinner until the controller called `update()`, which is a line you only learn by running it.

## What would make you choose otherwise

- BLoC when several people touch the same feature and the event list is worth reading in a pull request.
- Riverpod when the app has many independent async sources and you want the dependency graph to be explicit and testable without a widget.
- GetX when the team already uses it and the feature is small. It is the least ceremony and the least structure, in that order.

## Run it

```sh
flutter pub get
flutter test
flutter run   # three tabs, one per framework
```

Every count in this file is regenerated in `PROOF.md` by `tool/proof.sh` at the repository root.
