import 'package:flutter/material.dart';
import 'package:stb_core/di/service_locator.dart';
import 'package:stb_core/format/company_format.dart';
import 'package:stb_core/theme/stb_tokens.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../../domain/attendance_request.dart';
import '../../domain/requests_repository.dart';
import '../widgets/request_form_scaffold.dart';
import '../widgets/time_field.dart';

/// طلب حضور: تصحيح بصمة نسيتها، إذن، مأمورية، أو إضافي. يعتمده مديري في
/// الهيكل أو صاحب الصلاحية. الأوقات بتوقيت الشركة.
class NewAttendanceRequestPage extends StatefulWidget {
  const NewAttendanceRequestPage({super.key});

  @override
  State<NewAttendanceRequestPage> createState() =>
      _NewAttendanceRequestPageState();
}

class _NewAttendanceRequestPageState extends State<NewAttendanceRequestPage> {
  final _formKey = GlobalKey<FormState>();
  final _note = TextEditingController();
  final _minutes = TextEditingController(text: '60');
  AttendanceRequestType _type = AttendanceRequestType.correction;
  AttendanceReasons? _reasons;
  String? _reason;
  bool _byDays = false;
  bool _checkOut = false;
  DateTime? _day;
  DateTime? _endDay;
  TimeOfDay? _from;
  TimeOfDay? _to;
  bool _showErrors = false;

  @override
  void initState() {
    super.initState();
    getIt<RequestsRepository>().attendanceReasons().then(
      (reasons) {
        if (mounted) setState(() => _reasons = reasons);
      },
      onError: (Object _) {
        if (mounted) context.showError('تعذر تحميل الأسباب');
      },
    );
  }

  @override
  void dispose() {
    _note.dispose();
    _minutes.dispose();
    super.dispose();
  }

  bool get _hourly =>
      _type == AttendanceRequestType.permission ||
      (_type == AttendanceRequestType.mission && !_byDays);

  /// لحظة بتوقيت الشركة؛ نهاية قبل بدايتها تعني منتصف الليل التالي.
  DateTime _at(CompanyFormat fmt, DateTime day, TimeOfDay time) =>
      fmt.instantAt(day, time.hour, time.minute);

  Future<void> Function()? _submit() {
    setState(() => _showErrors = true);
    final day = _day;
    final reason = _reason;
    if (!_formKey.currentState!.validate() || day == null || reason == null) {
      return null;
    }
    final fmt = context.fmt;
    final note = _note.text.trim().isEmpty ? null : _note.text.trim();
    AttendanceRequestDraft draft;
    switch (_type) {
      case AttendanceRequestType.correction:
        if (_from == null) return null;
        draft = AttendanceRequestDraft(
          type: _type,
          reasonCode: reason,
          punchTime: _at(fmt, day, _from!),
          punchType: _checkOut ? 'check_out' : 'check_in',
          note: note,
        );
      case AttendanceRequestType.permission || AttendanceRequestType.mission
          when _hourly:
        if (_from == null || _to == null) return null;
        final from = _at(fmt, day, _from!);
        var to = _at(fmt, day, _to!);
        if (!to.isAfter(from)) to = to.add(const Duration(days: 1));
        draft = AttendanceRequestDraft(
          type: _type,
          reasonCode: reason,
          fromTime: from,
          toTime: to,
          note: note,
        );
      case AttendanceRequestType.mission:
        draft = AttendanceRequestDraft(
          type: _type,
          reasonCode: reason,
          date: day,
          endDate: _endDay,
          note: note,
        );
      case AttendanceRequestType.permission:
        return null;
      case AttendanceRequestType.overtime:
        draft = AttendanceRequestDraft(
          type: _type,
          reasonCode: reason,
          date: day,
          minutes: int.tryParse(_minutes.text.trim()),
          note: note,
        );
    }
    return () => getIt<RequestsRepository>().requestAttendance(draft);
  }

  @override
  Widget build(BuildContext context) {
    final today = context.fmt.today();
    final reasons = _reasons?[_type] ?? const <String, String>{};
    final timeMissing = _showErrors ? 'اختر الوقت' : null;

    return RequestFormScaffold(
      title: 'طلب حضور',
      formKey: _formKey,
      submitLabel: 'إرسال الطلب',
      successMessage: 'أُرسل الطلب لمديرك',
      onSubmit: _submit,
      children: [
        SegmentedButton<AttendanceRequestType>(
          showSelectedIcon: false,
          segments: [
            for (final type in AttendanceRequestType.values)
              ButtonSegment(value: type, label: Text(type.label)),
          ],
          selected: {_type},
          onSelectionChanged: (selection) => setState(() {
            _type = selection.first;
            _reason = null;
          }),
        ),
        const SizedBox(height: StbSpace.s4),
        const StbFieldLabel('السبب'),
        DropdownButtonFormField<String>(
          key: ValueKey(_type),
          initialValue: _reason,
          hint: const Text('اختر السبب'),
          items: [
            for (final entry in reasons.entries)
              DropdownMenuItem(value: entry.key, child: Text(entry.value)),
          ],
          validator: (value) => value == null ? 'اختر السبب' : null,
          onChanged: (value) => setState(() => _reason = value),
        ),
        if (_type == AttendanceRequestType.mission) ...[
          const SizedBox(height: StbSpace.s4),
          SegmentedButton<bool>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: false, label: Text('بالساعات')),
              ButtonSegment(value: true, label: Text('يوم أو أكثر')),
            ],
            selected: {_byDays},
            onSelectionChanged: (selection) =>
                setState(() => _byDays = selection.first),
          ),
        ],
        const SizedBox(height: StbSpace.s4),
        StbDateField(
          label: _type == AttendanceRequestType.mission && _byDays
              ? 'أول يوم'
              : 'اليوم',
          value: _day,
          firstDate: today.subtract(const Duration(days: 1)),
          lastDate: today.add(const Duration(days: 60)),
          errorText: _showErrors && _day == null ? 'اختر اليوم' : null,
          onChanged: (date) => setState(() => _day = date),
        ),
        if (_type == AttendanceRequestType.correction) ...[
          const SizedBox(height: StbSpace.s4),
          TimeField(
            label: 'وقت البصمة المنسية',
            value: _from,
            errorText: _from == null ? timeMissing : null,
            onChanged: (time) => setState(() => _from = time),
          ),
          const SizedBox(height: StbSpace.s3),
          SegmentedButton<bool>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: false, label: Text('حضور')),
              ButtonSegment(value: true, label: Text('انصراف')),
            ],
            selected: {_checkOut},
            onSelectionChanged: (selection) =>
                setState(() => _checkOut = selection.first),
          ),
          const SizedBox(height: StbSpace.s2),
          const Text('خلال 24 ساعة من البصمة فقط.'),
        ],
        if (_hourly) ...[
          const SizedBox(height: StbSpace.s4),
          Row(
            children: [
              Expanded(
                child: TimeField(
                  label: 'من',
                  value: _from,
                  errorText: _from == null ? timeMissing : null,
                  onChanged: (time) => setState(() => _from = time),
                ),
              ),
              const SizedBox(width: StbSpace.s3),
              Expanded(
                child: TimeField(
                  label: 'إلى',
                  value: _to,
                  errorText: _to == null ? timeMissing : null,
                  onChanged: (time) => setState(() => _to = time),
                ),
              ),
            ],
          ),
        ],
        if (_type == AttendanceRequestType.mission && _byDays) ...[
          const SizedBox(height: StbSpace.s4),
          StbDateField(
            label: 'آخر يوم (اختياري)',
            value: _endDay,
            firstDate: _day ?? today,
            lastDate: today.add(const Duration(days: 90)),
            onChanged: (date) => setState(() => _endDay = date),
          ),
        ],
        if (_type == AttendanceRequestType.overtime) ...[
          const SizedBox(height: StbSpace.s4),
          StbTextField(
            label: 'دقائق الإضافي',
            controller: _minutes,
            keyboardType: TextInputType.number,
            validator: (value) {
              final minutes = int.tryParse(value?.trim() ?? '');
              return minutes == null || minutes < 15 || minutes > 720
                  ? 'من 15 إلى 720 دقيقة'
                  : null;
            },
          ),
        ],
        const SizedBox(height: StbSpace.s4),
        StbTextField(
          label: 'ملاحظة (اختيارية)',
          controller: _note,
          maxLines: 3,
        ),
      ],
    );
  }
}
