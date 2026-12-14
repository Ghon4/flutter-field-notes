/// Strategy, as a sealed type rather than an interface and three classes.
///
/// Earns its place when the rule set changes at runtime (a promotion code, a
/// customer tier) and when every rule has to be testable on its own. Does not
/// earn it when there are two branches that will never grow: an `if` is
/// clearer, and a pattern used where it is not needed is a tax on the reader.
sealed class Discount {
  const Discount();

  /// The amount after this discount, never below zero.
  int applyTo(int cents);
}

class NoDiscount extends Discount {
  const NoDiscount();

  @override
  int applyTo(int cents) => cents;
}

class PercentOff extends Discount {
  const PercentOff(this.percent) : assert(percent >= 0 && percent <= 100);

  final int percent;

  @override
  int applyTo(int cents) => cents - (cents * percent ~/ 100);
}

class FixedOff extends Discount {
  const FixedOff(this.cents);

  final int cents;

  @override
  int applyTo(int total) => total - cents < 0 ? 0 : total - cents;
}

/// The one place that decides which rule applies, so a new rule is one entry
/// here and one class, and no call site changes.
Discount discountFor(String? code) => switch (code) {
  null || '' => const NoDiscount(),
  'TEN' => const PercentOff(10),
  'HALF' => const PercentOff(50),
  'FIVEOFF' => const FixedOff(500),
  _ => const NoDiscount(),
};
