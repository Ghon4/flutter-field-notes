# ai_seam

Where the app meets a model, and what it does with the answers that are not
answers.

## The question

A chat API can reply, decline, throttle you, reject your key, or hand back
something that is not the shape you expected. Four of those five are not errors,
and treating them as one error is how an app ends up retrying a refusal, or
showing a stack trace where an explanation belongs.

## The decision

**Every outcome is a type, and only the retryable ones are retried.**

- `ChatReply`, `ChatRefusal`, `ChatRateLimited`, `ChatUnauthorized`,
  `ChatFailure`. The screen switches on the type, so it cannot accidentally
  render a refusal as a blank reply.
- A refusal is an answer. It is either the provider's `refusal` field or a
  `finish_reason` of `content_filter`, and both become `ChatRefusal` with a
  sentence for the screen. It is never retried: asking again spends money to be
  told the same thing.
- Retries are limited to the cases where the same request could plausibly work
  next time: a 429, a 5xx, or a transport that threw before any answer arrived.
  A 400 and a 401 are not retried, because the request will stay wrong and the
  key will stay wrong.
- `Retry-After` is obeyed when the server sends it. A server that says "two
  seconds" is telling you something a backoff curve is guessing at.
- The key goes in the `Authorization` header and never in the body, and a test
  asserts the encoded body does not contain it, because bodies are what end up
  in logs.
- A 200 that carries the provider's error envelope is not read as a reply. Some
  proxies do this, and a client that only checks the status code renders the
  error object as an answer.

## The failure mode it handles

The model refuses, and the app retries. That is the expensive one: three
attempts, three refusals, and a user waiting on a spinner for a sentence the
first response already contained. The test asserts one attempt and no sleeps on
a refusal, and two attempts on a 429.

The second is a provider that answers 200 with an error object. The client
checks for the envelope before it looks at `choices`, so the app shows "the
assistant is busy" instead of a blank bubble.

## What it cost

- Five result types and a `switch` at every call site. That is the price of not
  collapsing "declined" and "broken" into one `catch`.
- The client owns the retry policy, so it also owns the backoff. An app with
  several clients has several policies unless they are shared.
- Parsing is defensive to the point of being verbose: every field is checked
  before it is used, because a model API's response shape is not something this
  repo controls.

## What would make you choose the other option

- If you are calling a provider SDK that already types its responses, use it and
  keep this module's retry and refusal rules on top.
- If the app streams tokens, the refusal can arrive mid-stream, and the type has
  to be a state in a stream rather than a return value. That is a different
  module.
- If the only consumer is a single screen with a spinner, a `try/catch` around
  one call is honest and this is more structure than the app can use.

## What this module does not prove

- **No real API is called in CI.** There is no key in this repo and no spend in
  this workflow. The payloads in the tests are shaped like the provider's real
  envelope (choices, message, refusal, finish_reason, error.code) and a
  `Transport` seam is where a real HTTP client goes, but "it works against the
  live provider" is not something this repo claims.
- The model's own behaviour is not tested, only the app's handling of what it
  returns.
- Token counting, streaming, tool calls and cost accounting are out of scope
  here; the seam is deliberately narrow enough to see the four answers.

## How to run it

```
cd modules/ai_seam
flutter pub get
flutter test          # 13 tests, 5 dart files in lib, 2 test files
flutter run           # the demo answers like an unreachable provider, so it
                      # shows the failure path rather than pretending to be live
```

The counts above are the row this module has in `PROOF.md`, which
`tool/proof.sh` generates from the code.
