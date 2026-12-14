# security

What the app does about two things it cannot assume: that the network is
honest, and that nobody reads the binary.

## The question

The CV line says certificate pinning and code obfuscation. Both are easy to
claim and hard to check, so this module makes them checkable: a pinned client
whose refusal is a test, and a release command that is a value with guards on
it instead of a line in a document.

## The decision

**Pin the certificate, twice, and check it in two places.**

- Two pins: the certificate the build ships against, and the next one. One pin
  is the version of this module that locks every user out the day the
  certificate rotates.
- The pin is the SHA-256 of the certificate's DER bytes, kept as 64 hex
  characters. `Pin.ofPem` reads it from a PEM at build time, so the pin comes
  from the certificate that will actually be served, not from someone copying a
  string.
- `badCertificateCallback` decides only when the platform's own validation has
  already failed. A proxy holding a CA the device trusts fails nothing, so that
  callback never runs and a client that checks the pin only there pins nothing.
  `PinnedHttpClient` therefore checks the certificate on the response of every
  connection as well, and drops the connection before reading a byte of body
  when the pin does not match.

**Obfuscate the release build and keep the symbols.**

- `ReleaseBuild` produces `flutter build apk --release --obfuscate
  --split-debug-info=build/symbols/<app>/<version>`.
- The symbol directory is required, versioned and refused unless it sits under
  `build/`, so the mapping cannot be committed with the source and two builds
  cannot overwrite each other's symbols.
- Obfuscation renames identifiers. It does not hide strings, URLs, asset names
  or anything else that is data rather than code, so a key that ships in the
  binary is still a key that ships in the binary. This module does not pretend
  otherwise.

## The failure mode each one handles

- **Pinning** handles the network being read or rewritten by something the
  device trusts. The app keeps working through a certificate rotation because
  the backup pin is already in the build, and reports `rotationDue` when it had
  to use it, which is the signal to ship a new pin set before the next
  rotation. A pin that matches neither fails closed with a sentence that names
  the host and carries no pin, and there is no fallback to plain HTTP.
- **Obfuscation** handles the binary being read by someone who wants the
  endpoints, the field names or the shape of the logic. It raises the cost of
  reading the app; it does not make the app a secret.

## What it cost

- Every rotation is a release. The backup pin buys one rotation of runway, not
  an unlimited one.
- Two certificates to manage, and a process that has to add the next pin to a
  build before the certificate it replaces expires.
- Debugging TLS gets worse: a pin mismatch looks like a network error in a log
  unless the short pin is logged. That is why `PinException` carries the host
  and the reason and nothing else.
- This pins the certificate, not the public key. A renewal that keeps the key
  needs no new pin; a renewal with a new key needs a shipped pin set. Pinning
  the public key instead would survive re-issuance, at the cost of parsing the
  SubjectPublicKeyInfo out of the DER by hand.

## What would make you choose the other option

- If you do not control the certificate's rotation, do not pin. A pin against
  someone else's CDN is a scheduled outage.
- If you only need this on Android and want it without code, the platform
  network security config does the same job with less to test. This module
  exists because the same rule has to hold on iOS, and because a refusal you
  can test is worth more than a config file you cannot.
- If the app is not the only client, pin at the gateway instead, where one
  rotation covers everything.

## What this module does not prove

- No APK is built in CI: the workflow has no Android SDK, so the obfuscation
  half is a guarded command with tests, not a produced artifact. The command it
  prints is the command a release job runs.
- The pin tests use a TLS server on loopback with certificates in
  `test/fixtures`, including their private keys. Those keys are for localhost
  and for tests only. They are checked in on purpose so the test needs no
  network and no `openssl` on the runner. To regenerate them:

  ```
  openssl req -x509 -newkey rsa:2048 -nodes -keyout ca_key.pem -out ca.pem \
    -days 7300 -subj "/CN=flutter-field-notes test CA"
  openssl req -newkey rsa:2048 -nodes -keyout server_key.pem -out server.csr \
    -subj "/CN=localhost"
  printf "subjectAltName=DNS:localhost\nbasicConstraints=CA:FALSE\n" > server.ext
  openssl x509 -req -in server.csr -CA ca.pem -CAkey ca_key.pem \
    -CAcreateserial -out server.pem -days 7300 -extfile server.ext
  ```

## How to run it

```
cd modules/security
flutter pub get
flutter test          # 21 tests, 7 dart files in lib, 4 test files
flutter run           # the screen, on an emulator; it makes no network call
```

The counts above are the row this module has in `PROOF.md`, which
`tool/proof.sh` generates from the code.
