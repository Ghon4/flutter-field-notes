import 'package:flutter/material.dart' hide Page;
import 'package:flutter_test/flutter_test.dart';
import 'package:lists/page.dart';
import 'package:lists/paged_list.dart';
import 'package:lists/row_probe.dart';

/// A list of the same shape as the screen, built here so the measurement is
/// about the appending rather than about the screen's chrome.
class ProbeList extends StatelessWidget {
  const ProbeList({required this.items, required this.onBuild, super.key});

  final List<String> items;
  final void Function(String label) onBuild;

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      itemCount: items.length,
      // A fixed row height, so the count of built rows is the count that fits
      // on the screen rather than whatever the font happens to be today.
      itemBuilder: (context, index) => SizedBox(
        height: 56,
        child: RowProbe(label: items[index], onBuild: onBuild),
      ),
    );
  }
}

PagedList<String> listOf(int total, int pageSize) {
  final pages = <Page<String>>[
    for (var start = 0; start < total; start += pageSize)
      Page<String>(
        items: <String>[
          for (var i = start; i < (start + pageSize).clamp(0, total); i++)
            'row $i',
        ],
        nextCursor: start + pageSize >= total ? null : '${start + pageSize}',
      ),
  ];
  return PagedList<String>(
    idOf: (item) => item,
    load: (cursor) async =>
        pages[cursor == null ? 0 : int.parse(cursor) ~/ pageSize],
  );
}

void main() {
  testWidgets('a page never builds the whole list, only what fits', (
    tester,
  ) async {
    final built = <String>[];
    final list = listOf(200, 50);
    late StateSetter setState;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setter) {
              setState = setter;
              return ProbeList(items: list.items, onBuild: built.add);
            },
          ),
        ),
      ),
    );

    await list.loadFirstPage();
    setState(() {});
    await tester.pump();

    expect(list.items, hasLength(50));
    // Fifty rows loaded, and the builder built the ones that fit on the screen.
    // This is the claim worth making: the cost is the viewport, not the page.
    expect(
      built.length,
      lessThan(20),
      reason: 'a lazy list must not build every row of a page',
    );
  });

  testWidgets('appending a page costs the same as the first page, not more', (
    tester,
  ) async {
    final built = <String>[];
    final list = listOf(200, 50);
    late StateSetter setState;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setter) {
              setState = setter;
              return ProbeList(items: list.items, onBuild: built.add);
            },
          ),
        ),
      ),
    );
    await list.loadFirstPage();
    setState(() {});
    await tester.pump();
    final firstFrameBuilds = built.length;

    built.clear();
    await list.loadMore();
    final stopwatch = Stopwatch()..start();
    setState(() {});
    await tester.pump();
    stopwatch.stop();

    expect(list.items, hasLength(100));
    // The append rebuilt the rows on screen, not the hundred in the list.
    expect(
      built.length,
      lessThan(firstFrameBuilds + 10),
      reason: 'an append must not rebuild the whole list',
    );

    // The number is printed rather than claimed. It is the widget tester's
    // frame on this machine, not a device's, and the bound is loose on purpose.
    // ignore: avoid_print
    print(
      'append: ${stopwatch.elapsedMicroseconds}us, '
      'rows built: ${built.length} of ${list.items.length}',
    );
    expect(stopwatch.elapsed, lessThan(const Duration(seconds: 2)));
  });
}
