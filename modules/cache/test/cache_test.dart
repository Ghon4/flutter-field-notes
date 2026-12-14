import 'package:cache/cache.dart';
import 'package:cache/cache_entry.dart';
import 'package:cache/disk_store.dart';
import 'package:flutter_test/flutter_test.dart';

/// A clock the test moves by hand, so a TTL is a fact rather than a race.
class TestClock {
  DateTime now = DateTime.utc(2026, 12, 14, 12);

  void advance(Duration by) => now = now.add(by);
}

void main() {
  late TestClock clock;
  late MemoryDiskStore disk;
  late int loads;

  setUp(() {
    clock = TestClock();
    disk = MemoryDiskStore();
    loads = 0;
  });

  Cache build() => Cache(disk: disk, clock: () => clock.now);

  Future<String> load() async {
    loads++;
    return 'value $loads';
  }

  test('a miss loads once and writes through to disk', () async {
    final cache = build();

    final read = await cache.read('rates', load);

    expect(read, isA<CacheHit>());
    expect((read as CacheHit).value, 'value 1');
    expect(read.source, CacheSource.network);
    expect(loads, 1);
    expect(disk.entries.containsKey('rates'), isTrue);
  });

  test('a second read comes from memory and does not load again', () async {
    final cache = build();
    await cache.read('rates', load);

    final read = await cache.read('rates', load);

    expect((read as CacheHit).source, CacheSource.memory);
    expect(loads, 1);
  });

  test('after a restart the disk answers, and is promoted to memory', () async {
    final first = build();
    await first.read('rates', load);

    final second = build();
    final read = await second.read('rates', load);

    expect((read as CacheHit).source, CacheSource.disk);
    expect(loads, 1);

    final again = await second.read('rates', load);
    expect((again as CacheHit).source, CacheSource.memory);
  });

  test('an entry past its TTL is not served as fresh', () async {
    final cache = build();
    await cache.read('rates', load);

    clock.advance(const Duration(minutes: 6));
    final read = await cache.read('rates', load);

    expect((read as CacheHit).source, CacheSource.network);
    expect(loads, 2);
  });

  test(
    'a network failure serves the stale value instead of an error',
    () async {
      final cache = build();
      await cache.read('rates', load);
      clock.advance(const Duration(minutes: 30));

      final read = await cache.read('rates', () async {
        throw Exception('offline');
      });

      expect(read, isA<CacheStale>());
      expect((read as CacheStale).value, 'value 1');
      expect(read.age.inMinutes, 30);
      expect(read.because, contains('offline'));
    },
  );

  test(
    'a network failure with nothing cached is a miss, not a crash',
    () async {
      final cache = build();

      final read = await cache.read('rates', () async {
        throw Exception('offline');
      });

      expect(read, isA<CacheMiss>());
      expect((read as CacheMiss).because, contains('offline'));
    },
  );

  test('two reads at the same time share one load', () async {
    final cache = build();

    final results = await Future.wait(<Future<CacheRead>>[
      cache.read('rates', load),
      cache.read('rates', load),
    ]);

    expect(results, hasLength(2));
    expect(loads, 1);
  });

  test(
    'a reconnect refreshes what is expired and leaves what is fresh',
    () async {
      final cache = build();
      await cache.read('fresh', load);
      await cache.read('old', load);
      clock.advance(const Duration(minutes: 6));
      await cache.read('fresh', load);

      final refreshed = await cache.refreshOnReconnect(
        (key) async => 'new $key',
      );

      expect(refreshed, 1);
      expect(disk.entries['old']?.value, 'new old');
      expect(disk.entries['fresh']?.value, 'value 3');
    },
  );

  test('a reconnect that fails leaves the stale entry in place', () async {
    final cache = build();
    await cache.read('rates', load);
    clock.advance(const Duration(minutes: 10));

    final refreshed = await cache.refreshOnReconnect((key) async {
      throw Exception('still offline');
    });

    expect(refreshed, 0);
    expect(disk.entries['rates']?.value, 'value 1');
  });

  test(
    'the expiry is stored with the value, so a restart cannot extend it',
    () async {
      final cache = build();
      await cache.read('rates', load);

      final stored = disk.entries['rates'];
      expect(stored, isNotNull);
      expect(stored!.expiresAt, clock.now.add(const Duration(minutes: 5)));
      expect(
        stored.isFreshAt(clock.now.add(const Duration(minutes: 4))),
        isTrue,
      );
      expect(
        stored.isFreshAt(clock.now.add(const Duration(minutes: 5))),
        isFalse,
      );
    },
  );

  test('an entry written by an older version still parses', () async {
    final json = <String, Object?>{
      'value': 'from disk',
      'written_at': '2026-12-14T10:00:00.000Z',
      'expires_at': '2026-12-14T10:05:00.000Z',
    };

    final entry = CacheEntry.fromJson(json);

    expect(entry.value, 'from disk');
    expect(entry.toJson()['expires_at'], json['expires_at']);
  });
}
