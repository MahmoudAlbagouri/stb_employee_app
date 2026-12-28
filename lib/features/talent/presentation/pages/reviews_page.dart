import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:stb_core/di/service_locator.dart';
import 'package:stb_core/format/company_format.dart';
import 'package:stb_core/state/resource_cubit.dart';
import 'package:stb_core/theme/stb_tokens.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../../../../core/routing/app_routes.dart';
import '../../domain/performance_review.dart';
import '../../domain/talent_repository.dart';

class ReviewsCubit extends ResourceCubit<List<PerformanceReview>> {
  ReviewsCubit(TalentRepository repository, {required bool team})
    : super(team ? repository.teamReviews : repository.myReviews);
}

/// تقييمات الأداء: تقييماتي المسلَّمة ([team] = false)، أو تقييمات فريقي التي
/// أنا مقيّمها — ما ينتظر تقييمي أولاً.
class ReviewsPage extends StatelessWidget {
  const ReviewsPage({required this.team, super.key});

  final bool team;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => ReviewsCubit(getIt(), team: team)..load(),
    child: Scaffold(
      appBar: StbPageBar(
        title: team ? 'تقييم فريقي' : 'تقييمات أدائي',
        subtitle: team
            ? 'من أنت مديرهم المباشر في دورات التقييم'
            : 'ما سلّمه مديرك، وإقرارك بالاطلاع',
      ),
      body: ResourceView<ReviewsCubit, List<PerformanceReview>>(
        isEmpty: (reviews) => reviews.isEmpty,
        empty: EmptyView(
          title: team ? 'لا تقييمات لفريقك' : 'لا تقييمات لك بعد',
          subtitle: team
              ? 'تظهر هنا حين تُفتح دورة تقييم لمن تديرهم'
              : 'يظهر تقييمك هنا حين يسلّمه مديرك',
          icon: LucideIcons.star,
        ),
        builder: (context, reviews) {
          final sorted = team ? _pendingFirst(reviews) : reviews;
          return ListView.separated(
            padding: const EdgeInsets.all(StbSpace.s4),
            itemCount: sorted.length,
            separatorBuilder: (_, _) => const SizedBox(height: StbSpace.s3),
            itemBuilder: (context, index) =>
                entrance(index, _ReviewCard(review: sorted[index], team: team)),
          );
        },
      ),
    ),
  );

  List<PerformanceReview> _pendingFirst(List<PerformanceReview> reviews) => [
    ...reviews.where((r) => r.status == ReviewStatus.pending),
    ...reviews.where((r) => r.status != ReviewStatus.pending),
  ];
}

class _ReviewCard extends StatelessWidget {
  const _ReviewCard({required this.review, required this.team});

  final PerformanceReview review;
  final bool team;

  Future<void> _open(BuildContext context) async {
    final cubit = context.read<ReviewsCubit>();
    await context.push(AppRoutes.review(review.id));
    await cubit.refresh();
  }

  @override
  Widget build(BuildContext context) {
    final fmt = context.fmt;
    final textTheme = Theme.of(context).textTheme;
    final cycle = review.cycle;
    final (label, tone) = reviewBadge(review, team: team);
    return StbCard(
      onTap: () => _open(context),
      padding: const EdgeInsets.all(StbSpace.s3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  team ? review.employeeName : cycle.name,
                  style: textTheme.labelLarge,
                ),
              ),
              StbBadge(label: label, tone: tone),
            ],
          ),
          const SizedBox(height: StbSpace.s1),
          Text(
            [
              if (team) cycle.name,
              '${fmt.day(cycle.periodStart)} — ${fmt.day(cycle.periodEnd)}',
            ].join(' · '),
            style: textTheme.bodySmall,
          ),
          if (team &&
              review.status == ReviewStatus.pending &&
              cycle.dueOn != null)
            Text(
              'يُسلَّم قبل ${fmt.day(cycle.dueOn)}',
              style: textTheme.bodySmall,
            ),
          if (!team && review.rating != null)
            Text(
              'التقدير: ${review.rating!.label}',
              style: textTheme.bodySmall,
            ),
        ],
      ),
    );
  }
}

/// شارة التقييم بحسب من يراه: المقيّم أم الموظف نفسه.
(String, StbTone) reviewBadge(PerformanceReview review, {required bool team}) =>
    switch (review.status) {
      ReviewStatus.pending when !review.cycle.isOpen => (
        'أُغلقت الدورة',
        StbTone.neutral,
      ),
      ReviewStatus.pending => ('بانتظار تقييمك', StbTone.warning),
      ReviewStatus.submitted when team => ('سُلّم', StbTone.info),
      ReviewStatus.submitted => ('بانتظار اطلاعك', StbTone.warning),
      ReviewStatus.acknowledged when team => (
        'اطّلع عليه الموظف',
        StbTone.success,
      ),
      ReviewStatus.acknowledged => ('اطّلعت عليه', StbTone.success),
    };
