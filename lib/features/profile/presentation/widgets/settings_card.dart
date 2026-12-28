import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:stb_core/theme/stb_colors.dart';
import 'package:stb_core/theme/stb_tokens.dart';
import 'package:stb_core/theme/theme_cubit.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../../../../core/access/capabilities.dart';
import '../../../../core/device/app_lock.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';

class SettingsCard extends StatelessWidget {
  const SettingsCard({required this.showPayslips, super.key});

  final bool showPayslips;

  Future<void> _logout(BuildContext context) async {
    final bloc = context.read<AuthBloc>();
    final confirmed = await showConfirmSheet(
      context,
      title: 'تسجيل الخروج',
      message: 'هل تريد الخروج من حسابك على هذا الجهاز؟',
      confirmLabel: 'تسجيل الخروج',
      confirmVariant: StbButtonVariant.danger,
    );
    if (confirmed) bloc.add(const AuthLogoutRequested());
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isDark = context.select((ThemeCubit cubit) => cubit.isDark);
    return StbCard(
      padding: const EdgeInsets.symmetric(vertical: StbSpace.s1),
      child: Column(
        children: [
          if (showPayslips)
            _SettingsRow(
              icon: LucideIcons.receiptText,
              label: 'قسائم الراتب',
              onTap: () => context.push(AppRoutes.payslips),
            ),
          if (context.select(
            (Capabilities capabilities) => capabilities.seesCustody,
          ))
            _SettingsRow(
              icon: LucideIcons.packageCheck,
              label: 'عهدتي',
              onTap: () => context.push(AppRoutes.custody),
            ),
          if (context.select(
            (Capabilities capabilities) => capabilities.seesLetters,
          ))
            _SettingsRow(
              icon: LucideIcons.fileSignature,
              label: 'خطاباتي',
              onTap: () => context.push(AppRoutes.letters),
            ),
          if (context.select(
            (Capabilities capabilities) => capabilities.seesTalent,
          )) ...[
            _SettingsRow(
              icon: LucideIcons.star,
              label: 'تقييمات أدائي',
              onTap: () => context.push(AppRoutes.myReviews),
            ),
            _SettingsRow(
              icon: LucideIcons.graduationCap,
              label: 'دوراتي التدريبية',
              onTap: () => context.push(AppRoutes.training),
            ),
          ],
          _SettingsRow(
            icon: LucideIcons.userCog,
            label: 'تفويض الصلاحيات',
            onTap: () => context.push(AppRoutes.delegations),
          ),
          if (context.select(
            (Capabilities capabilities) => capabilities.seesNotifications,
          ))
            _SettingsRow(
              icon: LucideIcons.bellRing,
              label: 'ما يصلني من الإشعارات',
              onTap: () => context.push(AppRoutes.notificationSettings),
            ),
          _SettingsRow(
            icon: LucideIcons.keyRound,
            label: 'تغيير كلمة المرور',
            onTap: () => context.push(AppRoutes.changePassword),
          ),
          SwitchListTile(
            value: context.select((AppLockCubit cubit) => cubit.state.enabled),
            onChanged: (enabled) =>
                context.read<AppLockCubit>().setEnabled(enabled: enabled),
            secondary: Icon(
              LucideIcons.fingerprint,
              size: 20,
              color: colors.textSecondary,
            ),
            title: Text(
              'قفل التطبيق ببصمة الجوال',
              style: Theme.of(context).textTheme.labelLarge,
            ),
          ),
          SwitchListTile(
            value: isDark,
            onChanged: (_) => context.read<ThemeCubit>().toggle(),
            secondary: Icon(
              isDark ? LucideIcons.moon : LucideIcons.sun,
              size: 20,
              color: colors.textSecondary,
            ),
            title: Text(
              'الوضع الداكن',
              style: Theme.of(context).textTheme.labelLarge,
            ),
          ),
          _SettingsRow(
            icon: LucideIcons.logOut,
            label: 'تسجيل الخروج',
            color: colors.danger,
            onTap: () => _logout(context),
          ),
        ],
      ),
    );
  }
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return ListTile(
      onTap: onTap,
      leading: Icon(icon, size: 20, color: color ?? colors.textSecondary),
      title: Text(
        label,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(color: color),
      ),
      trailing: color == null
          ? Icon(LucideIcons.chevronLeft, size: 18, color: colors.textMuted)
          : null,
    );
  }
}
