import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:stb_core/di/service_locator.dart';
import 'package:stb_core/state/submit_cubit.dart';
import 'package:stb_core/theme/stb_tokens.dart';
import 'package:stb_core/utils/validators.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../../domain/auth_repository.dart';

/// تغيير كلمة المرور من «ملفي»: بالحالية، والجديدة مرتين. السيرفر يُبقي هذا
/// الجهاز داخلاً ويُخرج باقي الأجهزة (والويب).
class ChangePasswordPage extends StatefulWidget {
  const ChangePasswordPage({super.key});

  @override
  State<ChangePasswordPage> createState() => _ChangePasswordPageState();
}

class _ChangePasswordPageState extends State<ChangePasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _new = TextEditingController();
  final _confirm = TextEditingController();

  @override
  void dispose() {
    _current.dispose();
    _new.dispose();
    _confirm.dispose();
    super.dispose();
  }

  // حسابات قديمة أنشأها المدير بلا حد أدنى: الحالية مطلوبة فقط
  String? _validateCurrent(String? value) =>
      (value ?? '').isEmpty ? 'أدخل كلمة المرور الحالية' : null;

  String? _validateNew(String? value) =>
      Validators.newPassword(value) ??
      (value == _current.text
          ? 'هي نفس كلمة المرور الحالية — اختر غيرها'
          : null);

  String? _validateConfirm(String? value) =>
      value != _new.text ? 'لا يطابق كلمة المرور الجديدة' : null;

  void _submit(BuildContext context) {
    if (!_formKey.currentState!.validate()) return;
    context.read<SubmitCubit>().run(
      () => getIt<AuthRepository>().changePassword(
        currentPassword: _current.text,
        newPassword: _new.text,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => SubmitCubit(),
    child: Scaffold(
      appBar: const StbPageBar(
        title: 'تغيير كلمة المرور',
        subtitle: 'هذا الجهاز يبقى داخلاً، وباقي أجهزتك تخرج',
      ),
      body: BlocConsumer<SubmitCubit, SubmitState>(
        listener: (context, state) {
          final failure = state.failure;
          if (failure != null) context.showError(failure.message);
          if (state.status == SubmitStatus.succeeded) {
            context
              ..showSuccess('تم تغيير كلمة المرور')
              ..pop();
          }
        },
        builder: (context, state) => Form(
          key: _formKey,
          child: AutofillGroup(
            child: ListView(
              padding: const EdgeInsets.all(StbSpace.s4),
              children: [
                StbTextField(
                  label: 'كلمة المرور الحالية',
                  controller: _current,
                  icon: LucideIcons.lock,
                  validator: _validateCurrent,
                  autofillHints: const [AutofillHints.password],
                  textInputAction: TextInputAction.next,
                  isPassword: true,
                  isLtr: true,
                ),
                const SizedBox(height: StbSpace.s4),
                StbTextField(
                  label: 'كلمة المرور الجديدة',
                  controller: _new,
                  icon: LucideIcons.keyRound,
                  validator: _validateNew,
                  autofillHints: const [AutofillHints.newPassword],
                  textInputAction: TextInputAction.next,
                  isPassword: true,
                  isLtr: true,
                ),
                const SizedBox(height: StbSpace.s4),
                StbTextField(
                  label: 'تأكيد كلمة المرور الجديدة',
                  controller: _confirm,
                  icon: LucideIcons.keyRound,
                  validator: _validateConfirm,
                  autofillHints: const [AutofillHints.newPassword],
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _submit(context),
                  isPassword: true,
                  isLtr: true,
                ),
                const SizedBox(height: StbSpace.s5),
                StbButton(
                  label: 'حفظ كلمة المرور',
                  isLoading: state.isSubmitting,
                  onPressed: () => _submit(context),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
