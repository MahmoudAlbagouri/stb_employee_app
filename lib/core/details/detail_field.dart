import 'package:equatable/equatable.dart';
import 'package:stb_core/utils/json.dart';

enum DetailFormat { text, date, dateTime, money }

/// سطر «عنوان: قيمة» كما يعيده السيرفر في تفاصيل الإشعار والطلب.
class DetailField extends Equatable {
  const DetailField({
    required this.label,
    required this.value,
    this.format = DetailFormat.text,
  });

  factory DetailField.fromJson(JsonMap json) => DetailField(
    label: json.str('label'),
    value: json.strOrNull('value'),
    format: switch (json.strOrNull('format')) {
      'date' => DetailFormat.date,
      'datetime' => DetailFormat.dateTime,
      'money' => DetailFormat.money,
      _ => DetailFormat.text,
    },
  );

  final String label;
  final String? value;
  final DetailFormat format;

  @override
  List<Object?> get props => [label, value, format];
}
