import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:stb_core/theme/stb_tokens.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../core/device/app_lock.dart';
import '../features/auth/presentation/bloc/auth_bloc.dart';

/// يغطي التطبيق حتى يفتحه صاحب الجوال. شاشات ما قبل الدخول لا تُقفل: لا بيانات
/// فيها، ومن نسي كلمة مروره يحتاجها.
class AppLockGate extends StatelessWidget {
  const AppLockGate({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final locked = context.select((AppLockCubit cubit) => cubit.state.locked);
    final signedIn = context.select(
      (AuthBloc bloc) => bloc.state is Authenticated,
    );
    final covered = locked && signedIn;
    return Stack(
      children: [
        // التطبيق تحته حي لكن لا يُلمس ولا يقرؤه قارئ الشاشة
        ExcludeSemantics(
          excluding: covered,
          child: AbsorbPointer(absorbing: covered, child: child),
        ),
        if (covered) const Positioned.fill(child: _LockScreen()),
      ],
    );
  }
}

class _LockScreen extends StatefulWidget {
  const _LockScreen();

  @override
  State<_LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<_LockScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _unlock());
  }

  void _unlock() {
    if (mounted) unawaited(context.read<AppLockCubit>().unlock());
  }

  @override
  Widget build(BuildContext context) => StbBackground(
    child: Material(
      type: MaterialType.transparency,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(StbSpace.s8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const StbLogo(size: 88),
              const SizedBox(height: StbSpace.s5),
              Text(
                'التطبيق مقفل',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: StbSpace.s5),
              StbButton(
                label: 'فتح',
                icon: LucideIcons.fingerprint,
                isExpanded: false,
                onPressed: _unlock,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
