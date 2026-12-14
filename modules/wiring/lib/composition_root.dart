import 'rates.dart';

/// Wiring style 1: plain constructors, one function that builds the graph.
///
/// What a fake costs: nothing global. A test calls the same function with a
/// fake, and two tests cannot see each other's fakes because there is nowhere
/// for them to live.
RateLabel buildRateLabel({Rates? rates}) =>
    RateLabel(rates ?? const LiveRates());
