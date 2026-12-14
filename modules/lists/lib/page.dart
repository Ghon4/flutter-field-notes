/// One page of results from a cursor-paginated endpoint.
class Page<T> {
  const Page({required this.items, required this.nextCursor});

  final List<T> items;

  /// Null when the server says there is nothing after this page. An empty page
  /// with a cursor is not the same thing, and a list that treats it as the end
  /// stops early on a filtered query.
  final String? nextCursor;

  bool get isLast => nextCursor == null;
}

/// What the loader is asked for. The cursor is opaque on purpose: the client
/// never builds one, it only echoes what the server sent.
typedef PageLoader<T> = Future<Page<T>> Function(String? cursor);
