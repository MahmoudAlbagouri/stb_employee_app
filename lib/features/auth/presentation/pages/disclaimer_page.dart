import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:stb_core/di/service_locator.dart';
import 'package:stb_core/state/submit_cubit.dart';
import 'package:stb_core/theme/stb_colors.dart';
import 'package:stb_core/theme/stb_tokens.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../../domain/auth_repository.dart';
import '../bloc/auth_bloc.dart';
import '../widgets/auth_layout.dart';

/// نفس نص الإقرار في `pages/disclaimer.vue`.
const _disclaimerText =
    'أقر بأنني مسؤول عن استخدام حسابي في نظام STB ERP، وألتزم بالمحافظة على '
    'سرية بيانات الدخول وعدم مشاركتها مع أي شخص. كما أتحمل مسؤولية جميع '
    'العمليات والبيانات التي تتم من خلال حسابي، وأوافق على أن شركة التقنية '
    'الذكية للأعمال STB غير مسؤولة عن أي استخدام ناتج عن إهمال أو إساءة '
    'استخدام أو مشاركة بيانات الدخول.';

class DisclaimerPage extends StatelessWidget {
  const DisclaimerPage({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return BlocProvider(
      create: (_) => SubmitCubit(),
      child: AuthLayout(
        title: 'الإقرار والموافقة على الشروط',
        subtitle: 'خطوة أخيرة لإتمام تفعيل حسابك في نظام STB ERP',
        child: BlocConsumer<SubmitCubit, SubmitState>(
          listener: (context, state) {
            final failure = state.failure;
            if (failure != null) context.showError(failure.message);
          },
          builder: (context, state) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(StbSpace.s4),
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: StbRadius.card,
                  border: Border.all(color: colors.border),
                ),
                child: Text(
                  _disclaimerText,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(height: 1.8),
                ),
              ),
              const SizedBox(height: StbSpace.s5),
              StbButton(
                label: 'أقر وأوافق على الشروط',
                isLoading: state.isSubmitting,
                onPressed: () => context.read<SubmitCubit>().run(
                  getIt<AuthRepository>().acceptDisclaimer,
                ),
              ),
              const SizedBox(height: StbSpace.s2),
              TextButton.icon(
                onPressed: state.isSubmitting
                    ? null
                    : () => context.read<AuthBloc>().add(
                        const AuthLogoutRequested(),
                      ),
                icon: const Icon(LucideIcons.logOut, size: 14),
                label: const Text('تسجيل الخروج'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
