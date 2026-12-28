import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:stb_core/di/service_locator.dart';
import 'package:stb_core/format/arabic_plural.dart';
import 'package:stb_core/format/company_format.dart';
import 'package:stb_core/state/resource_cubit.dart';
import 'package:stb_core/state/resource_state.dart';
import 'package:stb_core/theme/stb_colors.dart';
import 'package:stb_core/theme/stb_tokens.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../../../delegations/domain/delegations_repository.dart';
import '../../../delegations/presentation/widgets/substitute_picker.dart';
import '../../../employees/domain/employee_ref.dart';
import '../../../files/domain/app_file.dart';
import '../../../files/presentation/cubit/attachments_cubit.dart';
import '../../../files/presentation/widgets/attachments_field.dart';
import '../../domain/leave_types.dart';
import '../../domain/request_decision.dart';
import '../../domain/requests_repository.dart';
import '../widgets/leave_fields.dart';
import '../widgets/request_form_scaffold.dart';
import '../widgets/time_field.dart';

/// أنواع الإجازة التي يختار منها وأرصدته منها.
class LeaveOptionsCubit extends ResourceCubit<LeaveOptions> {
  LeaveOptionsCubit(RequestsRepository repository, {String? employeeId})
    : super(() => repository.leaveOptions(employeeId: employeeId));
}

/// طلب إجازة لصاحب الحساب، أو تسجيلها من الإدارة عن [employee] (ومعها بديله).
/// النوع من أنواع الشركة، والمدة أيام أو نصف يوم أو ساعات بما يسمح به النوع.
class NewLeavePage extends StatelessWidget {
  const NewLeavePage({this.employee, super.key});

  final EmployeeRef? employee;

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider(
        create: (_) => AttachmentsCubit(getIt(), FileCategory.request),
      ),
      BlocProvider(
        create: (_) =>
            LeaveOptionsCubit(getIt(), employeeId: employee?.id)..load(),
      ),
    ],
    child: _LeaveForm(employee: employee),
  );
}

class _LeaveForm extends StatefulWidget {
  const _LeaveForm({this.employee});

  final EmployeeRef? employee;

  @override
  State<_LeaveForm> createState() => _LeaveFormState();
}

class _LeaveFormState extends State<_LeaveForm> {
  final _formKey = GlobalKey<FormState>();
  final _reason = TextEditingController();
  LeaveTypeOption? _type;
  LeaveSpan _span = LeaveSpan.full;
  DateTime? _start;
  DateTime? _end;
  TimeOfDay? _from;
  TimeOfDay? _to;
  SubstituteChoice? _substitute;
  bool _showErrors = false;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  /// أيام التقويم المطلوبة (أيام كاملة فقط)
  int? get _days {
    final start = _start;
    final end = _end;
    if (_span.isPartial || start == null || end == null) return null;
    return end.difference(start).inDays + 1;
  }

  void _pickType(LeaveTypeOption type) => setState(() {
    _type = type;
    if (!LeaveSpan.allowedBy(type).contains(_span)) _span = LeaveSpan.full;
  });

  Future<void> Function()? _submit() {
    final type = _type;
    final start = _start;
    final end = _span.isPartial ? _start : _end;
    final hours = _span == LeaveSpan.hours;
    setState(() => _showErrors = true);
    if (!_formKey.currentState!.validate() ||
        type == null ||
        start == null ||
        end == null ||
        (hours && (_from == null || _to == null))) {
      return null;
    }
    final fmt = context.fmt;
    final from = _from;
    final to = _to;
    final reason = _reason.text.trim();
    final draft = LeaveDraft(
      leaveTypeId: type.id,
      startDate: start,
      endDate: end,
      span: _span,
      fromTime: hours && from != null
          ? fmt.instantAt(start, from.hour, from.minute)
          : null,
      toTime: hours && to != null
          ? fmt.instantAt(start, to.hour, to.minute)
          : null,
      attachmentIds: context.read<AttachmentsCubit>().state.fileIds,
      reason: reason.isEmpty ? null : reason,
    );
    return () => getIt<RequestsRepository>().requestLeave(
      draft,
      employeeId: widget.employee?.id,
      substitute: _substitute,
    );
  }

  Future<void> _pickSubstitute() async {
    final start = _start;
    final end = _span.isPartial ? _start : _end;
    if (start == null || end == null) {
      context.showError('اختر تاريخي الإجازة أولاً');
      return;
    }
    final pick = await pickSubstitute(
      context,
      initial: _substitute,
      load: () => getIt<DelegationsRepository>().substitutes(
        employeeId: widget.employee!.id,
        from: start,
        to: end,
      ),
    );
    if (pick != null && mounted) setState(() => _substitute = pick.choice);
  }

  @override
  Widget build(BuildContext context) =>
      BlocConsumer<LeaveOptionsCubit, ResourceState<LeaveOptions>>(
        listenWhen: (previous, current) =>
            previous.dataOrNull == null && current.dataOrNull != null,
        listener: (context, state) {
          final initial = state.dataOrNull?.initial;
          if (_type == null && initial != null) _pickType(initial);
        },
        builder: (context, state) => RequestFormScaffold(
          title: 'طلب إجازة',
          formKey: _formKey,
          employee: widget.employee,
          submitLabel: 'إرسال الطلب',
          successMessage: 'تم إرسال طلب الإجازة',
          canSubmit:
              state.dataOrNull != null &&
              !context.select(
                (AttachmentsCubit cubit) => cubit.state.isUploading,
              ),
          onSubmit: _submit,
          children: switch (state) {
            ResourceLoading() => const [
              Padding(
                padding: EdgeInsets.all(StbSpace.s6),
                child: Center(child: CircularProgressIndicator()),
              ),
            ],
            ResourceFailed(:final failure) => [
              ErrorView(
                failure: failure,
                onRetry: context.read<LeaveOptionsCubit>().load,
              ),
            ],
            ResourceLoaded(:final data) => _fields(context, data),
          },
        ),
      );

  List<Widget> _fields(BuildContext context, LeaveOptions options) {
    final now = DateTime.now();
    final firstDate = DateTime(now.year, now.month - 1);
    final lastDate = DateTime(now.year + 1, 12, 31);
    final type = _type;
    final days = _days;
    final substitute = _substitute;
    final partial = _span.isPartial;

    return [
      LeaveTypeField(types: options.types, value: type, onChanged: _pickType),
      if (type != null) ...[
        LeaveBalanceNotice(
          type: type,
          balance: options.balanceOf(type.id),
          requestedDays: days,
        ),
        LeaveSpanField(
          type: type,
          value: _span,
          onChanged: (span) => setState(() => _span = span),
        ),
      ],
      const SizedBox(height: StbSpace.s4),
      StbDateField(
        label: partial ? 'اليوم' : 'من تاريخ',
        value: _start,
        firstDate: firstDate,
        lastDate: lastDate,
        errorText: _showErrors && _start == null ? 'اختر اليوم' : null,
        onChanged: (date) => setState(() {
          _start = date;
          final end = _end;
          if (end != null && end.isBefore(date)) _end = date;
        }),
      ),
      if (!partial) ...[
        const SizedBox(height: StbSpace.s4),
        StbDateField(
          label: 'إلى تاريخ',
          value: _end,
          firstDate: _start ?? firstDate,
          lastDate: lastDate,
          errorText: _showErrors && _end == null ? 'اختر النهاية' : null,
          onChanged: (date) => setState(() => _end = date),
        ),
      ],
      if (_span == LeaveSpan.hours) ...[
        const SizedBox(height: StbSpace.s4),
        Row(
          children: [
            Expanded(
              child: TimeField(
                label: 'من الساعة',
                value: _from,
                errorText: _showErrors && _from == null ? 'اختر' : null,
                onChanged: (time) => setState(() => _from = time),
              ),
            ),
            const SizedBox(width: StbSpace.s3),
            Expanded(
              child: TimeField(
                label: 'إلى الساعة',
                value: _to,
                errorText: _showErrors && _to == null ? 'اختر' : null,
                onChanged: (time) => setState(() => _to = time),
              ),
            ),
          ],
        ),
      ],
      if (days != null) ...[
        const SizedBox(height: StbSpace.s2),
        Text(
          'المدة: ${daysLabel(days)}',
          style: Theme.of(
            context,
          ).textTheme.labelLarge?.copyWith(color: context.colors.accent),
        ),
      ],
      const SizedBox(height: StbSpace.s4),
      StbTextField(label: 'السبب (اختياري)', controller: _reason, maxLines: 3),
      if (widget.employee != null) ...[
        const SizedBox(height: StbSpace.s4),
        const StbFieldLabel('الموظف البديل (اختياري)'),
        StbButton(
          label: substitute == null
              ? 'اختر من يقوم بعمله'
              : '${substitute.name} — ${substitute.mode.label}',
          icon: LucideIcons.userCog,
          variant: StbButtonVariant.secondary,
          onPressed: _pickSubstitute,
        ),
      ],
      const SizedBox(height: StbSpace.s4),
      AttachmentsField(
        label: type?.requiresAttachment ?? false
            ? 'المرفقات (مطلوبة، حتى 5)'
            : 'المرفقات (اختيارية، حتى 5)',
      ),
    ];
  }
}
