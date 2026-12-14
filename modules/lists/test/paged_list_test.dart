import 'package:flutter_test/flutter_test.dart';
import 'package:lists/page.dart';
import 'package:lists/paged_list.dart';

/// A server that answers from a list of pages and records the cursors it saw.
class FakeServer {
  FakeServer(this.pages);

  final List<Page<String>> pages;
  final List<String?> cursors = <String?>[];
  int calls = 0;

  Future<Page<String>> load(String? cursor) async {
    cursors.add(cursor);
    final index = cursor == null ? 0 : int.parse(cursor);
    calls++;
    return pages[index];
  }
}

void main() {
  test('the first page sets the cursor, and the next load uses it', () async {
    final server = FakeServer(<Page<String>>[
      const Page<String>(items: <String>['a', 'b'], nextCursor: '1'),
      const Page<String>(items: <String>['c'], nextCursor: null),
    ]);
    final list = PagedList<String>(load: server.load, idOf: (item) => item);

    await list.loadFirstPage();
    expect(list.items, <String>['a', 'b']);
    expect(list.atEnd, isFalse);

    final outcome = await list.loadMore();

    expect(outcome, LoadOutcome.atEnd);
    expect(list.items, <String>['a', 'b', 'c']);
    expect(list.atEnd, isTrue);
    expect(server.cursors, <String?>[null, '1']);
  });

  test('a short page is not the end: the list follows the cursor', () async {
    // Two rows out of a page size of twenty is a filtered query, not the end.
    final server = FakeServer(<Page<String>>[
      const Page<String>(items: <String>['a', 'b'], nextCursor: '1'),
      const Page<String>(items: <String>['c'], nextCursor: null),
    ]);
    final list = PagedList<String>(load: server.load, idOf: (item) => item);

    await list.loadFirstPage();
    expect(list.atEnd, isFalse);

    await list.loadMore();
    expect(list.items, <String>['a', 'b', 'c']);
  });

  test('an empty page with a cursor keeps the list going', () async {
    final server = FakeServer(<Page<String>>[
      const Page<String>(items: <String>[], nextCursor: '1'),
      const Page<String>(items: <String>['a'], nextCursor: null),
    ]);
    final list = PagedList<String>(load: server.load, idOf: (item) => item);

    await list.loadFirstPage();
    expect(list.atEnd, isFalse);
    expect(list.isEmpty, isTrue);

    await list.loadMore();
    expect(list.items, <String>['a']);
  });

  test('an item that arrives twice is kept once', () async {
    final server = FakeServer(<Page<String>>[
      const Page<String>(items: <String>['a', 'b'], nextCursor: '1'),
      const Page<String>(items: <String>['b', 'c'], nextCursor: null),
    ]);
    final list = PagedList<String>(load: server.load, idOf: (item) => item);

    await list.loadFirstPage();
    await list.loadMore();

    expect(list.items, <String>['a', 'b', 'c']);
  });

  test(
    'a failure does not move the cursor, so a retry asks for the same page',
    () async {
      var fail = true;
      final cursors = <String?>[];
      final list = PagedList<String>(
        idOf: (item) => item,
        load: (cursor) async {
          cursors.add(cursor);
          if (cursor == null) {
            return const Page<String>(items: <String>['a'], nextCursor: '1');
          }
          if (fail) {
            throw Exception('offline');
          }
          return const Page<String>(items: <String>['b'], nextCursor: null);
        },
      );

      await list.loadFirstPage();
      expect(await list.loadMore(), LoadOutcome.failed);
      expect(list.items, <String>['a']);

      fail = false;
      await list.loadMore();

      expect(cursors, <String?>[null, '1', '1']);
      expect(list.items, <String>['a', 'b']);
    },
  );

  test('two loads at the same time share one request', () async {
    final server = FakeServer(<Page<String>>[
      const Page<String>(items: <String>['a'], nextCursor: '1'),
      const Page<String>(items: <String>['b'], nextCursor: null),
    ]);
    final list = PagedList<String>(load: server.load, idOf: (item) => item);
    await list.loadFirstPage();

    final results = await Future.wait(<Future<LoadOutcome>>[
      list.loadMore(),
      list.loadMore(),
    ]);

    expect(results, hasLength(2));
    expect(server.calls, 2);
    expect(list.items, <String>['a', 'b']);
  });

  test(
    'loading more when the list has ended does not call the server',
    () async {
      final server = FakeServer(<Page<String>>[
        const Page<String>(items: <String>['a'], nextCursor: null),
      ]);
      final list = PagedList<String>(load: server.load, idOf: (item) => item);
      await list.loadFirstPage();

      final outcome = await list.loadMore();

      expect(outcome, LoadOutcome.atEnd);
      expect(server.calls, 1);
    },
  );
}
