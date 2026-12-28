import 'package:flutter/material.dart';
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

class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({super.key});

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => SubmitCubit(),
    child: AuthLayout(
      title: 'نسيت كلمة المرور؟',
      subtitle: 'أدخل بريدك وسيصلك رمز من 12 رقماً',
      child: BlocConsumer<SubmitCubit, SubmitState>(
        listener: (context, state) {
          final failure = state.failure;
          if (failure != null) context.showError(failure.message);
          if (state.status == SubmitStatus.succeeded) {
            context.pushReplacement(
              AppRoutes.resetPassword,
              extra: _email.text.trim(),
            );
          }
        },
        builder: (context, state) => Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              StbTextField(
                label: 'البريد الإلكتروني',
                controller: _email,
                hint: 'example@company.com',
                icon: LucideIcons.mail,
                keyboardType: TextInputType.emailAddress,
                validator: Validators.email,
                isLtr: true,
              ),
              const SizedBox(height: StbSpace.s5),
              StbButton(
                label: 'إرسال الرمز',
                isLoading: state.isSubmitting,
                onPressed: () {
                  if (!_formKey.currentState!.validate()) return;
                  context.read<SubmitCubit>().run(
                    () => getIt<AuthRepository>().forgotPassword(
                      _email.text.trim(),
                    ),
                  );
                },
              ),
              const SizedBox(height: StbSpace.s2),
              TextButton(
                onPressed: context.pop,
                child: const Text('العودة لتسجيل الدخول'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
