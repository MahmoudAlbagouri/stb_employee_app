import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stb_core/motion/orbit_ring.dart';
import 'package:stb_core/theme/stb_theme.dart';
import 'package:stb_core/widgets/stb_background.dart';
import 'package:stb_core/widgets/stb_badge.dart';
import 'package:stb_core/widgets/stb_identity.dart';
import 'package:stb_core/widgets/stb_strands.dart';
import 'package:stb_core/widgets/stb_tone.dart';

Widget _app(Widget child, {bool reduceMotion = false}) => MaterialApp(
  theme: StbTheme.light,
  home: MediaQuery(
    data: MediaQueryData(disableAnimations: reduceMotion),
    child: Scaffold(body: Center(child: child)),
  ),
);

/// إزاحات خطوط البيانات الآن: تتغير إن كانت تنساب
List<Matrix4> _strandOffsets(WidgetTester tester) => tester
    .widgetList<Transform>(
      find.descendant(
        of: find.byType(StbStrands),
        matching: find.byType(Transform),
      ),
    )
    .map((t) => t.transform)
    .toList();

/// الهوية بلا حركة دائمة (Design System «STB ERP»): لا شيء يطلب إطارات والشاشة
/// واقفة — إلا خطوط البيانات في الدخول ورأس الرئيسية، وتقف حين لا تُرى.
/// (كانت الخلفية والحلقات والإطار والنبض تتحرك بلا توقف: 271 إطاراً في 4 ثوانٍ.)
void main() {
  final still = <String, Widget>{
    'StbBackground': const StbBackground(child: SizedBox.expand()),
    'OrbitRing': const OrbitRing(size: 100, color: Colors.blue),
    'StbAvatar ring': const StbAvatar(name: 'سارة', ring: true),
    'StbBadge pulse': const StbBadge(
      label: 'قيد الانتظار',
      tone: StbTone.warning,
      pulse: true,
    ),
  };

  for (final MapEntry(key: name, value: widget) in still.entries) {
    testWidgets('$name stands still: no frames while the screen is idle', (
      tester,
    ) async {
      await tester.pumpWidget(_app(widget));
      await tester.pump(const Duration(seconds: 30));

      expect(tester.binding.hasScheduledFrame, isFalse);
      expect(tester.takeException(), isNull);
    });
  }

  group('StbStrands', () {
    Widget strands({bool reduceMotion = false, bool visible = true}) => _app(
      TickerMode(
        enabled: visible,
        child: const SizedBox(width: 360, height: 240, child: StbStrands()),
      ),
      reduceMotion: reduceMotion,
    );

    testWidgets('flows while visible', (tester) async {
      await tester.pumpWidget(strands());
      final before = _strandOffsets(tester);
      await tester.pump(const Duration(seconds: 2));
      expect(_strandOffsets(tester), isNot(equals(before)));
      // إزالتها تلغي مؤقتها: لا مؤقت معلق بعد الاختبار
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('stands still with reduce motion', (tester) async {
      await tester.pumpWidget(strands(reduceMotion: true));
      final before = _strandOffsets(tester);
      await tester.pump(const Duration(seconds: 2));
      expect(_strandOffsets(tester), equals(before));
      await tester.pumpAndSettle();
    });

    testWidgets('stops when its page is not visible', (tester) async {
      await tester.pumpWidget(strands(visible: false));
      final before = _strandOffsets(tester);
      await tester.pump(const Duration(seconds: 2));
      expect(_strandOffsets(tester), equals(before));
      expect(tester.binding.hasScheduledFrame, isFalse);
    });
  });

  testWidgets('avatar initials skip the Arabic article', (tester) async {
    for (final (name, initials) in [
      ('خالد العتيبي', 'خ ع'),
      ('سارة أحمد المنصور', 'س أ'),
      ('  ', 'S'),
    ]) {
      await tester.pumpWidget(_app(StbAvatar(name: name)));
      expect(find.text(initials), findsOneWidget, reason: name);
    }
  });
}
