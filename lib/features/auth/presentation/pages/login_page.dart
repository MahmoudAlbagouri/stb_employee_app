import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:stb_core/di/service_locator.dart';
import 'package:stb_core/state/submit_cubit.dart';
import 'package:stb_core/theme/stb_colors.dart';
import 'package:stb_core/theme/stb_tokens.dart';
import 'package:stb_core/utils/validators.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../../../../core/routing/app_routes.dart';
import '../../domain/auth_repository.dart';
import '../widgets/auth_layout.dart';

class LoginPage extends StatelessWidget {
  const LoginPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => SubmitCubit(),
    child: const AuthLayout(
      title: 'مرحباً بك',
      subtitle: 'سجّل دخولك إلى نظام STB ERP',
      child: _LoginForm(),
    ),
  );
}

class _LoginForm extends StatefulWidget {
  const _LoginForm();

  @override
  State<_LoginForm> createState() => _LoginFormState();
}

class _LoginFormState extends State<_LoginForm> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    // الدخول الناجح يغيّر الجلسة، والموجّه ينقل المستخدم وحده
    context.read<SubmitCubit>().run(
      () => getIt<AuthRepository>().login(
        email: _email.text.trim(),
        password: _password.text,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<SubmitCubit, SubmitState>(
      listener: (context, state) {
        final failure = state.failure;
        if (failure != null) context.showError(failure.message);
      },
      builder: (context, state) => Form(
        key: _formKey,
        child: AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              StbTextField(
                label: 'البريد الإلكتروني',
                controller: _email,
                hint: 'example@company.com',
                icon: LucideIcons.mail,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.email],
                validator: Validators.email,
                isLtr: true,
              ),
              const SizedBox(height: StbSpace.s4),
              StbTextField(
                label: 'كلمة المرور',
                controller: _password,
                hint: '••••••••',
                icon: LucideIcons.lock,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.password],
                validator: Validators.password,
                onFieldSubmitted: (_) => _submit(),
                isPassword: true,
                isLtr: true,
              ),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton(
                  onPressed: () => context.push(AppRoutes.forgotPassword),
                  child: Text(
                    'نسيت كلمة المرور؟',
                    style: TextStyle(color: context.colors.accent),
                  ),
                ),
              ),
              const SizedBox(height: StbSpace.s2),
              StbButton(
                label: 'تسجيل الدخول',
                isLoading: state.isSubmitting,
                shine: true,
                onPressed: _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
