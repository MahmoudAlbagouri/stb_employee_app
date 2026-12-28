import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:stb_core/di/service_locator.dart';
import 'package:stb_core/format/company_format.dart';
import 'package:stb_core/state/resource_cubit.dart';
import 'package:stb_core/theme/stb_colors.dart';
import 'package:stb_core/theme/stb_tokens.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../../../../core/access/capabilities.dart';
import '../../domain/performance_review.dart';
import '../../domain/talent_repository.dart';
import '../widgets/review_form.dart';
import 'reviews_page.dart';

class ReviewCubit extends ResourceCubit<PerformanceReview> {
  ReviewCubit(TalentRepository repository, String id)
    : super(() => repository.review(id));
}

/// تقييم أداء واحد: المقيّم يملؤه ويسلّمه، والموظف يقرؤه ويقرّ بالاطلاع. ما
/// يفعله كل منهما يُعرف من التقييم نفسه (مقيّمه وصاحبه) لا من مكان فتحه.
class ReviewPage extends StatelessWidget {
  const ReviewPage({required this.id, super.key});

  final String id;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => ReviewCubit(getIt(), id)..load(),
    child: Scaffold(
      appBar: const StbPageBar(title: 'تقييم الأداء'),
      body: ResourceView<ReviewCubit, PerformanceReview>(
        builder: (context, review) {
          final me = context.read<Capabilities>().session.employeeId;
          final mine = review.employeeId == me;
          return ListView(
            padding: const EdgeInsets.all(StbSpace.s4),
            children: [
              _Header(review: review, mine: mine),
              if (review.rating != null) ...[
                const SizedBox(height: StbSpace.s3),
                _Result(review: review),
              ],
              const SizedBox(height: StbSpace.s4),
              ReviewForm(review: review, me: me),
            ],
          );
        },
      ),
    ),
  );
}

class _Header extends StatelessWidget {
  const _Header({required this.review, required this.mine});

  final PerformanceReview review;
  final bool mine;

  @override
  Widget build(BuildContext context) {
    final fmt = context.fmt;
    final textTheme = Theme.of(context).textTheme;
    final cycle = review.cycle;
    final (label, tone) = reviewBadge(review, team: !mine);
    return StbCard(
      padding: const EdgeInsets.all(StbSpace.s3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  mine ? cycle.name : review.employeeName,
                  style: textTheme.titleMedium,
                ),
              ),
              StbBadge(label: label, tone: tone),
            ],
          ),
          const SizedBox(height: StbSpace.s1),
          if (!mine)
            Text(
              [cycle.name, ?review.jobTitle].join(' · '),
              style: textTheme.bodySmall,
            ),
          Text(
            'الفترة ${fmt.day(cycle.periodStart)} — ${fmt.day(cycle.periodEnd)}',
            style: textTheme.bodySmall,
          ),
          if (mine && review.reviewerName != null)
            Text('المقيّم: ${review.reviewerName}', style: textTheme.bodySmall),
          if (review.submittedAt != null)
            Text(
              'سُلّم ${fmt.dateTime(review.submittedAt)}',
              style: textTheme.bodySmall,
            ),
        ],
      ),
    );
  }
}

/// التقدير النهائي كما حسبه السيرفر عند التسليم
class _Result extends StatelessWidget {
  const _Result({required this.review});

  final PerformanceReview review;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final overall = review.overallScore;
    return StbCard(
      gradient: colors.gradientPrimary,
      child: Column(
        children: [
          Text(
            'التقدير',
            style: textTheme.labelLarge?.copyWith(color: Colors.white70),
          ),
          Text(
            review.rating!.label,
            style: textTheme.headlineSmall?.copyWith(color: Colors.white),
          ),
          if (overall != null)
            Text(
              '${overall.toStringAsFixed(2)} من 5',
              style: textTheme.bodySmall?.copyWith(color: Colors.white70),
            ),
        ],
      ),
    );
  }
}
