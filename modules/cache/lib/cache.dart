import 'cache_entry.dart';
import 'disk_store.dart';

/// Where a value came from, which is the thing a screen usually needs to say
/// out loud ("showing saved data").
enum CacheSource { memory, disk, network }

/// What a read produced.
sealed class CacheRead {
  const CacheRead();
}

/// A value that is inside its TTL.
class CacheHit extends CacheRead {
  const CacheHit(this.value, this.source, {required this.age});

  final String value;
  final CacheSource source;
  final Duration age;
}

/// A value past its TTL that the network could not replace. It is still worth
/// showing: an old price with a warning beats an empty screen.
class CacheStale extends CacheRead {
  const CacheStale(this.value, {required this.age, required this.because});

  final String value;
  final Duration age;

  /// Why the refresh failed, for a log. Never shown raw.
  final String because;
}

/// Nothing usable, and the network did not answer.
class CacheMiss extends CacheRead {
  const CacheMiss(this.because);

  final String because;
}

/// Loads a value from the network.
typedef Loader = Future<String> Function();

/// Three layers, in the order a read walks them: memory, then disk with a TTL,
/// then the network. A failure at the last layer does not throw away what the
/// earlier ones have.
class Cache {
  Cache({
    required this.disk,
    this.ttl = const Duration(minutes: 5),
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final DiskStore disk;
  final Duration ttl;
  final DateTime Function() _clock;

  final Map<String, CacheEntry> _memory = <String, CacheEntry>{};
  final Map<String, Future<CacheRead>> _inFlight =
      <String, Future<CacheRead>>{};

  /// Reads [key], calling [load] only when memory and disk have nothing fresh.
  Future<CacheRead> read(String key, Loader load) {
    final existing = _inFlight[key];
    if (existing != null) {
      return existing;
    }
    final run = _read(key, load);
    _inFlight[key] = run;
    return run.whenComplete(() => _inFlight.remove(key));
  }

  Future<CacheRead> _read(String key, Loader load) async {
    final now = _clock();

    final fromMemory = _memory[key];
    if (fromMemory != null && fromMemory.isFreshAt(now)) {
      return CacheHit(
        fromMemory.value,
        CacheSource.memory,
        age: fromMemory.ageAt(now),
      );
    }

    final fromDisk = await disk.read(key);
    if (fromDisk != null && fromDisk.isFreshAt(now)) {
      // Promote: the next read in this process does not touch the disk.
      _memory[key] = fromDisk;
      return CacheHit(
        fromDisk.value,
        CacheSource.disk,
        age: fromDisk.ageAt(now),
      );
    }

    try {
      final value = await load();
      final entry = CacheEntry.write(value, ttl: ttl, now: _clock());
      _memory[key] = entry;
      await disk.write(key, entry);
      return CacheHit(value, CacheSource.network, age: Duration.zero);
    } on Exception catch (error) {
      if (fromDisk != null) {
        return CacheStale(
          fromDisk.value,
          age: fromDisk.ageAt(now),
          because: error.toString(),
        );
      }
      return CacheMiss(error.toString());
    }
  }

  /// Called when the app notices the network is back: every entry that is past
  /// its TTL gets replaced, and a failure on one does not stop the rest.
  Future<int> refreshOnReconnect(
    Future<String> Function(String key) load,
  ) async {
    var refreshed = 0;
    final now = _clock();
    for (final key in await disk.keys()) {
      final entry = await disk.read(key);
      if (entry != null && entry.isFreshAt(now)) {
        continue;
      }
      try {
        final value = await load(key);
        final fresh = CacheEntry.write(value, ttl: ttl, now: _clock());
        _memory[key] = fresh;
        await disk.write(key, fresh);
        refreshed++;
      } on Exception {
        // Leave the stale entry in place; it is still the best answer there is.
      }
    }
    return refreshed;
  }

  /// Drops the memory layer, which is what a restart does.
  void forgetMemory() => _memory.clear();
}
