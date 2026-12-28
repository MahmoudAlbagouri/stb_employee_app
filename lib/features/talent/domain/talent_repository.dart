import 'performance_review.dart';
import 'review_draft.dart';
import 'training_enrollment.dart';

abstract interface class TalentRepository {
  /// تقييماتي المسلَّمة (المعلّق لا يراه الموظف)، الأحدث أولاً.
  Future<List<PerformanceReview>> myReviews();

  /// تقييمات فريقي: ما أنا مقيّمه (المدير المباشر يوم فتح الدورة).
  Future<List<PerformanceReview>> teamReviews();

  Future<PerformanceReview> review(String id);

  /// حفظ دون تسليم (يقبل الجزئي).
  Future<PerformanceReview> saveReview(String id, ReviewDraft draft);

  /// تسليم نهائي: يصل للموظف ولا يُعدَّل بعده.
  Future<PerformanceReview> submitReview(String id, ReviewDraft draft);

  /// إقراري بالاطلاع على تقييمي (مرة واحدة)، وتعليقي اختياري.
  Future<PerformanceReview> acknowledgeReview(String id, {String? comment});

  /// دوراتي التدريبية.
  Future<List<TrainingEnrollment>> myTraining();
}
