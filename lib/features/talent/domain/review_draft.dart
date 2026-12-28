import 'package:equatable/equatable.dart';
import 'package:stb_core/utils/json.dart';

import 'performance_review.dart';

/// ما يرسله المقيّم للحفظ أو التسليم: درجة كل معيار اختاره (الحفظ يقبل
/// الجزئي)، وملاحظاته، ونقاط القوة وما يحتاج تطويراً.
class ReviewDraft extends Equatable {
  const ReviewDraft({
    this.scores = const {},
    this.comments = const {},
    this.strengths = '',
    this.improvements = '',
  });

  /// يبدأ مما حُفظ من قبل
  factory ReviewDraft.of(PerformanceReview review) => ReviewDraft(
    scores: {for (final score in review.scores) score.key: score.score},
    comments: {
      for (final score in review.scores)
        if (score.comment != null) score.key: score.comment!,
    },
    strengths: review.strengths ?? '',
    improvements: review.improvements ?? '',
  );

  final Map<String, int> scores;
  final Map<String, String> comments;
  final String strengths;
  final String improvements;

  /// كل المعايير مقيّمة: شرط التسليم (والسيرفر يعيد التحقق)
  bool completes(List<ReviewCriterion> criteria) =>
      criteria.every((criterion) => scores.containsKey(criterion.key));

  ReviewDraft withScore(String key, int score) =>
      _copy(scores: {...scores, key: score});

  ReviewDraft withComment(String key, String comment) =>
      _copy(comments: {...comments, key: comment});

  ReviewDraft withStrengths(String value) => _copy(strengths: value);

  ReviewDraft withImprovements(String value) => _copy(improvements: value);

  JsonMap toJson() => {
    'scores': [
      for (final MapEntry(:key, :value) in scores.entries)
        {'key': key, 'score': value, 'comment': comments[key]?.trim() ?? ''},
    ],
    'strengths': strengths.trim(),
    'improvements': improvements.trim(),
  };

  ReviewDraft _copy({
    Map<String, int>? scores,
    Map<String, String>? comments,
    String? strengths,
    String? improvements,
  }) => ReviewDraft(
    scores: scores ?? this.scores,
    comments: comments ?? this.comments,
    strengths: strengths ?? this.strengths,
    improvements: improvements ?? this.improvements,
  );

  @override
  List<Object?> get props => [scores, comments, strengths, improvements];
}
