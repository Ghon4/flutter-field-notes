import 'cache_entry.dart';

/// Where entries survive a restart. The cache does not care whether this is a
/// file, shared preferences or a table; it cares that a read is cheap and a
/// write is not lost.
abstract class DiskStore {
  Future<CacheEntry?> read(String key);

  Future<void> write(String key, CacheEntry entry);

  Future<void> delete(String key);

  Future<List<String>> keys();
}

/// The store the tests use, and the one the demo app uses.
class MemoryDiskStore implements DiskStore {
  final Map<String, CacheEntry> entries = <String, CacheEntry>{};

  int writes = 0;
  int reads = 0;

  @override
  Future<CacheEntry?> read(String key) async {
    reads++;
    return entries[key];
  }

  @override
  Future<void> write(String key, CacheEntry entry) async {
    writes++;
    entries[key] = entry;
  }

  @override
  Future<void> delete(String key) async {
    entries.remove(key);
  }

  @override
  Future<List<String>> keys() async => entries.keys.toList();
}
