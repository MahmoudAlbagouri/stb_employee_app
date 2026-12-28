import 'package:equatable/equatable.dart';
import 'package:stb_core/utils/json.dart';

import 'letter_content.dart';

/// خطاب صدر لي (`GET /hr-letters/me`): تعريف بالراتب، خطاب تعريف، شهادة خبرة،
/// أو إنذار. الملغى لا يصل للموظف. [content] في التفاصيل وحدها.
class HrLetter extends Equatable {
  const HrLetter({
    required this.id,
    required this.type,
    required this.title,
    required this.number,
    this.issuedOn,
    this.addressee,
    this.acknowledgedAt,
    this.content,
  });

  factory HrLetter.fromJson(JsonMap json) {
    final content = json.mapOrNull('content');
    return HrLetter(
      id: json.str('id'),
      type: json.str('type'),
      title: json.str('title'),
      number: json.str('number'),
      issuedOn: json.day('issuedOn'),
      addressee: json.strOrNull('addressee'),
      acknowledgedAt: json.instant('acknowledgedAt'),
      content: content == null ? null : LetterContent.fromJson(content),
    );
  }

  final String id;

  /// `salary_certificate` · `employment_certificate` · `experience_certificate`
  /// · `warning`
  final String type;

  /// اسم الخطاب كما يطبع («تعريف بالراتب»، «إنذار أول»…)
  final String title;
  final String number;
  final DateTime? issuedOn;
  final String? addressee;

  /// أقرّ الموظف باستلام الإنذار (مرة واحدة ويثبت وقتها)
  final DateTime? acknowledgedAt;
  final LetterContent? content;

  bool get isWarning => type == 'warning';

  /// إنذار لم يُقرّ باستلامه بعد
  bool get needsAcknowledgement => isWarning && acknowledgedAt == null;

  @override
  List<Object?> get props => [id, number, acknowledgedAt, content];
}
