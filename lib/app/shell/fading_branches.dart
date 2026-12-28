import 'package:flutter/material.dart';
import 'package:stb_core/theme/stb_tokens.dart';

/// تبديل التبويبات بتلاشٍ سريع. كل تبويب يبقى حياً بحالته وموضع تمريره، ويتوقف
/// ما فيه من حركات وهو غير ظاهر.
class FadingBranches extends StatelessWidget {
  const FadingBranches({
    required this.currentIndex,
    required this.children,
    super.key,
  });

  final int currentIndex;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      for (var i = 0; i < children.length; i++)
        AnimatedOpacity(
          opacity: i == currentIndex ? 1 : 0,
          duration: StbMotion.base,
          curve: Curves.easeOut,
          child: IgnorePointer(
            ignoring: i != currentIndex,
            child: ExcludeSemantics(
              excluding: i != currentIndex,
              child: TickerMode(enabled: i == currentIndex, child: children[i]),
            ),
          ),
        ),
    ],
  );
}
