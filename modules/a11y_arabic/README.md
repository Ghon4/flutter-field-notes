# a11y_arabic

What an app that says it is Arabic has to get right before it claims the word.

## The question

Two things break in an Arabic build that nobody notices in English: the numbers,
and the direction. Both are cheap to fix if they are decided at the edge of the
app and expensive to fix later, when a parser somewhere deep in the code has
already assumed ASCII digits and left-to-right.

## The decision

**Fold the digits at the edge, once, and keep the user's own digits on screen.**

- `parseNumber` takes whatever the keyboard produced and returns a `num?`. It
  handles both Arabic digit sets, because Arabic-Indic (U+0660 to U+0669) is not
  the only one: Persian and Urdu keyboards produce Eastern Arabic-Indic (U+06F0
  to U+06F9), and a field that accepts one and rejects the other tells a user
  their number is wrong when it is not.
- It also strips the bidi marks (U+200E, U+200F, U+061C, the embeddings and the
  isolates) and reads the Arabic decimal and thousands separators. A number
  pasted out of a chat arrives with those in it, and `num.parse` fails on every
  one of them.
- The field keeps what the user typed. Rewriting a user's digits under the
  cursor is how a form loses their trust; the conversion happens once, in
  `onChanged`, and the app stores ASCII.

**Mirroring comes from the direction, not from left and right.**

- `DirectionalArrow` names the direction it means ("next"), and picks the glyph
  from `Directionality.of(context)`, so a screen cannot tell an Arabic reader to
  go backwards.
- `AmountRow` pads with `EdgeInsetsDirectional` and lets the row order follow
  the direction, so there is no "left" anywhere in the code to get wrong later.
- The tests assert geometry, not flags: the icon sits on the reading side of the
  label in both directions, and an app whose locale is Arabic mirrors with no
  explicit `Directionality` at all.

## The failure mode it handles

A user types ٢٥٠ into an amount field and the app sends `٢٥٠` to an API that
expects a number, or sends `0`, or throws. Or the field accepts ASCII digits
only, and the number pad on their phone produces Arabic ones, so the field looks
broken. Both are the same bug: the conversion is happening somewhere that does
not know about digits. This module puts it in one place and tests that place.

## What it cost

- Every number that crosses into the app has to go through `parseNumber`. A
  developer who formats a number with `toString` and ships it will still produce
  ASCII digits inside an Arabic sentence, and only a review catches that.
- Display conversion is a second call. `toArabicIndic` is deliberately not a
  formatter for whole sentences: it walks runes and would happily convert a
  phone number in a paragraph that should stay ASCII.
- Two digit sets and four separator characters are more cases than an English
  app has, and they are all in one file so they can be read in one sitting.

## What would make you choose the other option

- If you only need display formatting and never parse input, `intl`'s
  `NumberFormat` with an Arabic locale does it and you should not hand-roll
  `toArabicIndic`. Folding is still needed on the way in, because the keyboard,
  not the app, decides which digits arrive.
- If the backend accepts UTF-8 digits and nothing sorts or searches on the
  value, you can store what was typed. Then say so in the module README,
  because the next person will assume the stored value is a number.

## What this module does not prove

- It does not check glyph shaping or font fallback. Whether the Arabic renders
  correctly is a font question, and this repo does not ship a font.
- It does not do Arabic plurals, gendered verbs or Hijri dates. Those are
  `intl` and `flutter_localizations` work, and the demo app uses the delegates
  rather than reimplementing them.
- The tests run in the widget tester, so they prove layout direction, digit
  folding and geometry. They do not prove how a real device renders a mixed
  Arabic and Latin string.

## How to run it

```
cd modules/a11y_arabic
flutter pub get
flutter test          # 16 tests, 6 dart files in lib, 3 test files
flutter run           # the demo screen, in Arabic, on an emulator
```

The counts above are the row this module has in `PROOF.md`, which
`tool/proof.sh` generates from the code.
