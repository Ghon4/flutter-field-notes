import 'package:flutter_test/flutter_test.dart';
import 'package:lifecycle/deep_link.dart';
import 'package:lifecycle/lifecycle_coordinator.dart';

void main() {
  late LifecycleCoordinator coordinator;

  setUp(() => coordinator = LifecycleCoordinator());
  tearDown(() => coordinator.dispose());

  test(
    'a cold start link waits for the navigator and is then delivered',
    () async {
      final delivered = <String>[];
      coordinator.links.listen((link) => delivered.add(link.toString()));

      coordinator.coldStart('fieldnotes://orders/A-1');
      await Future<void>.delayed(Duration.zero);

      // Nothing was delivered into a tree that does not exist yet.
      expect(delivered, isEmpty);
      expect(coordinator.queued, hasLength(1));

      coordinator.navigatorReady();
      await Future<void>.delayed(Duration.zero);

      expect(delivered, <String>['order:A-1']);
      expect(coordinator.queued, isEmpty);
    },
  );

  test(
    'links that arrived early are delivered in the order they arrived',
    () async {
      final delivered = <String>[];
      coordinator.links.listen((link) => delivered.add(link.toString()));

      coordinator.coldStart('fieldnotes://orders/A-1');
      coordinator.notificationTapped('fieldnotes://settings');
      coordinator.navigatorReady();
      await Future<void>.delayed(Duration.zero);

      expect(delivered, <String>['order:A-1', 'settings']);
    },
  );

  test('a notification tap routes the same way a link does', () async {
    final delivered = <DeepLink>[];
    coordinator.links.listen(delivered.add);
    coordinator.navigatorReady();

    coordinator.notificationTapped('fieldnotes://orders/B-2');
    await Future<void>.delayed(Duration.zero);

    expect(delivered.single, isA<OrderLink>());
    expect((delivered.single as OrderLink).orderId, 'B-2');
  });

  test('an unknown link is still delivered, so the app can say so', () async {
    final delivered = <DeepLink>[];
    coordinator.links.listen(delivered.add);
    coordinator.navigatorReady();

    coordinator.coldStart('fieldnotes://nothing/here');
    await Future<void>.delayed(Duration.zero);

    expect(delivered.single, isA<UnknownLink>());
  });

  test('two resumes inside the debounce window are one sync', () async {
    coordinator.lifecycle(AppEvent.resumed);
    coordinator.lifecycle(AppEvent.resumed);

    expect(coordinator.syncCount, 1);
  });

  test('a resume after the window syncs again', () async {
    final quick = LifecycleCoordinator(syncDebounce: Duration.zero);
    addTearDown(quick.dispose);

    quick.lifecycle(AppEvent.resumed);
    quick.lifecycle(AppEvent.resumed);

    expect(quick.syncCount, 2);
  });

  test('a pause does not sync', () async {
    coordinator.lifecycle(AppEvent.paused);

    expect(coordinator.syncCount, 0);
  });

  test(
    'the resume is also published as an event, for whoever wants it',
    () async {
      final events = <AppEvent>[];
      coordinator.events.listen(events.add);

      coordinator.lifecycle(AppEvent.paused);
      coordinator.lifecycle(AppEvent.resumed);
      await Future<void>.delayed(Duration.zero);

      expect(events, <AppEvent>[AppEvent.paused, AppEvent.resumed]);
    },
  );
}
