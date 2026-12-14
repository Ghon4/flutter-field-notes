# native_channel

Where Flutter stops and Kotlin starts, and what the Dart side is allowed to
assume about the other end.

## The question

A platform channel is a stringly-typed boundary to code that can be missing,
can throw, and can answer with something the app never expected. The question is
not "how do I call Kotlin". It is what the Dart side assumes, and where that
assumption is checked.

## The decision

**The channel is behind a typed API that answers with a type, never with a
thrown exception.**

- `batteryLevel()` returns a `Reading`: `BatteryReading(percent)`,
  `BatteryUnavailable(sentence)` or `NotSupported()`. Three outcomes, three
  types, and the screen has something to render in all three. The alternative,
  letting `PlatformException` reach a widget, puts a stack trace on a settings
  screen.
- `MissingPluginException` is a normal answer, not a bug: tests, desktop, web
  and a build that never wired the plugin up all hit it. It maps to
  `NotSupported`.
- The native side can send garbage and the Dart side does not cast it. A level
  outside 0 to 100, or a string where a number was expected, becomes
  `BatteryUnavailable` with a sentence instead of a crash in a `as int`.
- Error codes are a closed set with a sentence each (`UNAVAILABLE`,
  `PERMISSION_DENIED`, `CHANNEL_ERROR`), and an unknown code still gets a
  generic sentence rather than being swallowed.
- The channel name is a constant asserted in a test, and the same string is
  declared in the Kotlin file. A rename on one side fails review instead of
  failing on a device.

## The failure mode it handles

The plugin is not there. On a real phone with a half-configured build, or in any
Flutter test, `invokeMethod` throws `MissingPluginException`. An app that only
handles the success path crashes or shows an empty field. This module treats a
missing native side as a first-class answer, and a test proves it by leaving the
mock handler unset.

The second failure is a native side that answers wrongly. `getIntProperty`
returns `Int.MIN_VALUE` when the device cannot report a level; the Kotlin side
turns that into `UNAVAILABLE`, and the Dart side refuses anything outside 0 to
100 even if it arrives as an int.

## What it cost

- Three types instead of one `int?`. Every caller now has to say what it does
  when the answer is not a number, which is the point, but it is more code than
  `await channel.invokeMethod('batteryLevel')`.
- The Kotlin side has to keep its error codes and strings in step with the Dart
  mapping. The channel-name test catches the name; the codes are caught by
  review and by the fallback sentence.
- A real plugin would live in a package with a `MethodChannel` per platform. One
  file per side is enough to make the boundary visible, and not enough to ship.

## What would make you choose the other option

- If you need this on iOS and Android, write a federated plugin instead of a
  channel in the app: `pigeon` generates both sides from one definition, and the
  type safety is generated rather than hand-kept.
- If the data is available in Dart, do not cross the boundary at all. A channel
  costs a thread hop and a lifetime of version skew.
- If you only need one value once at startup, pass it in through the platform
  config or a method channel call at boot, not a live API.

## What this module does not prove

- **The Kotlin is not compiled in CI.** The workflow has no Android SDK, so
  `DeviceInfoPlugin.kt` is read, not built. The Dart side is tested against a
  mocked handler that answers exactly as the Kotlin file says it does. Building
  it needs `flutter build apk`, an Android SDK and a device or emulator; the
  module README says so rather than implying a green run covers it.
- The mocked handler proves the Dart contract, not the Android behaviour:
  `BatteryManager` and `PowerManager` are not exercised.
- `currentThermalStatus` needs API 29. The Kotlin side answers `UNAVAILABLE`
  below that, and nothing here tests the pre-29 path.

## How to run it

```
cd modules/native_channel
flutter pub get
flutter test          # 11 tests, 4 dart files in lib, 2 test files
flutter run           # on an Android device or emulator with the Kotlin side
                      # built in; anywhere else it shows NotSupported
```

The counts above are the row this module has in `PROOF.md`, which
`tool/proof.sh` generates from the code.
