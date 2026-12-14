import 'package:dart_lab/isolate_work.dart';
import 'package:dart_lab/record_parse.dart';
import 'package:dart_lab/sealed_result.dart';
import 'package:dart_lab/stream_shapes.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('isolates', () {
    test('the work produces the same answer on another isolate', () async {
      final numbers = <int>[for (var i = 0; i < 100000; i++) i];

      expect(await sumOffTheMainIsolate(numbers), sumHere(numbers));
    });
  });

  group('streams', () {
    test('a single-subscription stream refuses a second listener', () async {
      final ticker = Ticker(broadcast: false);
      ticker.stream.listen((_) {});
      await Future<void>.delayed(Duration.zero);

      expect(() => ticker.stream.listen((_) {}), throwsStateError);
      await ticker.close();
    });

    test(
      'a broadcast stream serves two listeners with the same values',
      () async {
        final ticker = Ticker(broadcast: true);
        final first = <int>[];
        final second = <int>[];
        ticker.stream.listen(first.add);
        ticker.stream.listen(second.add);

        ticker.tick(1);
        ticker.tick(2);
        await Future<void>.delayed(Duration.zero);

        expect(first, <int>[1, 2]);
        expect(second, <int>[1, 2]);
        await ticker.close();
      },
    );
  });

  group('sealed classes', () {
    test(
      'every variant has an answer, and loading remembers what was there',
      () {
        expect(describe<int>(const Ready<int>(7)), 'ready: 7');
        expect(describe<int>(const Loading<int>(null)), 'loading');
        expect(describe<int>(const Loading<int>(5)), 'loading, showing 5');
        expect(describe<int>(const Failed<int>('offline')), 'failed: offline');
      },
    );
  });

  group('records', () {
    test('a good value comes back with no error', () {
      final result = parseQuantity('42');

      expect(result.value, 42);
      expect(result.error, isNull);
    });

    test('a bad value comes back with a reason and no value', () {
      expect(parseQuantity('4x'), (value: null, error: 'not a number'));
      expect(parseQuantity(''), (value: null, error: 'nothing entered'));
      expect(parseQuantity('-1'), (value: null, error: 'cannot be negative'));
    });

    test('the record destructures in one line, which is the point', () {
      final (value: value, error: error) = parseQuantity(' 7 ');

      expect(value, 7);
      expect(error, isNull);
    });
  });
}
