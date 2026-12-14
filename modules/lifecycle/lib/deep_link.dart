/// A link the app knows how to open.
///
/// Parsing is a function with a total answer: a link the app does not recognise
/// becomes [UnknownLink] rather than a thrown exception, because a link can come
/// from anywhere, including a stranger's message.
sealed class DeepLink {
  const DeepLink();

  /// Parses a URI. Accepts the app scheme, and an https link on the app's own
  /// host, because a link that arrives by message is usually https.
  static DeepLink parse(String raw, {String scheme = 'fieldnotes'}) {
    final uri = Uri.tryParse(raw);
    if (uri == null) {
      return UnknownLink(raw);
    }
    final path = uri.pathSegments.where((part) => part.isNotEmpty).toList();

    if (uri.scheme == scheme) {
      // On a custom scheme the first segment lands in the host, so
      // fieldnotes://orders/A-1 has host "orders" and one path segment.
      final segments = <String>[if (uri.host.isNotEmpty) uri.host, ...path];
      return _fromSegments(segments, raw);
    }
    if (uri.scheme == 'https' && uri.host == 'flutter-field-notes.example') {
      return _fromSegments(path, raw);
    }
    return UnknownLink(raw);
  }

  static DeepLink _fromSegments(List<String> segments, String raw) {
    if (segments.length == 2 && segments[0] == 'orders') {
      final id = segments[1];
      // An id the app cannot use is not a route, it is a bad link.
      if (id.isNotEmpty && RegExp(r'^[A-Za-z0-9-]{1,32}$').hasMatch(id)) {
        return OrderLink(id);
      }
    }
    if (segments.length == 1 && segments[0] == 'settings') {
      return const SettingsLink();
    }
    return UnknownLink(raw);
  }
}

class OrderLink extends DeepLink {
  const OrderLink(this.orderId);

  final String orderId;

  @override
  String toString() => 'order:$orderId';
}

class SettingsLink extends DeepLink {
  const SettingsLink();

  @override
  String toString() => 'settings';
}

/// A link the app does not handle. It is still delivered, so the app can say so
/// instead of doing nothing and looking broken.
class UnknownLink extends DeepLink {
  const UnknownLink(this.raw);

  final String raw;

  @override
  String toString() => 'unknown:$raw';
}
