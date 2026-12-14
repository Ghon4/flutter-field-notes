# lifecycle

A cold start link, a notification the user tapped, and a sync when the app comes
back, with the ordering handled instead of hoped for.

## The question

Routes arrive at the worst possible moment. The link from a cold start lands
before the navigator exists. A notification is tapped while a sync is already
running. Two resumes happen a second apart because the user glanced at another
app. Each one is a small ordering problem, and each one looks like "the deep
link does not work" to whoever reports it.

## The decision

**One queue, one stream, and one debounce.**

- Every way a route can arrive (cold start, notification tap, and anything added
  later) goes through the same parse and the same queue, because to the user
  they are the same thing: I tapped something and I expect that screen.
- A link that arrives before the navigator is ready is queued, not dropped, and
  delivered in arrival order the moment `navigatorReady()` is called. A dropped
  cold start link is a user who taps a notification and lands on the home
  screen.
- Parsing is total. A link to another host, an id with path-traversal characters
  in it, or plain nonsense becomes `UnknownLink` rather than an exception, and
  it is still delivered so the app can say "that link is not one of ours".
- The app scheme and the https link on the app's own host parse to the same
  route, because links that arrive by message are https.
- A resume triggers one sync per debounce window. Two resumes a second apart are
  one resume as far as the network is concerned.

## The failure mode it handles

The cold start. The app is launched by a notification, and the link arrives
before there is a widget tree to route it. The test starts the coordinator, feeds
the link, asserts nothing was delivered yet and the queue holds it, then calls
`navigatorReady()` and asserts it arrives exactly once, in order.

The second is the double resume: background, foreground, background, foreground
in a second, which without a debounce is four syncs and a battery complaint.

## What it cost

- The coordinator owns the queue and the readiness flag, so a screen that
  navigates on its own bypasses all of it.
- The debounce is time-based. A user who genuinely resumes twice in two seconds
  gets one sync, which is right for a sync and wrong for anything the user
  explicitly asked for.
- `UnknownLink` carries the raw string, so it must never be rendered: it is
  attacker-controlled text. The demo screen shows `toString()` for a known
  route, and the app is expected to show a fixed sentence for an unknown one.

## What would make you choose the other option

- If the app uses a declarative router (go_router, Router API), the router owns
  the route and this module's job shrinks to feeding it the link stream.
- If there is one screen and no links, none of this is needed.
- If the sync must happen exactly once per foreground, use the platform's own
  lifecycle stream and drop the debounce, and say so.

## What this module does not prove

- No real `WidgetsBindingObserver` is wired: the demo calls `lifecycle()` from a
  button, and the tests call it directly. The mapping from the platform's
  lifecycle events to `AppEvent` is one line of app code that this module does
  not own.
- No real notification, no real deep link and no real router are involved.
- The queue is unbounded. A pathological sender could queue thousands of links
  before the navigator is ready; the app should cap it and this does not.

## How to run it

```
cd modules/lifecycle
flutter pub get
flutter test          # 16 tests, 4 dart files in lib, 3 test files
flutter run           # the demo starts with a queued cold start link
```

The counts above are the row this module has in `PROOF.md`, which
`tool/proof.sh` generates from the code.
