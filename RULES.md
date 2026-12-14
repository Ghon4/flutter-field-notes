# The rules a module must pass

A module is a folder under `modules/` with its own `pubspec.yaml`. It is finished when every line below is true, and the proof table shows it.

1. `dart analyze --fatal-infos` is clean.
2. `dart format --set-exit-if-changed .` is clean.
3. `flutter test` passes in one command, from the module folder, with no setup.
4. No private dependencies and no paid service. A test that needs a server gets a fake in the same repo.
5. Fifteen files or fewer in `lib/`. If it needs more, the module is trying to answer two questions and should be split.
6. It runs on an emulator from a clean checkout, and the README says how.
7. The module README states the decision it makes, what it cost, and what would make you choose the other option.
8. Every number in its README appears in `PROOF.md`, generated, not typed.

A module that cannot meet these does not go in the repo. Half a module with a note saying so is worse than an empty shelf, because the note is what a reader trusts.
