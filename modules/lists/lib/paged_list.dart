import 'page.dart';

/// What a load did, so a screen can decide between a spinner and a message.
enum LoadOutcome { loaded, appended, atEnd, failed }

/// The state of a cursor-paginated list, without any Flutter in it.
///
/// Three rules a hand-rolled version usually gets wrong:
///
/// 1. The list ends when the server returns no cursor, not when a page is
///    shorter than the page size. Servers return short pages for filtered
///    queries, and a client that guesses stops early and looks broken.
/// 2. Items are deduped by id. A server that shifts under the cursor will send
///    the same row twice, and the list has to survive that without a duplicate
///    key crash.
/// 3. A load in flight is shared, not repeated. Two scroll events near the
///    bottom must not fetch the same page twice.
class PagedList<T> {
  PagedList({required this.load, required this.idOf});

  final PageLoader<T> load;
  final Object Function(T item) idOf;

  final List<T> _items = <T>[];
  final Set<Object> _seen = <Object>{};
  String? _cursor;
  bool _started = false;
  bool _atEnd = false;
  Future<LoadOutcome>? _inFlight;
  int _pagesLoaded = 0;

  List<T> get items => List<T>.unmodifiable(_items);

  bool get atEnd => _atEnd;

  bool get isEmpty => _items.isEmpty;

  int get pagesLoaded => _pagesLoaded;

  Future<LoadOutcome> loadFirstPage() {
    if (_started) {
      return loadMore();
    }
    return _fetch(isFirst: true);
  }

  Future<LoadOutcome> loadMore() {
    if (_atEnd) {
      return Future<LoadOutcome>.value(LoadOutcome.atEnd);
    }
    final existing = _inFlight;
    if (existing != null) {
      return existing;
    }
    return _fetch(isFirst: false);
  }

  Future<LoadOutcome> _fetch({required bool isFirst}) {
    final run = _load(isFirst: isFirst);
    _inFlight = run;
    return run.whenComplete(() => _inFlight = null);
  }

  Future<LoadOutcome> _load({required bool isFirst}) async {
    final Page<T> page;
    try {
      page = await load(isFirst ? null : _cursor);
    } on Exception {
      // The cursor is not moved on a failure, so a retry asks for the same page
      // rather than skipping the one that failed.
      return LoadOutcome.failed;
    }

    var added = 0;
    for (final item in page.items) {
      if (_seen.add(idOf(item))) {
        _items.add(item);
        added++;
      }
    }

    _started = true;
    _pagesLoaded++;
    _cursor = page.nextCursor;
    _atEnd = page.nextCursor == null;

    if (_atEnd) {
      return LoadOutcome.atEnd;
    }
    if (isFirst) {
      return LoadOutcome.loaded;
    }
    return added == 0 ? LoadOutcome.loaded : LoadOutcome.appended;
  }
}
