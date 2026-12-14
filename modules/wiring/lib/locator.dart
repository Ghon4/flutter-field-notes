/// Wiring style 2: a service locator, the shape get_it has.
///
/// What a fake costs: one registration, plus a reset between tests. Without the
/// reset the second test inherits the first test's fake, which is the failure
/// mode that makes people distrust locators.
class Locator {
  final Map<Type, Object> _entries = <Type, Object>{};
  int registrations = 0;

  void register<T extends Object>(T instance) {
    registrations++;
    _entries[T] = instance;
  }

  T get<T extends Object>() {
    final found = _entries[T];
    if (found == null) {
      throw UnregisteredDependency('$T was never registered');
    }
    return found as T;
  }

  void reset() {
    _entries.clear();
    registrations = 0;
  }
}

class UnregisteredDependency implements Exception {
  UnregisteredDependency(this.message);

  final String message;

  @override
  String toString() => 'UnregisteredDependency: $message';
}
