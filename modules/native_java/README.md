# native_java

One Java Android module doing a job Flutter does badly, behind a typed Dart API.

## The question

Flutter's answer to "we need a platform API" is a plugin, a channel and a native
file. The interesting part is not that it can be done; it is what the Dart side
is allowed to assume about the other end, and why this job belongs on the other
end at all.

## The job, and why it is Java's

Reading the device's free and total storage. Dart has no API for it. On Android
the answer is `android.os.StatFs`, a synchronous filesystem call, and a
synchronous filesystem call on the UI isolate is what a 60fps budget cannot
afford. So: `StorageInfoPlugin.java` behind a channel, and a typed Dart API in
front of it.

It is Java rather than Kotlin on purpose. Both work, most Android codebases this
app would join are still Java, and the point of the module is that the boundary
is the same either way.

## The decision

**The boundary is typed on the Dart side and total on both.**

- `read()` returns a `StorageReading`: `StorageKnown(info)`,
  `StorageUnavailable(sentence)` or `StorageNotSupported()`. A screen renders
  something in all three, and no `PlatformException` reaches a widget.
- `MissingPluginException` is a normal answer, not a bug: tests, desktop, and a
  build without the module all hit it. It maps to `StorageNotSupported`.
- Numbers from the other side are checked before they are trusted. A total of
  zero, a negative free space, or free space larger than the total is refused
  with a sentence rather than rendered as a bar that divides by zero.
- The Java side refuses the same things from its end: a missing files
  directory, or a `StatFs` that answers nonsense, becomes `UNAVAILABLE`, which
  the Dart side maps to a sentence.
- The channel name is a constant on both sides and asserted in a Dart test, so a
  rename on one side fails review rather than failing on a device.

## The failure mode it handles

The module is not there. On a build where the Java was never registered, or in
any Flutter test, `invokeMethod` throws `MissingPluginException`. The screen
shows "this device does not report storage" instead of crashing, and a test
proves it by leaving the mock handler unset.

The second is a native side that answers wrongly. `StatFs` on an unmounted or
full filesystem can return values that make no sense; both ends refuse them.

## What it cost

- Three Dart types for one number pair. The screen handles all three, and that
  is the price of not putting a `try/catch` around a platform call.
- Java in a Flutter repo is a second toolchain: Gradle, a JDK, an Android SDK,
  and a CI job that takes minutes rather than seconds.
- The Java side has no unit test in this repo. JUnit would need a Gradle test
  task and an Android test runner; the Dart contract is tested instead, and the
  Java is compiled by the native workflow.

## What would make you choose the other option

- If the value is needed once at startup, pass it through the platform config or
  a channel call at boot rather than a live API.
- If a maintained plugin exists (`disk_space`, `path_provider` for directories),
  use it: a plugin carries the iOS side too, and this module does not.
- If the app can live with a coarse answer, a channel hop is not worth it.

## What this module does not prove

- **The Java is compiled, not run.** The `native` workflow builds the APK, so
  `StorageInfoPlugin.java` and `MainActivity.java` have to compile; no emulator
  starts, so `StatFs` has never been called on a device by this repo.
- The Dart tests use a mocked handler that answers exactly as the Java file says
  it does. The Android behaviour is the Java file's behaviour, not something the
  tests can see.
- The filesystem numbers on a real device (internal versus external, and what
  "free" means on a full filesystem) are not exercised.

## How to run it

```
cd modules/native_java
flutter pub get
flutter test                # 9 tests, 3 dart files in lib, 2 test files
flutter build apk --debug   # compiles the Java; what the native workflow does
flutter run                 # on a device: the real free space. Anywhere else:
                            # NotSupported.
```

The counts above are the row this module has in `PROOF.md`, which
`tool/proof.sh` generates from the code.
