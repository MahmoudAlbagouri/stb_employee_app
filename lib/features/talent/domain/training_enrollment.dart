import 'package:decimal/decimal.dart';
import 'package:equatable/equatable.dart';
import 'package:stb_core/utils/json.dart';

/// نتيجتي في الدورة كما سجّلتها الموارد البشرية.
enum EnrollmentOutcome {
  enrolled('enrolled', 'مسجّل'),
  completed('completed', 'أتممتها'),
  failed('failed', 'لم تجتزها'),
  noShow('no_show', 'تغيّبت'),
  withdrawn('withdrawn', 'انسحبت');

  const EnrollmentOutcome(this.value, this.label);
  final String value;
  final String label;

  static EnrollmentOutcome parse(String? value) =>
      EnrollmentOutcome.values.firstWhere(
        (outcome) => outcome.value == value,
        orElse: () => EnrollmentOutcome.enrolled,
      );
}

const _modeLabels = {
  'internal': 'داخلية',
  'external': 'خارجية',
  'online': 'عن بُعد',
};

/// دورة سُجّلت فيها (`GET /talent/training/me`): موعدها ونتيجتي.
class TrainingEnrollment extends Equatable {
  const TrainingEnrollment({
    required this.id,
    required this.title,
    required this.outcome,
    this.mode = 'internal',
    this.provider,
    this.location,
    this.startsOn,
    this.endsOn,
    this.hours,
    this.attendedHours,
    this.courseCancelled = false,
  });

  factory TrainingEnrollment.fromJson(JsonMap json) {
    final course = json.obj('course');
    return TrainingEnrollment(
      id: json.str('id'),
      title: course.str('title'),
      outcome: EnrollmentOutcome.parse(json.strOrNull('outcome')),
      mode: course.str('mode', 'internal'),
      provider: course.strOrNull('provider'),
      location: course.strOrNull('location'),
      startsOn: course.day('startsOn'),
      endsOn: course.day('endsOn'),
      hours: course.moneyOrNull('hours'),
      attendedHours: json.moneyOrNull('attendedHours'),
      courseCancelled: course.strOrNull('status') == 'cancelled',
    );
  }

  final String id;
  final String title;
  final EnrollmentOutcome outcome;

  /// `internal` · `external` · `online`
  final String mode;

  /// الجهة المقدّمة (فارغ = داخلي)
  final String? provider;
  final String? location;
  final DateTime? startsOn;
  final DateTime? endsOn;

  /// ساعات الدورة المخططة، وما حضرته منها فعلاً
  final Decimal? hours;
  final Decimal? attendedHours;
  final bool courseCancelled;

  String get modeLabel => _modeLabels[mode] ?? 'أخرى';

  @override
  List<Object?> get props => [id, outcome, attendedHours, courseCancelled];
}
