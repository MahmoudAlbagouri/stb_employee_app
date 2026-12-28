import 'package:equatable/equatable.dart';
import 'package:stb_core/utils/json.dart';

/// نوع قيمة الحقل: يحدد طريقة عرضها (مبلغ بعملة الشركة، يوم، رمز لاتيني).
enum LetterFieldType {
  text,
  money,
  date,
  code;

  static LetterFieldType parse(String? value) => LetterFieldType.values
      .firstWhere((type) => type.name == value, orElse: () => text);
}

/// سطر «عنوان: قيمة» في الخطاب. القيمة نص كما أرسلها السيرفر (المبلغ رقم
/// يُقرأ `Decimal` عند العرض، لا `double`).
class LetterField extends Equatable {
  const LetterField({
    required this.label,
    this.value,
    this.type = LetterFieldType.text,
    this.strong = false,
  });

  factory LetterField.fromJson(JsonMap json) => LetterField(
    label: json.str('label'),
    value: json['value']?.toString(),
    type: LetterFieldType.parse(json.strOrNull('type')),
    strong: json.flag('strong'),
  );

  final String label;
  final String? value;
  final LetterFieldType type;
  final bool strong;

  @override
  List<Object?> get props => [label, value, type, strong];
}

/// قسم من الخطاب: نص، أو حقول، أو مواضع التوقيع.
sealed class LetterSection extends Equatable {
  const LetterSection();

  /// قسم لا يعرفه هذا الإصدار من التطبيق يُهمل (`null`) ولا يكسر العرض.
  static LetterSection? fromJson(JsonMap json) => switch (json.str('kind')) {
    'text' => LetterText(
      json.str('text'),
      warning: json.strOrNull('tone') == 'warning',
    ),
    'fields' => LetterFields(
      json.mapList('items').map(LetterField.fromJson).toList(),
      title: json.strOrNull('title'),
    ),
    'signatures' => LetterSignatures(json.strList('labels')),
    _ => null,
  };
}

class LetterText extends LetterSection {
  const LetterText(this.text, {this.warning = false});

  final String text;

  /// نص الإنذار النهائي: يُبرز
  final bool warning;

  @override
  List<Object?> get props => [text, warning];
}

class LetterFields extends LetterSection {
  const LetterFields(this.items, {this.title});

  final List<LetterField> items;
  final String? title;

  @override
  List<Object?> get props => [items, title];
}

class LetterSignatures extends LetterSection {
  const LetterSignatures(this.labels);

  final List<String> labels;

  @override
  List<Object?> get props => [labels];
}

/// الخطاب كما صدر: يرسمه السيرفر من حقائق يوم الإصدار، فلا يتغير بتغير
/// بيانات الموظف بعده.
class LetterContent extends Equatable {
  const LetterContent({
    required this.title,
    required this.number,
    this.stamp,
    this.meta = const [],
    this.sections = const [],
    this.footer,
  });

  factory LetterContent.fromJson(JsonMap json) => LetterContent(
    title: json.str('title'),
    number: json.str('number'),
    stamp: json.strOrNull('stamp'),
    meta: json.mapList('meta').map(LetterField.fromJson).toList(),
    sections: json
        .mapList('sections')
        .map(LetterSection.fromJson)
        .whereType<LetterSection>()
        .toList(),
    footer: json.strOrNull('footer'),
  );

  final String title;
  final String number;

  /// «ملغى» على خطاب أُلغي
  final String? stamp;
  final List<LetterField> meta;
  final List<LetterSection> sections;
  final String? footer;

  @override
  List<Object?> get props => [title, number, stamp, meta, sections, footer];
}
