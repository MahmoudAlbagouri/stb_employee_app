import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:stb_core/di/service_locator.dart';
import 'package:stb_core/format/company_format.dart';
import 'package:stb_core/state/resource_cubit.dart';
import 'package:stb_core/state/resource_state.dart';
import 'package:stb_core/theme/stb_tokens.dart';
import 'package:stb_core/utils/validators.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../../../employees/domain/employee_ref.dart';
import '../../domain/request_rules.dart';
import '../../domain/requests_repository.dart';
import '../widgets/loan_limits_card.dart';
import '../widgets/request_form_scaffold.dart';

class LoanLimitsCubit extends ResourceCubit<LoanLimits> {
  LoanLimitsCubit(RequestsRepository repository, {String? employeeId})
    : super(() => repository.loanLimits(employeeId: employeeId));
}

/// طلب قرض لصاحب الحساب، أو تسجيله من الإدارة عن [employee]. سقفه وما يتسع له
/// الراتب يظهران قبل الإرسال.
class NewLoanPage extends StatelessWidget {
  const NewLoanPage({this.employee, super.key});

  final EmployeeRef? employee;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => LoanLimitsCubit(getIt(), employeeId: employee?.id)..load(),
    child: _LoanForm(employee: employee),
  );
}

class _LoanForm extends StatefulWidget {
  const _LoanForm({this.employee});

  final EmployeeRef? employee;

  @override
  State<_LoanForm> createState() => _LoanFormState();
}

class _LoanFormState extends State<_LoanForm> {
  final _formKey = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _installments = TextEditingController();
  final _reason = TextEditingController();
  DateTime _start = DateTime(DateTime.now().year, DateTime.now().month + 1);

  @override
  void initState() {
    super.initState();
    _amount.addListener(_recalculate);
    _installments.addListener(_recalculate);
  }

  void _recalculate() => setState(() {});

  @override
  void dispose() {
    _amount.dispose();
    _installments.dispose();
    _reason.dispose();
    super.dispose();
  }

  Decimal? get _amountValue => Decimal.tryParse(_amount.text.trim());

  /// معاينة فقط: القسط الفعلي يحسبه السيرفر.
  Decimal? get _monthly {
    final amount = _amountValue;
    final count = int.tryParse(_installments.text.trim());
    if (amount == null || count == null || count <= 0) return null;
    return (amount / Decimal.fromInt(count)).toDecimal(
      scaleOnInfinitePrecision: 3,
    );
  }

  Future<void> Function()? _submit() {
    if (!_formKey.currentState!.validate()) return null;
    final reason = _reason.text.trim();
    final amount = Decimal.parse(_amount.text.trim());
    final count = int.parse(_installments.text.trim());
    return () => getIt<RequestsRepository>().requestLoan(
      totalAmount: amount,
      installmentsCount: count,
      startDate: _start,
      reason: reason.isEmpty ? null : reason,
      employeeId: widget.employee?.id,
    );
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    return BlocBuilder<LoanLimitsCubit, ResourceState<LoanLimits>>(
      builder: (context, state) {
        // حدود السيرفر حين تصل؛ بدونها يتحقق السيرفر وحده
        final limits = state.dataOrNull;
        final minAmount = limits?.minAmount ?? Decimal.zero;
        final minInstallments = limits?.minInstallments ?? 1;
        return RequestFormScaffold(
          title: 'طلب قرض',
          formKey: _formKey,
          employee: widget.employee,
          submitLabel: 'إرسال الطلب',
          successMessage: 'تم تقديم طلب القرض',
          onSubmit: _submit,
          children: [
            if (limits != null) ...[
              LoanLimitsCard(limits: limits),
              const SizedBox(height: StbSpace.s4),
            ],
            StbTextField(
              label: 'مبلغ القرض',
              controller: _amount,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp('[0-9.]')),
              ],
              validator: (value) {
                final amount = Decimal.tryParse(value?.trim() ?? '');
                if (amount == null || amount <= Decimal.zero) {
                  return 'أدخل مبلغاً صحيحاً';
                }
                return amount < minAmount
                    ? 'أقل قرض في شركتك ${context.fmt.money(minAmount)}'
                    : null;
              },
              isLtr: true,
            ),
            const SizedBox(height: StbSpace.s4),
            StbTextField(
              label: 'عدد الأقساط',
              controller: _installments,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              validator: Validators.minAmount(
                minInstallments,
                'عدد الأقساط يجب أن يكون $minInstallments على الأقل',
              ),
              isLtr: true,
            ),
            LoanInstallmentHint(
              amount: _amountValue,
              monthly: _monthly,
              limits: limits,
              onSuggestion: (count) => _installments.text = '$count',
            ),
            const SizedBox(height: StbSpace.s4),
            StbDateField(
              label: 'بداية الخصم',
              value: _start,
              firstDate: now,
              lastDate: DateTime(now.year + 2, 12, 31),
              onChanged: (date) => setState(() => _start = date),
            ),
            const SizedBox(height: StbSpace.s4),
            StbTextField(
              label: 'السبب (اختياري)',
              controller: _reason,
              maxLines: 3,
            ),
          ],
        );
      },
    );
  }
}
