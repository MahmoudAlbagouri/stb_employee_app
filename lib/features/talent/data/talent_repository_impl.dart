import 'package:stb_core/network/api_client.dart';

import '../domain/performance_review.dart';
import '../domain/review_draft.dart';
import '../domain/talent_repository.dart';
import '../domain/training_enrollment.dart';

class TalentRepositoryImpl implements TalentRepository {
  const TalentRepositoryImpl(this._api);

  final ApiClient _api;

  static const _reviews = '/talent/reviews';

  @override
  Future<List<PerformanceReview>> myReviews() async => (await _api.getList(
    '$_reviews/me',
  )).map(PerformanceReview.fromJson).toList();

  @override
  Future<List<PerformanceReview>> teamReviews() async => (await _api.getList(
    '$_reviews/team',
  )).map(PerformanceReview.fromJson).toList();

  @override
  Future<PerformanceReview> review(String id) async =>
      PerformanceReview.fromJson(await _api.getMap('$_reviews/$id'));

  @override
  Future<PerformanceReview> saveReview(String id, ReviewDraft draft) async {
    final data = await _api.request(
      'PATCH',
      '$_reviews/$id',
      body: draft.toJson(),
    );
    return data is Map
        ? PerformanceReview.fromJson(data.cast<String, dynamic>())
        : review(id);
  }

  @override
  Future<PerformanceReview> submitReview(String id, ReviewDraft draft) async =>
      PerformanceReview.fromJson(
        await _api.postMap('$_reviews/$id/submit', body: draft.toJson()),
      );

  @override
  Future<PerformanceReview> acknowledgeReview(
    String id, {
    String? comment,
  }) async => PerformanceReview.fromJson(
    await _api.postMap(
      '$_reviews/me/$id/acknowledge',
      body: <String, dynamic>{
        if (comment != null && comment.trim().isNotEmpty)
          'comment': comment.trim(),
      },
    ),
  );

  @override
  Future<List<TrainingEnrollment>> myTraining() async => (await _api.getList(
    '/talent/training/me',
  )).map(TrainingEnrollment.fromJson).toList();
}
