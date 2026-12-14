import 'package:flutter/material.dart' hide Page;

import 'page.dart';
import 'paged_list.dart';
import 'screen.dart';

/// The demo app: a fake server with forty rows and pages of ten, so the list
/// keeps loading as it is scrolled and the status line shows each outcome.
void main() {
  final list = PagedList<String>(
    idOf: (item) => item,
    load: (cursor) async {
      final start = cursor == null ? 0 : int.parse(cursor);
      final end = (start + 10).clamp(0, 40);
      return Page<String>(
        items: <String>[for (var i = start; i < end; i++) 'Order ${i + 1}'],
        nextCursor: end >= 40 ? null : '$end',
      );
    },
  );

  runApp(MaterialApp(home: ListScreen(list: list)));
}
