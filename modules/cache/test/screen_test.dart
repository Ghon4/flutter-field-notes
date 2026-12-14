import 'package:cache/cache.dart';
import 'package:cache/disk_store.dart';
import 'package:cache/screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('the screen says where the value came from', (tester) async {
    final cache = Cache(disk: MemoryDiskStore());
    var calls = 0;
    Future<String> load() async {
      calls++;
      if (calls > 1) {
        throw Exception('offline');
      }
      return 'USD 12.40';
    }

    await tester.pumpWidget(
      MaterialApp(
        home: CacheScreen(cache: cache, load: load),
      ),
    );

    await tester.tap(find.text('Read rates'));
    await tester.pumpAndSettle();
    expect(find.text('USD 12.40 (from network)'), findsOneWidget);

    await tester.tap(find.text('Read rates'));
    await tester.pumpAndSettle();
    expect(find.text('USD 12.40 (from memory)'), findsOneWidget);
  });
}
