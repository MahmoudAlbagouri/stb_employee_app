import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:stb_core/di/service_locator.dart';
import 'package:stb_core/state/submit_cubit.dart';
import 'package:stb_core/theme/stb_tokens.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../../../employees/domain/employee_ref.dart';
import 'eligibility_gate.dart';

/// هيكل نماذج الطلبات: شريط الصفحة، المهلة، التمرير، زر الإرسال، وعرض النتيجة.
/// يعود للصفحة السابقة بـ `true` عند النجاح.
class RequestFormScaffold extends StatelessWidget {
  const RequestFormScaffold({
    required this.title,
    required this.formKey,
    required this.submitLabel,
    required this.successMessage,
    required this.onSubmit,
    required this.children,
    this.employee,
    this.canSubmit = true,
    this.submitVariant = StbButtonVariant.primary,
    super.key,
  });

  final String title;
  final GlobalKey<FormState> formKey;
  final String submitLabel;
  final String successMessage;
  final StbButtonVariant submitVariant;

  /// من يُسجَّل الطلب عنه من الإدارة؛ `null` = لصاحب الحساب. مهلة ما بعد
  /// الالتحاق على طلب الموظف لنفسه وحده.
  final EmployeeRef? employee;

  /// مرفق ما زال يُرفع مثلاً
  final bool canSubmit;

  /// يعيد الطلب المُرسَل، أو `null` إن لم يجتز النموذج التحقق.
  final Future<void> Function()? Function() onSubmit;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider(create: (_) => SubmitCubit()),
      BlocProvider(
        lazy: false,
        create: (_) {
          final cubit = EligibilityCubit(getIt());
          if (employee == null) cubit.load();
          return cubit;
        },
      ),
    ],
    child: Scaffold(
      appBar: StbPageBar(
        title: title,
        subtitle: employee == null ? null : 'عن ${employee!.name}',
      ),
      body: BlocConsumer<SubmitCubit, SubmitState>(
        listener: (context, state) {
          final failure = state.failure;
          if (failure != null) context.showError(failure.message);
          if (state.status == SubmitStatus.succeeded) {
            context
              ..showSuccess(successMessage)
              ..pop(true);
          }
        },
        builder: (context, state) {
          final blocked = context.watch<EligibilityCubit>().blocks;
          return Form(
            key: formKey,
            child: ListView(
              padding: const EdgeInsets.all(StbSpace.s4),
              children: [
                const EligibilityNotice(),
                ...children,
                const SizedBox(height: StbSpace.s6),
                StbButton(
                  label: submitLabel,
                  variant: submitVariant,
                  isLoading: state.isSubmitting,
                  onPressed: blocked || !canSubmit
                      ? null
                      : () {
                          final action = onSubmit();
                          if (action != null) {
                            context.read<SubmitCubit>().run(action);
                          }
                        },
                ),
              ],
            ),
          );
        },
      ),
    ),
  );
}
