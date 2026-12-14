import 'mutation.dart';

/// Where the queue lives between app launches.
///
/// The interface is this small on purpose: an outbox only needs to write the
/// whole pending list and read it back, and a store that can do that can be
/// memory, a file, or a table without the outbox knowing which.
abstract class OutboxStore {
  Future<List<Mutation>> load();

  Future<void> save(List<Mutation> pending);

  Future<List<Mutation>> loadDeadLetter();

  Future<void> saveDeadLetter(List<Mutation> deadLetter);
}

/// The store the tests use, and the one the demo app uses. It keeps every write
/// so a test can assert that the queue was persisted before anything was sent.
class MemoryOutboxStore implements OutboxStore {
  MemoryOutboxStore({
    List<Mutation> pending = const <Mutation>[],
    List<Mutation> deadLetter = const <Mutation>[],
  }) : _pending = List<Mutation>.of(pending),
       _deadLetter = List<Mutation>.of(deadLetter);

  List<Mutation> _pending;
  final List<Mutation> _deadLetter;

  /// Every pending list that was written, in order.
  final List<List<Mutation>> writes = <List<Mutation>>[];

  @override
  Future<List<Mutation>> load() async => List<Mutation>.of(_pending);

  @override
  Future<void> save(List<Mutation> pending) async {
    _pending = List<Mutation>.of(pending);
    writes.add(List<Mutation>.of(pending));
  }

  @override
  Future<List<Mutation>> loadDeadLetter() async =>
      List<Mutation>.of(_deadLetter);

  @override
  Future<void> saveDeadLetter(List<Mutation> deadLetter) async {
    _deadLetter
      ..clear()
      ..addAll(deadLetter);
  }
}
