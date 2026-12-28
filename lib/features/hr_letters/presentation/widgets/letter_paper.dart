import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:stb_core/format/bidi.dart';
import 'package:stb_core/format/company_format.dart';
import 'package:stb_core/theme/stb_tokens.dart';

import '../../domain/letter_content.dart';

// الورقة بألوان ثابتة في الوضعين: صورتها المشاركة تبدو كمستند مطبوع.
const _paper = Colors.white;
const _ink = Color(0xFF1B2330);
const _muted = Color(0xFF5D6879);
const _line = Color(0xFFDFE3EA);
const _danger = Color(0xFFA3261C);

/// الخطاب كما صدر، على ورقة بيضاء: العنوان والرقم، ثم التاريخ والموجّه إليه،
/// ثم أقسامه بترتيبها (نص، حقول، توقيعات).
class LetterPaper extends StatelessWidget {
  const LetterPaper({required this.content, super.key});

  final LetterContent content;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final stamp = content.stamp;
    return Container(
      padding: const EdgeInsets.all(StbSpace.s5),
      decoration: BoxDecoration(
        color: _paper,
        borderRadius: BorderRadius.circular(StbRadius.md),
        border: Border.all(color: _line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (stamp != null)
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: StbSpace.s2,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  border: Border.all(color: _danger, width: 1.5),
                  borderRadius: BorderRadius.circular(StbRadius.sm),
                ),
                child: Text(
                  stamp,
                  style: textTheme.labelLarge?.copyWith(color: _danger),
                ),
              ),
            ),
          Text(
            content.title,
            textAlign: TextAlign.center,
            style: textTheme.titleLarge?.copyWith(
              color: _ink,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            'رقم ${ltrValue(content.number)}',
            textAlign: TextAlign.center,
            style: textTheme.bodySmall?.copyWith(color: _muted),
          ),
          const Divider(height: StbSpace.s6, color: _line),
          for (final field in content.meta) _FieldRow(field: field),
          for (final section in content.sections) ...[
            const SizedBox(height: StbSpace.s4),
            switch (section) {
              LetterText() => Text(
                section.text,
                style: textTheme.bodyMedium?.copyWith(
                  color: section.warning ? _danger : _ink,
                  fontWeight: section.warning ? FontWeight.w600 : null,
                  height: 1.8,
                ),
              ),
              LetterFields() => _Fields(section: section),
              LetterSignatures() => _Signatures(labels: section.labels),
            },
          ],
          if (content.footer case final footer?) ...[
            const Divider(height: StbSpace.s6, color: _line),
            Text(
              footer,
              textAlign: TextAlign.center,
              style: textTheme.bodySmall?.copyWith(color: _muted),
            ),
          ],
        ],
      ),
    );
  }
}

class _Fields extends StatelessWidget {
  const _Fields({required this.section});

  final LetterFields section;

  @override
  Widget build(BuildContext context) {
    final title = section.title;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (title != null)
          Padding(
            padding: const EdgeInsets.only(bottom: StbSpace.s1),
            child: Text(
              title,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: _ink,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        for (final field in section.items) _FieldRow(field: field),
      ],
    );
  }
}

class _FieldRow extends StatelessWidget {
  const _FieldRow({required this.field});

  final LetterField field;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: StbSpace.s1),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: _line, width: 0.6)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              field.label,
              style: textTheme.bodySmall?.copyWith(color: _muted),
            ),
          ),
          const SizedBox(width: StbSpace.s2),
          Expanded(
            child: Text(
              letterValue(context.fmt, field),
              style: textTheme.bodyMedium?.copyWith(
                color: _ink,
                fontWeight: field.strong ? FontWeight.w700 : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Signatures extends StatelessWidget {
  const _Signatures({required this.labels});

  final List<String> labels;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: StbSpace.s4),
    child: Row(
      children: [
        for (final label in labels)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: StbSpace.s2),
              child: Column(
                children: [
                  const SizedBox(height: StbSpace.s8),
                  const Divider(height: 1, color: _muted),
                  const SizedBox(height: StbSpace.s1),
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: _muted),
                  ),
                ],
              ),
            ),
          ),
      ],
    ),
  );
}

/// قيمة الحقل بتنسيق الشركة: المبلغ بعملتها، واليوم كما هو بلا تحويل منطقة.
String letterValue(CompanyFormat fmt, LetterField field) {
  final value = field.value;
  if (value == null || value.isEmpty) return '—';
  return switch (field.type) {
    LetterFieldType.money => fmt.money(Decimal.tryParse(value) ?? Decimal.zero),
    LetterFieldType.date => fmt.day(_day(value)),
    LetterFieldType.code => ltrValue(value),
    LetterFieldType.text => value,
  };
}

DateTime? _day(String value) {
  final parsed = value.length < 10
      ? null
      : DateTime.tryParse(value.substring(0, 10));
  return parsed == null
      ? null
      : DateTime.utc(parsed.year, parsed.month, parsed.day);
}
