import 'package:decimal/decimal.dart';
import 'package:flutter/widgets.dart';
import 'package:stb_core/format/company_format.dart';
import 'package:stb_core/widgets/widgets.dart';

import 'detail_field.dart';

/// سطور التفاصيل بعملة الشركة ومنطقتها.
class DetailRows extends StatelessWidget {
  const DetailRows(this.fields, {super.key});

  final List<DetailField> fields;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final field in fields)
        InfoRow(label: field.label, value: detailValue(context.fmt, field)),
    ],
  );
}

String detailValue(CompanyFormat fmt, DetailField field) {
  final value = field.value;
  if (value == null) return '—';
  return switch (field.format) {
    DetailFormat.text => value,
    DetailFormat.date => fmt.day(DateTime.tryParse(value)),
    DetailFormat.dateTime => fmt.dateTime(DateTime.tryParse(value)?.toUtc()),
    DetailFormat.money => fmt.money(Decimal.tryParse(value) ?? Decimal.zero),
  };
}
