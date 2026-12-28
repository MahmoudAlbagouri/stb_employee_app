import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:stb_core/di/service_locator.dart';
import 'package:stb_core/state/submit_cubit.dart';
import 'package:stb_core/theme/stb_tokens.dart';
import 'package:stb_core/utils/validators.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../../../../core/routing/app_routes.dart';
import '../../domain/auth_repository.dart';
import '../widgets/auth_layout.dart';

class ResetPasswordPage extends StatefulWidget {
  const ResetPasswordPage({required this.email, super.key});

  final String email;

  @override
  State<ResetPasswordPage> createState() => _ResetPasswordPageState();
}

class _ResetPasswordPageState extends State<ResetPasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final _code = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _code.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => SubmitCubit(),
    child: AuthLayout(
      title: 'تعيين كلمة مرور جديدة',
      subtitle: 'أدخل الرمز الذي وصلك على ${widget.email}',
      child: BlocConsumer<SubmitCubit, SubmitState>(
        listener: (context, state) {
          final failure = state.failure;
          if (failure != null) context.showError(failure.message);
          if (state.status == SubmitStatus.succeeded) {
            context
              ..showSuccess('تم تغيير كلمة المرور — سجّل دخولك')
              ..go(AppRoutes.login);
          }
        },
        builder: (context, state) => Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              StbTextField(
                label: 'رمز التحقق',
                controller: _code,
                icon: LucideIcons.shieldCheck,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(12),
                ],
                validator: Validators.resetCode,
                isLtr: true,
              ),
              const SizedBox(height: StbSpace.s4),
              StbTextField(
                label: 'كلمة المرور الجديدة',
                controller: _password,
                icon: LucideIcons.lock,
                validator: Validators.newPassword,
                isPassword: true,
                isLtr: true,
              ),
              const SizedBox(height: StbSpace.s5),
              StbButton(
                label: 'تغيير كلمة المرور',
                isLoading: state.isSubmitting,
                onPressed: () {
                  if (!_formKey.currentState!.validate()) return;
                  context.read<SubmitCubit>().run(
                    () => getIt<AuthRepository>().resetPassword(
                      email: widget.email,
                      code: _code.text.trim(),
                      newPassword: _password.text,
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
