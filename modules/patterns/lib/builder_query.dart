/// Builder, for a request with required and optional parts and a shape that
/// must be valid before it is sent.
///
/// Earns its place when the thing has more than three parts and some
/// combinations are invalid, so the type can refuse to build them. Does not
/// earn it for a two-field value object: a constructor is shorter and the
/// compiler already checks it.
class SearchQuery {
  SearchQuery._({
    required this.text,
    required this.limit,
    this.after,
    this.onlyInStock = false,
  });

  final String text;
  final int limit;
  final DateTime? after;
  final bool onlyInStock;

  /// The only way to make one, so an invalid query cannot exist.
  static SearchQuery build({
    required String text,
    int limit = 20,
    DateTime? after,
    bool onlyInStock = false,
  }) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError.value(
        text,
        'text',
        'a search needs something to look for',
      );
    }
    if (limit < 1 || limit > 100) {
      throw ArgumentError.value(limit, 'limit', 'between 1 and 100');
    }
    return SearchQuery._(
      text: trimmed,
      limit: limit,
      after: after,
      onlyInStock: onlyInStock,
    );
  }

  Map<String, String> toQueryParameters() => <String, String>{
    'q': text,
    'limit': '$limit',
    if (after != null) 'after': after!.toIso8601String(),
    if (onlyInStock) 'stock': 'in',
  };
}
