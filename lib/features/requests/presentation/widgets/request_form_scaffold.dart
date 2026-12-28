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
/// يعود للصفحة السابقة بـ `true` عند النجاح، ويسأل قبل الخروج بنموذج كُتب فيه.
class RequestFormScaffold extends StatefulWidget {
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
  State<RequestFormScaffold> createState() => _RequestFormScaffoldState();
}

class _RequestFormScaffoldState extends State<RequestFormScaffold> {
  var _isDirty = false;

  Future<void> _confirmLeave() async {
    final leave = await showConfirmSheet(
      context,
      title: 'الخروج بلا إرسال؟',
      message: 'ما كتبته لم يُرسل وسيُمسح.',
      confirmLabel: 'خروج بلا إرسال',
      confirmVariant: StbButtonVariant.danger,
    );
    if (leave && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider(create: (_) => SubmitCubit()),
      BlocProvider(
        lazy: false,
        create: (_) {
          final cubit = EligibilityCubit(getIt());
          if (widget.employee == null) cubit.load();
          return cubit;
        },
      ),
    ],
    child: PopScope(
      canPop: !_isDirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmLeave();
      },
      child: Scaffold(
        appBar: StbPageBar(
          title: widget.title,
          subtitle: widget.employee == null
              ? null
              : 'عن ${widget.employee!.name}',
        ),
        body: BlocConsumer<SubmitCubit, SubmitState>(
          listener: (context, state) {
            final failure = state.failure;
            if (failure != null) context.showError(failure.message);
            if (state.status == SubmitStatus.succeeded) {
              context
                ..showSuccess(widget.successMessage)
                ..pop(true);
            }
          },
          builder: (context, state) {
            final blocked = context.watch<EligibilityCubit>().blocks;
            return Form(
              key: widget.formKey,
              onChanged: () {
                if (!_isDirty) setState(() => _isDirty = true);
              },
              child: ListView(
                padding: const EdgeInsets.all(StbSpace.s4),
                children: [
                  const EligibilityNotice(),
                  ...widget.children,
                  const SizedBox(height: StbSpace.s6),
                  StbButton(
                    label: widget.submitLabel,
                    variant: widget.submitVariant,
                    isLoading: state.isSubmitting,
                    onPressed: blocked || !widget.canSubmit
                        ? null
                        : () {
                            final action = widget.onSubmit();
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
    ),
  );
}
