import 'package:decimal/decimal.dart';
import 'package:equatable/equatable.dart';
import 'package:stb_core/utils/json.dart';

/// حالة التقييم: يملؤه المقيّم ← يُسلَّم (يراه الموظف) ← يقرّ الموظف بالاطلاع.
enum ReviewStatus {
  pending,
  submitted,
  acknowledged;

  static ReviewStatus parse(String? value) => ReviewStatus.values.firstWhere(
    (status) => status.name == value,
    orElse: () => ReviewStatus.pending,
  );
}

/// التقدير النهائي: يحسبه السيرفر من الدرجة الموزونة عند التسليم.
enum Rating {
  outstanding('outstanding', 'ممتاز'),
  veryGood('very_good', 'جيد جداً'),
  good('good', 'جيد'),
  fair('fair', 'مقبول'),
  poor('poor', 'ضعيف');

  const Rating(this.value, this.label);
  final String value;
  final String label;

  static Rating? parse(String? value) =>
      Rating.values.where((rating) => rating.value == value).firstOrNull;
}

/// درجات المعيار (1–5) بأسمائها: المقيّم يختار الوصف لا الرقم المجرد.
const scoreLevels = <int, String>{
  5: 'ممتاز',
  4: 'جيد جداً',
  3: 'جيد',
  2: 'مقبول',
  1: 'ضعيف',
};

/// معيار تقييم في الدورة بوزنه (مجموع الأوزان 100).
class ReviewCriterion extends Equatable {
  const ReviewCriterion({
    required this.key,
    required this.name,
    required this.weight,
  });

  factory ReviewCriterion.fromJson(JsonMap json) => ReviewCriterion(
    key: json.str('key'),
    name: json.str('name'),
    weight: json.integer('weight'),
  );

  final String key;
  final String name;
  final int weight;

  @override
  List<Object?> get props => [key, name, weight];
}

/// درجة معيار وملاحظة المقيّم عليه.
class CriterionScore extends Equatable {
  const CriterionScore({required this.key, required this.score, this.comment});

  factory CriterionScore.fromJson(JsonMap json) => CriterionScore(
    key: json.str('key'),
    score: json.integer('score'),
    comment: json.strOrNull('comment'),
  );

  final String key;
  final int score;
  final String? comment;

  String get label => scoreLevels[score] ?? '—';

  @override
  List<Object?> get props => [key, score, comment];
}

/// دورة التقييم كما تصل مع التقييم: فترتها ومعاييرها.
class ReviewCycle extends Equatable {
  const ReviewCycle({
    required this.name,
    required this.status,
    this.periodStart,
    this.periodEnd,
    this.dueOn,
    this.criteria = const [],
  });

  factory ReviewCycle.fromJson(JsonMap json) => ReviewCycle(
    name: json.str('name'),
    status: json.str('status', 'open'),
    periodStart: json.day('periodStart'),
    periodEnd: json.day('periodEnd'),
    dueOn: json.day('dueOn'),
    criteria: json.mapList('criteria').map(ReviewCriterion.fromJson).toList(),
  );

  final String name;

  /// `draft` · `open` · `closed`
  final String status;
  final DateTime? periodStart;
  final DateTime? periodEnd;

  /// آخر موعد مخطط للتسليم
  final DateTime? dueOn;
  final List<ReviewCriterion> criteria;

  bool get isOpen => status == 'open';

  @override
  List<Object?> get props => [name, status, periodStart, periodEnd, criteria];
}

/// تقييم أداء موظف في دورة (`/talent/reviews/...`).
class PerformanceReview extends Equatable {
  const PerformanceReview({
    required this.id,
    required this.status,
    required this.cycle,
    required this.employeeId,
    required this.employeeName,
    this.reviewerEmployeeId,
    this.employeeCode,
    this.jobTitle,
    this.reviewerName,
    this.scores = const [],
    this.overallScore,
    this.rating,
    this.strengths,
    this.improvements,
    this.employeeComment,
    this.submittedAt,
    this.acknowledgedAt,
  });

  factory PerformanceReview.fromJson(JsonMap json) {
    final employee = json.obj('employee');
    return PerformanceReview(
      id: json.str('id'),
      status: ReviewStatus.parse(json.strOrNull('status')),
      cycle: ReviewCycle.fromJson(json.obj('cycle')),
      employeeId: json.str('employeeId'),
      employeeName: employee.str('fullName'),
      employeeCode: employee.strOrNull('employeeCode'),
      jobTitle: employee.strOrNull('jobTitle'),
      reviewerEmployeeId: json.strOrNull('reviewerEmployeeId'),
      reviewerName: json.mapOrNull('reviewer')?.strOrNull('fullName'),
      scores: json.mapList('scores').map(CriterionScore.fromJson).toList(),
      overallScore: json.moneyOrNull('overallScore'),
      rating: Rating.parse(json.strOrNull('rating')),
      strengths: json.strOrNull('strengths'),
      improvements: json.strOrNull('improvements'),
      employeeComment: json.strOrNull('employeeComment'),
      submittedAt: json.instant('submittedAt'),
      acknowledgedAt: json.instant('acknowledgedAt'),
    );
  }

  final String id;
  final ReviewStatus status;
  final ReviewCycle cycle;
  final String employeeId;
  final String employeeName;
  final String? employeeCode;
  final String? jobTitle;

  /// المدير المباشر يوم فتح الدورة (منسوخ: تغيّر الهيكل بعده لا يغيّره)
  final String? reviewerEmployeeId;
  final String? reviewerName;
  final List<CriterionScore> scores;

  /// الدرجة الموزونة (1–5) كما حسبها السيرفر — لا تُحسب هنا
  final Decimal? overallScore;
  final Rating? rating;
  final String? strengths;
  final String? improvements;
  final String? employeeComment;
  final DateTime? submittedAt;
  final DateTime? acknowledgedAt;

  CriterionScore? scoreOf(String key) =>
      scores.where((score) => score.key == key).firstOrNull;

  /// يملؤه مقيّمه ما دامت الدورة مفتوحة ولم يُسلَّم
  bool editableBy(String? employeeId) =>
      employeeId != null &&
      reviewerEmployeeId == employeeId &&
      this.employeeId != employeeId &&
      status == ReviewStatus.pending &&
      cycle.isOpen;

  /// تقييمي المسلَّم: أقرّ بالاطلاع عليه مرة واحدة
  bool acknowledgeableBy(String? employeeId) =>
      employeeId != null &&
      this.employeeId == employeeId &&
      status == ReviewStatus.submitted;

  @override
  List<Object?> get props => [id, status, scores, overallScore, acknowledgedAt];
}
