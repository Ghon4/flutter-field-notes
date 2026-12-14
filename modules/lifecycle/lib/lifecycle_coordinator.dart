import 'dart:async';

import 'deep_link.dart';

/// What the app should do when it comes back to the foreground.
enum AppEvent { resumed, paused }

/// Holds the three ways a route can arrive and makes them one ordered stream.
///
/// The hard part is not receiving a link, it is receiving one at the wrong
/// moment: a cold start link arrives before the navigator exists, and a
/// notification tap can arrive while a sync is already running. Both are queued
/// here rather than dropped, because a dropped deep link is a user who taps a
/// notification and lands on the home screen.
class LifecycleCoordinator {
  LifecycleCoordinator({this.syncDebounce = const Duration(seconds: 2)});

  final Duration syncDebounce;

  final StreamController<DeepLink> _links =
      StreamController<DeepLink>.broadcast();
  final StreamController<AppEvent> _events =
      StreamController<AppEvent>.broadcast();

  final List<DeepLink> _queue = <DeepLink>[];
  bool _navigatorReady = false;
  DateTime? _lastSync;
  int syncCount = 0;

  Stream<DeepLink> get links => _links.stream;

  Stream<AppEvent> get events => _events.stream;

  /// The links that arrived before anything was listening.
  List<DeepLink> get queued => List<DeepLink>.unmodifiable(_queue);

  /// The first link of a cold start. It is held until the navigator says it is
  /// ready, so it cannot be delivered into a widget tree that does not exist.
  void coldStart(String raw, {String scheme = 'fieldnotes'}) =>
      _accept(DeepLink.parse(raw, scheme: scheme));

  /// A notification the user tapped. It routes through the same path as a link,
  /// because to the user it is the same thing.
  void notificationTapped(String payload) => _accept(DeepLink.parse(payload));

  void _accept(DeepLink link) {
    if (!_navigatorReady) {
      _queue.add(link);
      return;
    }
    _links.add(link);
  }

  /// Called once the app can navigate. Anything that arrived early is delivered
  /// now, in the order it arrived.
  void navigatorReady() {
    _navigatorReady = true;
    for (final link in _queue) {
      _links.add(link);
    }
    _queue.clear();
  }

  /// A resume triggers one sync, not one per resume. Two resumes within the
  /// debounce window are the same resume as far as the network is concerned.
  void lifecycle(AppEvent event) {
    _events.add(event);
    if (event != AppEvent.resumed) {
      return;
    }
    final now = DateTime.now();
    final last = _lastSync;
    if (last != null && now.difference(last) < syncDebounce) {
      return;
    }
    _lastSync = now;
    syncCount++;
  }

  Future<void> dispose() async {
    await _links.close();
    await _events.close();
  }
}
