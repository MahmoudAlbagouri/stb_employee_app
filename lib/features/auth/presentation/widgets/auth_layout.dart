import 'package:flutter/material.dart';
import 'package:stb_core/theme/stb_tokens.dart';
import 'package:stb_core/widgets/widgets.dart';

/// هيكل شاشات الدخول (`auth-card` في الويب): خلفية الهوية وكارت في الوسط.
class AuthLayout extends StatelessWidget {
  const AuthLayout({
    required this.title,
    required this.subtitle,
    required this.child,
    super.key,
  });

  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      // خطوط البيانات خلف الكارت: الحركة هنا وفي رأس الرئيسية فقط
      body: Stack(
        children: [
          const Positioned.fill(child: StbStrands()),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(StbSpace.s4),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: FadeSlideIn(
                    offset: 28,
                    child: StbCard(
                      padding: const EdgeInsets.all(StbSpace.s6),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: staggered([
                          const Center(child: StbLogo(size: 64)),
                          Padding(
                            padding: const EdgeInsets.only(top: StbSpace.s4),
                            child: Text(
                              title,
                              textAlign: TextAlign.center,
                              style: textTheme.headlineMedium,
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(
                              top: StbSpace.s1,
                              bottom: StbSpace.s6,
                            ),
                            child: Text(
                              subtitle,
                              textAlign: TextAlign.center,
                              style: textTheme.bodyMedium?.copyWith(
                                color: textTheme.bodySmall?.color,
                              ),
                            ),
                          ),
                          child,
                        ]),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
