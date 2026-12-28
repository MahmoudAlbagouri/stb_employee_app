import 'package:flutter/material.dart';
import 'package:stb_core/theme/stb_colors.dart';
import 'package:stb_core/theme/stb_tokens.dart';
import 'package:stb_core/widgets/widgets.dart';

class SplashPage extends StatelessWidget {
  const SplashPage({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.8, end: 1),
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : StbMotion.count,
              curve: StbMotion.overshoot,
              builder: (_, scale, child) =>
                  Transform.scale(scale: scale, child: child),
              // الشعار في مدارين يدوران عكس بعضهما
              child: OrbitRing(
                size: 220,
                color: colors.accentGlow,
                period: const Duration(seconds: 10),
                child: OrbitRing(
                  size: 172,
                  color: colors.accent,
                  period: const Duration(seconds: 7),
                  reverse: true,
                  dotSize: 5,
                  child: const StbLogo(size: 128),
                ),
              ),
            ),
            const SizedBox(height: StbSpace.s6),
            FadeSlideIn(
              delay: StbMotion.base,
              child: SizedBox.square(
                dimension: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: colors.accent,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
