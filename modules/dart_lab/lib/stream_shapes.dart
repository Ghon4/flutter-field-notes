import 'dart:async';

/// Streams: one listener or many, and the error you get for guessing wrong.
///
/// The failure it prevents: a single-subscription controller handed to two
/// widgets, which throws `Bad state: Stream has already been listened to` in
/// production and nowhere in development.
class Ticker {
  Ticker({required this.broadcast})
    : _controller = broadcast
          ? StreamController<int>.broadcast()
          : StreamController<int>();

  final bool broadcast;

  /// One controller, created as the shape it needs to be. A second, unused
  /// controller would have to be closed too, and a single-subscription
  /// controller that was never listened to never finishes closing.
  final StreamController<int> _controller;

  Stream<int> get stream => _controller.stream;

  void tick(int value) => _controller.add(value);

  Future<void> close() => _controller.close();
}
