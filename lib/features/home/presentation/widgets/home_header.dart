import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:stb_core/state/resource_state.dart';
import 'package:stb_core/theme/stb_colors.dart';
import 'package:stb_core/theme/stb_tokens.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../../../notifications/presentation/widgets/notification_bell.dart';
import '../../../profile/domain/employee_profile.dart';
import '../../../profile/presentation/cubit/profile_cubit.dart';

/// رأس الرئيسية: سطح الوضع الحالي بخط سفلي رفيع، وخلفه خطوط البيانات المتحركة
/// ([StbStrands] — المكان الوحيد في التطبيق مع شاشات الدخول). يبدأ من أعلى
/// الشاشة تحت شريط الحالة. (كان كحلياً ثابتاً بهالة وحلقتين تدوران.)
class HomeHeader extends StatelessWidget {
  const HomeHeader({
    required this.showBell,
    required this.bottomInset,
    super.key,
  });

  final bool showBell;

  /// مسافة أسفل الرأس، وقد يتراكب عليها الكارت الأول.
  final double bottomInset;

  String _greeting() => DateTime.now().hour < 12 ? 'صباح الخير' : 'مساء الخير';

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final top = MediaQuery.paddingOf(context).top;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surface2,
          border: Border(bottom: BorderSide(color: colors.border)),
        ),
        child: Stack(
          children: [
            // أخف وبلا الخط الأوضح، وفي النصف السفلي بعيداً عن الاسم والتحية
            const Positioned.fill(
              child: StbStrands(
                count: 3,
                strength: 0.7,
                withLead: false,
                from: 0.62,
                to: 0.95,
              ),
            ),
            Padding(
              padding: EdgeInsetsDirectional.fromSTEB(
                StbSpace.s4,
                top + StbSpace.s4,
                StbSpace.s2,
                bottomInset,
              ),
              child: _identity(textTheme, colors),
            ),
          ],
        ),
      ),
    );
  }

  Widget _identity(TextTheme textTheme, StbColors colors) {
    return BlocBuilder<ProfileCubit, ResourceState<EmployeeProfile>>(
      builder: (context, state) {
        final profile = state.dataOrNull;
        final name = profile?.displayName ?? '';
        return Row(
          children: [
            StbAvatar(name: name, imageUrl: profile?.photoUrl),
            const SizedBox(width: StbSpace.s3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _greeting(),
                    style: textTheme.bodySmall?.copyWith(
                      color: colors.textMuted,
                    ),
                  ),
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleMedium,
                  ),
                  if (profile?.jobTitle != null)
                    Text(
                      profile!.jobTitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall,
                    ),
                ],
              ),
            ),
            if (showBell) NotificationBell(color: colors.textSecondary),
          ],
        );
      },
    );
  }
}
