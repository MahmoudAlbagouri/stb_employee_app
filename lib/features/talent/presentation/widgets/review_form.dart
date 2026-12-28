import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:stb_core/di/service_locator.dart';
import 'package:stb_core/state/submit_cubit.dart';
import 'package:stb_core/theme/stb_tokens.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../../domain/performance_review.dart';
import '../../domain/review_draft.dart';
import '../../domain/talent_repository.dart';
import '../pages/review_page.dart';
import 'review_criterion_card.dart';

/// جسم التقييم: المعايير، ونقاط القوة وما يحتاج تطويراً، وتعليق الموظف.
/// المقيّم يحفظ جزئياً ثم يسلّم مرة واحدة؛ الموظف يقرّ بالاطلاع مرة واحدة.
class ReviewForm extends StatefulWidget {
  const ReviewForm({required this.review, required this.me, super.key});

  final PerformanceReview review;

  /// ملف موظف المستخدم (`null` لمالك بلا ملف)
  final String? me;

  @override
  State<ReviewForm> createState() => _ReviewFormState();
}

class _ReviewFormState extends State<ReviewForm> {
  late ReviewDraft _draft = ReviewDraft.of(widget.review);
  late final _comments = {
    for (final criterion in widget.review.cycle.criteria)
      criterion.key: TextEditingController(
        text: widget.review.scoreOf(criterion.key)?.comment,
      ),
  };
  late final _strengths = TextEditingController(text: _draft.strengths);
  late final _improvements = TextEditingController(text: _draft.improvements);
  final _employeeComment = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    for (final controller in _comments.values) {
      controller.dispose();
    }
    _strengths.dispose();
    _improvements.dispose();
    _employeeComment.dispose();
    super.dispose();
  }

  /// المكتوب في الحقول مع الدرجات المختارة
  ReviewDraft get _current {
    var draft = _draft
        .withStrengths(_strengths.text)
        .withImprovements(_improvements.text);
    for (final MapEntry(:key, :value) in _comments.entries) {
      draft = draft.withComment(key, value.text);
    }
    return draft;
  }

  Future<void> _run(
    Future<PerformanceReview> Function(TalentRepository repo) action,
    String success,
  ) async {
    final cubit = context.read<ReviewCubit>();
    setState(() => _busy = true);
    final submit = SubmitCubit();
    await submit.run(() => action(getIt<TalentRepository>()));
    final failure = submit.state.failure;
    await submit.close();
    if (!mounted) return;
    setState(() => _busy = false);
    if (failure != null) {
      context.showError(failure.message);
      return;
    }
    context.showSuccess(success);
    await cubit.refresh();
  }

  Future<void> _save() => _run(
    (repo) => repo.saveReview(widget.review.id, _current),
    'حُفظ التقييم دون تسليم',
  );

  Future<void> _submit() async {
    final confirmed = await showConfirmSheet(
      context,
      title: 'تسليم التقييم',
      message:
          'التسليم نهائي: يصل التقييم إلى ${widget.review.employeeName} ولا '
          'يُعدَّل بعده.',
      confirmLabel: 'سلّم التقييم',
    );
    if (!confirmed || !mounted) return;
    await _run(
      (repo) => repo.submitReview(widget.review.id, _current),
      'سُلّم التقييم',
    );
  }

  Future<void> _acknowledge() => _run(
    (repo) => repo.acknowledgeReview(
      widget.review.id,
      comment: _employeeComment.text,
    ),
    'سُجّل اطلاعك على التقييم',
  );

  @override
  Widget build(BuildContext context) {
    final review = widget.review;
    final editable = review.editableBy(widget.me);
    final acknowledgeable = review.acknowledgeableBy(widget.me);
    final mine = review.employeeId == widget.me;
    final criteria = review.cycle.criteria;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final criterion in criteria) ...[
          ReviewCriterionCard(
            criterion: criterion,
            score: editable
                ? _draft.scores[criterion.key]
                : review.scoreOf(criterion.key)?.score,
            comment: review.scoreOf(criterion.key)?.comment,
            onScore: editable
                ? (score) => setState(
                    () => _draft = _draft.withScore(criterion.key, score),
                  )
                : null,
            commentController: _comments[criterion.key],
          ),
          const SizedBox(height: StbSpace.s3),
        ],
        if (editable) ...[
          _field('نقاط القوة', _strengths),
          _field('ما يحتاج تطويراً', _improvements),
        ] else ...[
          _TextCard(title: 'نقاط القوة', text: review.strengths),
          _TextCard(title: 'ما يحتاج تطويراً', text: review.improvements),
        ],
        if (review.status == ReviewStatus.acknowledged)
          _TextCard(
            title: mine ? 'تعليقك' : 'تعليق الموظف',
            text: review.employeeComment ?? 'اطّلع دون تعليق',
          ),
        if (acknowledgeable) ...[
          _field('تعليقك (اختياري)', _employeeComment),
          StbButton(
            label: 'أقرّ بالاطلاع',
            icon: LucideIcons.circleCheck,
            isLoading: _busy,
            onPressed: _busy ? null : _acknowledge,
          ),
        ],
        if (editable) ...[
          StbButton(
            label: 'تسليم التقييم',
            icon: LucideIcons.send,
            isLoading: _busy,
            onPressed: _busy || !_draft.completes(criteria) ? null : _submit,
          ),
          const SizedBox(height: StbSpace.s2),
          StbButton(
            label: 'حفظ دون تسليم',
            variant: StbButtonVariant.secondary,
            onPressed: _busy ? null : _save,
          ),
          const SizedBox(height: StbSpace.s2),
          Text(
            _draft.completes(criteria)
                ? 'التسليم نهائي: يصل التقييم للموظف ولا يُعدَّل بعده.'
                : 'قيّم كل المعايير ليتاح التسليم، ويمكنك الحفظ قبلها.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ],
    );
  }

  Widget _field(String label, TextEditingController controller) => Padding(
    padding: const EdgeInsets.only(bottom: StbSpace.s3),
    child: StbTextField(
      label: label,
      controller: controller,
      maxLines: 3,
      inputFormatters: [LengthLimitingTextInputFormatter(2000)],
    ),
  );
}

class _TextCard extends StatelessWidget {
  const _TextCard({required this.title, this.text});

  final String title;
  final String? text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: StbSpace.s3),
    child: StbCard(
      padding: const EdgeInsets.all(StbSpace.s3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: StbSpace.s1),
          Text(
            text == null || text!.isEmpty ? '—' : text!,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ],
      ),
    ),
  );
}
