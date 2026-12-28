import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stb_core/motion/count_up.dart';
import 'package:stb_core/motion/fade_slide_in.dart';
import 'package:stb_core/motion/pressable.dart';
import 'package:stb_core/widgets/stb_grid.dart';

Widget _app(Widget child, {bool reduceMotion = false, double textScale = 1}) =>
    MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(
          disableAnimations: reduceMotion,
          textScaler: TextScaler.linear(textScale),
        ),
        child: Scaffold(body: child),
      ),
    );

void main() {
  group('FadeSlideIn', () {
    double opacity(WidgetTester tester) =>
        tester.widget<Opacity>(find.byType(Opacity).first).opacity;

    testWidgets('starts hidden and ends fully visible', (tester) async {
      await tester.pumpWidget(_app(const FadeSlideIn(child: Text('x'))));
      expect(opacity(tester), 0);

      await tester.pumpAndSettle();
      expect(opacity(tester), 1);
    });

    testWidgets('waits for its delay', (tester) async {
      await tester.pumpWidget(
        _app(
          const FadeSlideIn(
            delay: Duration(milliseconds: 300),
            child: Text('x'),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(opacity(tester), 0);

      await tester.pumpAndSettle();
      expect(opacity(tester), 1);
    });

    testWidgets('respects the reduce-motion setting', (tester) async {
      await tester.pumpWidget(
        _app(const FadeSlideIn(child: Text('x')), reduceMotion: true),
      );
      await tester.pump();

      expect(opacity(tester), 1);
    });
  });

  test('only the first items of a list animate', () {
    expect(entrance(0, const Text('x')), isA<FadeSlideIn>());
    expect(entrance(20, const Text('x')), isA<Text>());
  });

  testWidgets('Pressable shrinks under the finger without taking the tap', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      _app(
        Center(
          child: Pressable(
            child: ElevatedButton(
              onPressed: () => taps += 1,
              child: const Text('x'),
            ),
          ),
        ),
      ),
    );

    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(ElevatedButton)),
    );
    await tester.pumpAndSettle();
    expect(
      tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale,
      0.97,
    );

    await gesture.up();
    await tester.pumpAndSettle();
    expect(tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale, 1);
    expect(taps, 1);
  });

  testWidgets('CountUp lands exactly on its value', (tester) async {
    await tester.pumpWidget(_app(const CountUp(30)));
    await tester.pumpAndSettle();

    expect(find.text('30'), findsOneWidget);
  });

  group('StbGrid', () {
    final tiles = [
      for (var i = 0; i < 5; i++)
        Container(color: Colors.blue, child: const Text('طلب استقالة طويل')),
    ];

    testWidgets('does not overflow with the largest system font', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(StbGrid(columns: 3, children: tiles), textScale: 2),
      );

      expect(tester.takeException(), isNull);
    });

    testWidgets('keeps cells aligned in an incomplete last row', (
      tester,
    ) async {
      await tester.pumpWidget(_app(StbGrid(columns: 3, children: tiles)));

      final first = tester.getSize(find.byWidget(tiles.first));
      final last = tester.getSize(find.byWidget(tiles.last));
      expect(last.width, first.width);
    });
  });
}
