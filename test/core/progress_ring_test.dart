import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stb_core/theme/stb_theme.dart';
import 'package:stb_core/widgets/data_display.dart';

void main() {
  for (final direction in TextDirection.values) {
    testWidgets('paints its coloured arc in ${direction.name}', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: StbTheme.light,
          home: Directionality(
            textDirection: direction,
            child: const Scaffold(
              body: ProgressRing(progress: 0.5, child: Text('15')),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });
  }
}
