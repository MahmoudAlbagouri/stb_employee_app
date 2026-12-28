import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:stb_core/di/service_locator.dart';
import 'package:stb_core/theme/stb_tokens.dart';
import 'package:stb_core/utils/validators.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../../../employees/domain/employee_ref.dart';
import '../../domain/requests_repository.dart';
import '../widgets/request_form_scaffold.dart';

/// طلب سلفة لصاحب الحساب، أو تسجيلها من الإدارة عن [employee].
class NewAdvancePage extends StatefulWidget {
  const NewAdvancePage({this.employee, super.key});

  final EmployeeRef? employee;

  @override
  State<NewAdvancePage> createState() => _NewAdvancePageState();
}

class _NewAdvancePageState extends State<NewAdvancePage> {
  final _formKey = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _reason = TextEditingController();

  // الافتراضي مثل الويب: أول الشهر القادم
  DateTime _repayment = DateTime(DateTime.now().year, DateTime.now().month + 1);

  @override
  void dispose() {
    _amount.dispose();
    _reason.dispose();
    super.dispose();
  }

  Future<void> Function()? _submit() {
    if (!_formKey.currentState!.validate()) return null;
    final reason = _reason.text.trim();
    final amount = Decimal.parse(_amount.text.trim());
    return () => getIt<RequestsRepository>().requestAdvance(
      amount: amount,
      repaymentDate: _repayment,
      reason: reason.isEmpty ? null : reason,
      employeeId: widget.employee?.id,
    );
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    return RequestFormScaffold(
      title: 'طلب سلفة',
      formKey: _formKey,
      employee: widget.employee,
      submitLabel: 'إرسال الطلب',
      successMessage: 'تم تقديم طلب السلفة',
      onSubmit: _submit,
      children: [
        StbTextField(
          label: 'المبلغ',
          controller: _amount,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp('[0-9.]')),
          ],
          validator: Validators.minAmount(1, 'أدخل مبلغاً صحيحاً'),
          isLtr: true,
        ),
        const SizedBox(height: StbSpace.s4),
        StbDateField(
          label: 'تاريخ السداد (يُخصم من راتب شهره)',
          value: _repayment,
          firstDate: now,
          lastDate: DateTime(now.year + 2, 12, 31),
          onChanged: (date) => setState(() => _repayment = date),
        ),
        const SizedBox(height: StbSpace.s4),
        StbTextField(
          label: 'السبب (اختياري)',
          controller: _reason,
          maxLines: 3,
        ),
      ],
    );
  }
}
