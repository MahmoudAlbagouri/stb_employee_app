import 'package:flutter/material.dart';
import 'package:stb_core/di/service_locator.dart';
import 'package:stb_core/theme/stb_tokens.dart';
import 'package:stb_core/utils/validators.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../../domain/requests_repository.dart';
import '../widgets/request_form_scaffold.dart';

class NewResignationPage extends StatefulWidget {
  const NewResignationPage({super.key});

  @override
  State<NewResignationPage> createState() => _NewResignationPageState();
}

class _NewResignationPageState extends State<NewResignationPage> {
  final _formKey = GlobalKey<FormState>();
  final _reason = TextEditingController();
  DateTime? _lastDay;
  bool _showDateError = false;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> Function()? _submit() {
    final lastDay = _lastDay;
    setState(() => _showDateError = true);
    if (!_formKey.currentState!.validate() || lastDay == null) return null;
    return () => getIt<RequestsRepository>().submitResignation(
      lastWorkingDay: lastDay,
      reason: _reason.text.trim(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    return RequestFormScaffold(
      title: 'طلب استقالة',
      formKey: _formKey,
      submitLabel: 'تقديم الطلب',
      successMessage: 'تم تقديم طلب الاستقالة',
      submitVariant: StbButtonVariant.danger,
      onSubmit: _submit,
      children: [
        StbDateField(
          label: 'آخر يوم عمل',
          value: _lastDay,
          firstDate: now,
          lastDate: DateTime(now.year + 2, 12, 31),
          errorText: _showDateError && _lastDay == null
              ? 'اختر آخر يوم عمل'
              : null,
          onChanged: (date) => setState(() => _lastDay = date),
        ),
        const SizedBox(height: StbSpace.s4),
        StbTextField(
          label: 'السبب',
          controller: _reason,
          maxLines: 4,
          validator: Validators.minLength(
            10,
            'سبب الاستقالة يجب أن يكون مفصلاً (10 أحرف على الأقل)',
          ),
        ),
      ],
    );
  }
}
