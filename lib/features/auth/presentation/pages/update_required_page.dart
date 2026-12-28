import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:stb_core/theme/stb_colors.dart';
import 'package:stb_core/widgets/widgets.dart';

/// إصدار أقدم مما يقبله السيرفر: يمنع طلبات قد يرفضها أو يسيء فهمها.
class UpdateRequiredPage extends StatelessWidget {
  const UpdateRequiredPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    body: StbBackground(
      child: MessageView(
        icon: LucideIcons.circleArrowUp,
        title: 'يلزم تحديث التطبيق',
        subtitle: 'حدّث STB من المتجر للمتابعة.',
        color: context.colors.accent,
      ),
    ),
  );
}
