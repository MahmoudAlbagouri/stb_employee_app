import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:stb_core/di/service_locator.dart';
import 'package:stb_core/error/app_failure.dart';
import 'package:stb_core/state/resource_cubit.dart';
import 'package:stb_core/theme/stb_colors.dart';
import 'package:stb_core/theme/stb_tokens.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../../../../core/access/capabilities.dart';
import '../../domain/app_user.dart';

class UsersCubit extends ResourceCubit<List<AppUser>> {
  UsersCubit(this._repository) : super(_repository.users);

  final UsersRepository _repository;

  /// يعيد الخطأ إن فشل، ليعرضه صاحب المفتاح.
  Future<AppFailure?> setStatus(AppUser user, AccountStatus status) async {
    try {
      await _repository.setStatus(user.id, status);
    } on Object catch (error) {
      return toFailure(error);
    }
    final users = state.dataOrNull;
    if (users != null) {
      replace([
        for (final other in users)
          other.id == user.id ? other.withStatus(status) : other,
      ]);
    }
    return null;
  }
}

/// حسابات الدخول: إيقاف حساب يسري فوراً، من الجوال لحظة الحاجة.
class UsersPage extends StatelessWidget {
  const UsersPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => UsersCubit(getIt())..load(),
    child: Scaffold(
      appBar: const StbPageBar(
        title: 'المستخدمون',
        subtitle: 'إيقاف حساب أو إعادة تفعيله',
      ),
      body: ResourceView<UsersCubit, List<AppUser>>(
        isEmpty: (users) => users.isEmpty,
        empty: const EmptyView(title: 'لا مستخدمين', icon: LucideIcons.users),
        builder: (context, users) => ListView.separated(
          padding: const EdgeInsets.all(StbSpace.s4),
          itemCount: users.length,
          separatorBuilder: (_, _) => const SizedBox(height: StbSpace.s2),
          itemBuilder: (context, index) =>
              entrance(index, _UserTile(user: users[index])),
        ),
      ),
    ),
  );
}

class _UserTile extends StatefulWidget {
  const _UserTile({required this.user});

  final AppUser user;

  @override
  State<_UserTile> createState() => _UserTileState();
}

class _UserTileState extends State<_UserTile> {
  bool _busy = false;

  Future<void> _toggle(bool activate) async {
    final user = widget.user;
    final cubit = context.read<UsersCubit>();
    final confirmed = await showConfirmSheet(
      context,
      title: activate
          ? 'إعادة تفعيل ${user.username}'
          : 'إيقاف ${user.username}',
      message: activate
          ? 'يستطيع الدخول من جديد بكلمة مروره.'
          : 'يخرج من التطبيق ولوحة التحكم خلال دقائق، ولا يدخل حتى تعيد تفعيله.',
      confirmLabel: activate ? 'إعادة التفعيل' : 'إيقاف الحساب',
      confirmVariant: activate
          ? StbButtonVariant.primary
          : StbButtonVariant.danger,
    );
    if (!confirmed || !mounted) return;

    setState(() => _busy = true);
    final failure = await cubit.setStatus(
      user,
      activate ? AccountStatus.active : AccountStatus.inactive,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (failure != null) {
      context.showError(failure.message);
    } else {
      context.showSuccess(activate ? 'أُعيد تفعيل الحساب' : 'أُوقف الحساب');
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.user;
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final isSelf = context.select(
      (Capabilities capabilities) => capabilities.session.userId == user.id,
    );
    final details = [
      ?(user.isCompanyAdmin ? 'مدير الشركة' : user.roleName),
      if (user.branches.isNotEmpty) user.branches.join('، '),
    ].join(' · ');

    return StbCard(
      padding: const EdgeInsets.all(StbSpace.s3),
      child: Row(
        children: [
          Opacity(
            opacity: user.isActive ? 1 : 0.45,
            child: StbAvatar(name: user.username, size: 40),
          ),
          const SizedBox(width: StbSpace.s3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(user.username, style: textTheme.labelLarge),
                Text(
                  user.email,
                  textDirection: TextDirection.ltr,
                  style: textTheme.bodySmall,
                ),
                if (details.isNotEmpty)
                  Text(
                    details,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.labelSmall,
                  ),
              ],
            ),
          ),
          if (_busy)
            const SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          else
            Column(
              children: [
                Switch(
                  value: user.isActive,
                  activeTrackColor: colors.success,
                  // لا يوقف أحد حسابه بنفسه (والسيرفر يرفضه)
                  onChanged: isSelf ? null : _toggle,
                ),
                Text(
                  isSelf ? 'حسابك' : user.status.label,
                  style: textTheme.labelSmall?.copyWith(
                    color: user.isActive ? colors.success : colors.danger,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
