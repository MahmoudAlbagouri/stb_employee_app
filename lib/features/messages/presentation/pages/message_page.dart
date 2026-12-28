import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:stb_core/di/service_locator.dart';
import 'package:stb_core/error/app_failure.dart';
import 'package:stb_core/state/submit_cubit.dart';
import 'package:stb_core/theme/stb_tokens.dart';
import 'package:stb_core/utils/validators.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../../../../core/access/capabilities.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../employees/domain/employee_ref.dart';
import '../../../files/domain/app_file.dart';
import '../../../files/presentation/cubit/attachments_cubit.dart';
import '../../../files/presentation/widgets/attachments_field.dart';
import '../../domain/message.dart';
import '../../domain/messages_repository.dart';
import '../widgets/audience_field.dart';

/// رسالة للموظفين بمرفقاتها: تصلهم في الإشعارات، وقد تطلب «تم الاطلاع».
class MessagePage extends StatelessWidget {
  const MessagePage({super.key});

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider(create: (_) => SubmitCubit()),
      BlocProvider(
        create: (_) => AttachmentsCubit(getIt(), FileCategory.message),
      ),
    ],
    child: const _MessageForm(),
  );
}

class _MessageForm extends StatefulWidget {
  const _MessageForm();

  @override
  State<_MessageForm> createState() => _MessageFormState();
}

class _MessageFormState extends State<_MessageForm> {
  final _repository = getIt<MessagesRepository>();
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _body = TextEditingController();

  late final List<AudienceKind> _kinds = _kindsOf(context.read<Capabilities>());
  late var _audience = MessageAudience(_kinds.first);
  var _severity = MessageSeverity.info;
  var _requiresAck = false;
  var _employees = const <EmployeeRef>[];
  final _options = <AudienceKind, List<AudienceOption>>{};
  MessageReach? _reach;

  /// آخر معاينة طُلبت: ردّ معاينة أقدم يصل متأخراً لا يُعرض
  int _previewSeq = 0;

  static List<AudienceKind> _kindsOf(Capabilities can) => [
    if (can.broadcasts) ...[
      AudienceKind.all,
      AudienceKind.branches,
      if (can.seesDepartments) AudienceKind.departments,
    ],
    if (can.messagesEmployees) AudienceKind.employees,
  ];

  @override
  void initState() {
    super.initState();
    _preview();
  }

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  Future<void> _setKind(AudienceKind kind) async {
    setState(() {
      _audience = MessageAudience(
        kind,
        kind == AudienceKind.employees
            ? {for (final employee in _employees) employee.id}
            : const {},
      );
      _reach = null;
    });
    final loads =
        kind == AudienceKind.branches || kind == AudienceKind.departments;
    if (loads && !_options.containsKey(kind)) {
      try {
        final options = await _repository.options(kind);
        if (mounted) setState(() => _options[kind] = options);
      } on AppFailure catch (failure) {
        if (mounted) context.showError(failure.message);
      }
    }
    await _preview();
  }

  void _toggle(String id) {
    final ids = {..._audience.ids};
    if (!ids.remove(id)) ids.add(id);
    setState(() => _audience = MessageAudience(_audience.kind, ids));
    _preview();
  }

  void _setEmployees(List<EmployeeRef> employees) {
    setState(() {
      _employees = employees;
      _audience = MessageAudience(AudienceKind.employees, {
        for (final employee in employees) employee.id,
      });
    });
    _preview();
  }

  Future<void> _preview() async {
    final seq = ++_previewSeq;
    if (!_audience.isComplete) {
      if (mounted) setState(() => _reach = null);
      return;
    }
    try {
      final reach = await _repository.preview(_audience);
      if (mounted && seq == _previewSeq) setState(() => _reach = reach);
    } on AppFailure {
      // المعاينة مساعدة فقط: الإرسال يعيد التحقق
    }
  }

  Future<void> _send() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_audience.isComplete) {
      context.showError('اختر ${_audience.kind.label} تصلها الرسالة');
      return;
    }
    final submit = context.read<SubmitCubit>();
    final attachments = context.read<AttachmentsCubit>().state.fileIds;
    final reach = _reach;
    final confirmed = await showConfirmSheet(
      context,
      title: 'إرسال الرسالة',
      message: reach == null
          ? 'تُرسل الرسالة الآن لمن اخترتهم.'
          : 'تصل الرسالة إلى ${reach.recipients} مستخدماً الآن.',
      confirmLabel: 'إرسال',
    );
    if (!confirmed) return;

    late MessageReach sent;
    await submit.run(() async {
      sent = await _repository.send(
        audience: _audience,
        title: _title.text.trim(),
        body: _body.text.trim(),
        severity: _severity,
        requiresAck: _requiresAck,
        attachmentIds: attachments,
      );
    });
    if (submit.state.status != SubmitStatus.succeeded || !mounted) return;
    context
      ..showSuccess('أُرسلت الرسالة إلى ${sent.recipients} مستخدماً')
      ..pop();
  }

  @override
  Widget build(BuildContext context) {
    final uploading = context.select(
      (AttachmentsCubit cubit) => cubit.state.isUploading,
    );
    return BlocConsumer<SubmitCubit, SubmitState>(
      listener: (context, state) {
        final failure = state.failure;
        if (failure != null) context.showError(failure.message);
      },
      builder: (context, submit) => Scaffold(
        appBar: StbPageBar(
          title: 'رسالة للموظفين',
          subtitle: 'تصلهم في الإشعارات فوراً',
          actions: [
            IconButton(
              tooltip: 'الرسائل المرسلة',
              onPressed: () => context.push(AppRoutes.sentMessages),
              icon: const Icon(LucideIcons.history, size: 20),
            ),
          ],
        ),
        body: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(StbSpace.s4),
            children: [
              AudienceField(
                kinds: _kinds,
                audience: _audience,
                options: _options[_audience.kind],
                employees: _employees,
                reach: _reach,
                onKind: _setKind,
                onToggle: _toggle,
                onEmployees: _setEmployees,
              ),
              const SizedBox(height: StbSpace.s4),
              StbTextField(
                label: 'العنوان',
                controller: _title,
                icon: LucideIcons.heading,
                validator: Validators.minLength(2, 'اكتب عنواناً للرسالة'),
              ),
              const SizedBox(height: StbSpace.s4),
              StbTextField(
                label: 'نص الرسالة',
                controller: _body,
                maxLines: 6,
                validator: Validators.minLength(2, 'اكتب نص الرسالة'),
              ),
              const SizedBox(height: StbSpace.s4),
              const AttachmentsField(label: 'المرفقات (اختيارية، حتى 5)'),
              const SizedBox(height: StbSpace.s4),
              const StbFieldLabel('الأهمية'),
              SegmentedButton<MessageSeverity>(
                segments: [
                  for (final severity in MessageSeverity.values)
                    ButtonSegment(value: severity, label: Text(severity.label)),
                ],
                selected: {_severity},
                onSelectionChanged: (s) => setState(() => _severity = s.first),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _requiresAck,
                onChanged: (value) => setState(() => _requiresAck = value),
                title: const Text('اطلب «تم الاطلاع»'),
                subtitle: const Text('يؤكد كل مستلم أنه قرأها، وتتابع من أكّد'),
              ),
              const SizedBox(height: StbSpace.s4),
              StbButton(
                label: 'إرسال',
                icon: LucideIcons.send,
                isLoading: submit.isSubmitting,
                onPressed: uploading ? null : _send,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
