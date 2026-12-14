import 'dart:isolate';

/// Isolates, for the work that would otherwise drop frames.
///
/// The failure it prevents: a 400ms JSON parse on the UI isolate, which is a
/// dropped frame at 60fps and a jank complaint nobody can reproduce.
///
/// The trap it also shows: an isolate gets a copy, so the closure may only
/// capture what can be sent. A captured `BuildContext` or a stream controller
/// throws at the boundary rather than silently copying half a graph.
Future<int> sumOffTheMainIsolate(List<int> numbers) =>
    Isolate.run(() => numbers.fold<int>(0, (a, b) => a + b));

/// The same work on the caller's isolate, for the comparison in the test.
int sumHere(List<int> numbers) => numbers.fold<int>(0, (a, b) => a + b);
