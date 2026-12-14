# auth

What happens between "the access token expired" and "the user is looking at a
blank screen", and why the difference is usually one refresh too many.

## The question

Access tokens expire on purpose. The app has to notice, refresh once, and carry
on, without turning ten requests that fail at the same moment into ten refreshes
that invalidate each other. The refresh token rotates on every use, so a client
that refreshes carelessly logs its own user out.

## The decision

**One 401 buys one refresh and one retry. Everyone waits for the same refresh.**

- A 401 on a request triggers exactly one refresh and exactly one retry. If the
  retry is refused too, the session ends, because the token was not the problem
  and a second refresh would be a loop.
- Concurrent 401s share one refresh. Ten requests that fail together get the
  same future, so the server rotates the refresh token once. Ten rotations would
  leave nine of those responses holding a refresh token that is already dead,
  and the next 401 would log the user out.
- The rotated pair is written to the store before anything else uses it. The
  refresh token that was just spent is already invalid on the server; keeping it
  in memory is how an app ends up presenting a dead token.
- A refused refresh clears the session and calls `onLoggedOut`, so the app can
  show sign-in instead of a screen that will never load. There is no retry of a
  refused refresh: revoked and reused tokens do not start working again.

## The failure mode it handles

Two screens open requests at the same moment against an expired access token.
Without single-flight, both refresh: the first rotates the pair, the second
presents a refresh token that is now spent, the server refuses it, and the app
logs out a user whose session was fine. The test does this with ten concurrent
requests and asserts one refresh and ten successful retries.

The second failure is the loop. A refresh that succeeds and a retry that is
still refused means the problem is somewhere else. The client stops after one
attempt, clears the session and says so, rather than refreshing forever against
a server that will never say yes.

## What it cost

- Every authorized call goes through the client. A stray `http.get` with a token
  pasted in is outside all of this, and nothing here will notice.
- The refresh is single-flight per client instance. Two clients sharing one
  store would each refresh; the store has to be written under one owner.
- Logging out is a callback, not a navigation. The app decides where the user
  lands, which is right, but it also means an app that forgets to wire the
  callback leaves the user on a dead screen.
- The sentences the user sees are deliberately vague about the cause. A refresh
  refusal can mean revoked, expired or replayed, and telling the user which one
  is a gift to whoever stole the token.

## What would make you choose the other option

- If the API can issue long-lived tokens safely for the device (a kiosk, a
  service account), skip refresh entirely and rotate on a schedule.
- If the app is a browser SPA on the same domain, httpOnly cookies remove the
  access token from the client altogether, and this module has nothing to do.
- If the refresh endpoint can return the same refresh token until it is close to
  expiry, single-flight matters less. It still matters the moment two requests
  refresh at once, so keep it.

## What this module does not prove

- The API is a fake, not HTTP. The four answers a real server gives (200, 401,
  refresh refused, refresh worked and the retry failed) are what the client
  reasons about; mapping real status codes onto them is the app's job.
- It does not check expiry before sending. `TokenPair.isExpiredAt` exists for an
  app that wants to refresh ahead of the 401, and the tests here deliberately
  exercise the 401 path instead.
- The store is in memory. Persisting the pair to a keychain or encrypted
  preferences is a separate decision, and this module does not claim to make it.

## How to run it

```
cd modules/auth
flutter pub get
flutter test          # 10 tests, 6 dart files in lib, 2 test files
flutter run           # the demo screen starts with an expired access token, so
                      # the first call refreshes once and then succeeds
```

The counts above are the row this module has in `PROOF.md`, which
`tool/proof.sh` generates from the code.
