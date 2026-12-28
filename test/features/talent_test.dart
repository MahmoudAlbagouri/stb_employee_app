import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stb_core/theme/stb_theme.dart';
import 'package:stb_core/widgets/widgets.dart';
import 'package:stp_employee/features/talent/data/talent_repository_impl.dart';
import 'package:stp_employee/features/talent/domain/performance_review.dart';
import 'package:stp_employee/features/talent/domain/review_draft.dart';
import 'package:stp_employee/features/talent/domain/training_enrollment.dart';
import 'package:stp_employee/features/talent/presentation/pages/reviews_page.dart';
import 'package:stp_employee/features/talent/presentation/widgets/review_form.dart';

import '../support/fake_api.dart';

/// تقييم كما يعيده `/talent/reviews/:id`
Map<String, dynamic> _review({
  String status = 'pending',
  String cycleStatus = 'open',
  List<Map<String, dynamic>> scores = const [],
  Object? overallScore,
  String? rating,
}) => {
  'id': 'r1',
  'status': status,
  'employeeId': 'e2',
  'reviewerEmployeeId': 'm1',
  'employee': {'id': 'e2', 'fullName': 'سارة', 'jobTitle': 'محاسبة'},
  'reviewer': {'id': 'm1', 'fullName': 'خالد'},
  'cycle': {
    'name': 'تقييم 2026',
    'status': cycleStatus,
    'periodStart': '2026-01-01',
    'periodEnd': '2026-12-31',
    'dueOn': '2027-01-15',
    'criteria': [
      {'key': 'c1', 'name': 'جودة العمل', 'weight': 60},
      {'key': 'c2', 'name': 'الالتزام', 'weight': 40},
    ],
  },
  'scores': scores,
  'overallScore': overallScore,
  'rating': rating,
  'strengths': null,
  'improvements': null,
};

void main() {
  group('PerformanceReview', () {
    test('reads the result the server computed, as Decimal', () {
      final review = PerformanceReview.fromJson(
        _review(
          status: 'submitted',
          overallScore: 4.3,
          rating: 'very_good',
          scores: [
            {'key': 'c1', 'score': 5, 'comment': 'ممتازة'},
            {'key': 'c2', 'score': 3},
          ],
        ),
      );
      expect(review.overallScore, Decimal.parse('4.3'));
      expect(review.rating, Rating.veryGood);
      expect(review.rating!.label, 'جيد جداً');
      expect(review.scoreOf('c1')!.label, 'ممتاز');
      expect(review.scoreOf('c2')!.comment, isNull);
      expect(review.reviewerName, 'خالد');
      expect(review.cycle.criteria.map((c) => c.weight), [60, 40]);
    });

    test('only its reviewer fills it, while pending in an open cycle', () {
      final pending = PerformanceReview.fromJson(_review());
      expect(pending.editableBy('m1'), isTrue);
      expect(pending.editableBy('e2'), isFalse, reason: 'لا يقيّم نفسه');
      expect(pending.editableBy(null), isFalse);
      expect(pending.acknowledgeableBy('e2'), isFalse);

      final closed = PerformanceReview.fromJson(_review(cycleStatus: 'closed'));
      expect(closed.editableBy('m1'), isFalse);
      expect(reviewBadge(closed, team: true).$1, 'أُغلقت الدورة');
    });

    test('the employee acknowledges a submitted review once', () {
      final submitted = PerformanceReview.fromJson(
        _review(status: 'submitted'),
      );
      expect(submitted.editableBy('m1'), isFalse);
      expect(submitted.acknowledgeableBy('e2'), isTrue);
      expect(submitted.acknowledgeableBy('m1'), isFalse);
      expect(reviewBadge(submitted, team: false).$1, 'بانتظار اطلاعك');
      expect(reviewBadge(submitted, team: true).$1, 'سُلّم');

      final done = PerformanceReview.fromJson(_review(status: 'acknowledged'));
      expect(done.acknowledgeableBy('e2'), isFalse);
    });
  });

  group('ReviewDraft', () {
    test('starts from what was saved and completes with every criterion', () {
      final review = PerformanceReview.fromJson(
        _review(
          scores: [
            {'key': 'c1', 'score': 4, 'comment': 'جيدة'},
          ],
        ),
      );
      final draft = ReviewDraft.of(review);
      expect(draft.scores, {'c1': 4});
      expect(draft.comments, {'c1': 'جيدة'});
      expect(draft.completes(review.cycle.criteria), isFalse);
      expect(draft.withScore('c2', 2).completes(review.cycle.criteria), isTrue);
    });

    test('sends trimmed text and only the chosen scores', () {
      final body = const ReviewDraft()
          .withScore('c1', 5)
          .withComment('c1', '  دقيقة  ')
          .withStrengths(' سرعة ')
          .toJson();
      expect(body, {
        'scores': [
          {'key': 'c1', 'score': 5, 'comment': 'دقيقة'},
        ],
        'strengths': 'سرعة',
        'improvements': '',
      });
    });
  });

  group('TalentRepositoryImpl', () {
    test('saving is a PATCH and submitting a POST, same body', () async {
      final adapter = FakeAdapter(
        (_) => jsonResponse(200, envelope(_review())),
      );
      final repository = TalentRepositoryImpl(fakeApi(adapter));
      final draft = const ReviewDraft().withScore('c1', 3);

      await repository.saveReview('r1', draft);
      await repository.submitReview('r1', draft);

      final [save, submit] = adapter.requests;
      expect((save.method, save.path), ('PATCH', '/talent/reviews/r1'));
      expect(
        (submit.method, submit.path),
        ('POST', '/talent/reviews/r1/submit'),
      );
      expect(save.data, draft.toJson());
      expect(submit.data, draft.toJson());
    });

    test('acknowledging without a comment sends an empty body', () async {
      final adapter = FakeAdapter(
        (_) => jsonResponse(200, envelope(_review(status: 'acknowledged'))),
      );
      await TalentRepositoryImpl(
        fakeApi(adapter),
      ).acknowledgeReview('r1', comment: '   ');

      final request = adapter.requests.single;
      expect(request.path, '/talent/reviews/me/r1/acknowledge');
      expect(request.data, <String, dynamic>{});
    });
  });

  test('an enrollment reads its course and outcome', () {
    final item = TrainingEnrollment.fromJson(const {
      'id': 't1',
      'outcome': 'no_show',
      'attendedHours': null,
      'course': {
        'title': 'السلامة المهنية',
        'mode': 'external',
        'provider': 'معهد السلامة',
        'startsOn': '2026-12-10',
        'endsOn': '2026-12-11',
        'hours': '12.0',
        'status': 'completed',
      },
    });
    expect(item.outcome, EnrollmentOutcome.noShow);
    expect(item.outcome.label, 'تغيّبت');
    expect(item.modeLabel, 'خارجية');
    expect(item.hours, Decimal.parse('12'));
    expect(item.courseCancelled, isFalse);
  });

  testWidgets('submitting is offered only once every criterion is scored', (
    tester,
  ) async {
    final review = PerformanceReview.fromJson(_review());
    await tester.pumpWidget(
      MaterialApp(
        theme: StbTheme.light,
        home: Scaffold(
          body: SingleChildScrollView(
            child: ReviewForm(review: review, me: 'm1'),
          ),
        ),
      ),
    );

    StbButton submit() => tester.widget<StbButton>(
      find.widgetWithText(StbButton, 'تسليم التقييم'),
    );
    expect(submit().onPressed, isNull);

    await tester.tap(find.widgetWithText(ChoiceChip, 'ممتاز').first);
    await tester.pump();
    expect(submit().onPressed, isNull);

    await tester.tap(find.widgetWithText(ChoiceChip, 'جيد').last);
    await tester.pump();
    expect(submit().onPressed, isNotNull);
  });

  testWidgets('the employee reads the chosen labels, not the controls', (
    tester,
  ) async {
    final review = PerformanceReview.fromJson(
      _review(
        status: 'submitted',
        rating: 'good',
        scores: [
          {'key': 'c1', 'score': 3},
          {'key': 'c2', 'score': 2},
        ],
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: StbTheme.light,
        home: Scaffold(
          body: SingleChildScrollView(
            child: ReviewForm(review: review, me: 'e2'),
          ),
        ),
      ),
    );
    expect(find.byType(ChoiceChip), findsNothing);
    expect(find.text('جيد'), findsOneWidget);
    expect(find.text('مقبول'), findsOneWidget);
    expect(find.widgetWithText(StbButton, 'أقرّ بالاطلاع'), findsOneWidget);
  });
}
