/// What the native side said, as types the Dart side can be sure about.
///
/// A platform channel is a stringly-typed boundary: the other end can send
/// anything, including nothing, and it can be missing entirely on a platform
/// where nobody wrote it. Modelling the three outcomes as three types is what
/// stops the boundary leaking into every screen.
sealed class Reading {
  const Reading();
}

/// The native side answered.
class BatteryReading extends Reading {
  const BatteryReading(this.percent);

  /// 0 to 100.
  final int percent;

  @override
  String toString() => '$percent%';
}

/// The device has an answer and it is not a number we can use.
class BatteryUnavailable extends Reading {
  const BatteryUnavailable(this.sentence);

  final String sentence;

  @override
  String toString() => sentence;
}

/// There is no native side here: tests, desktop, web, or a build that never
/// wired the channel up.
class NotSupported extends Reading {
  const NotSupported();

  @override
  String toString() => 'This device does not report a battery level.';
}

/// The thermal state Android reports, narrowed to what the app reacts to.
enum ThermalState {
  nominal,
  fair,
  serious,
  critical,
  unknown;

  static ThermalState fromNative(Object? value) => switch (value) {
    'nominal' => ThermalState.nominal,
    'fair' => ThermalState.fair,
    'serious' => ThermalState.serious,
    'critical' => ThermalState.critical,
    _ => ThermalState.unknown,
  };

  /// The states where the app should stop doing expensive work.
  bool get isThrottled => this == serious || this == critical;
}
