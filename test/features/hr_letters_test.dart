import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:stb_core/format/company_format.dart';
import 'package:stb_core/theme/stb_theme.dart';
import 'package:stp_employee/features/hr_letters/data/hr_letters_repository_impl.dart';
import 'package:stp_employee/features/hr_letters/domain/hr_letter.dart';
import 'package:stp_employee/features/hr_letters/domain/letter_content.dart';
import 'package:stp_employee/features/hr_letters/presentation/widgets/letter_paper.dart';

import '../support/fake_api.dart';

/// خطاب كما يعيده `GET /hr-letters/me/:id`
Map<String, dynamic> _warning({String? acknowledgedAt}) => {
  'id': 'l1',
  'type': 'warning',
  'title': 'إنذار أول',
  'number': 'HL-000007',
  'issuedOn': '2026-12-20',
  'addressee': null,
  'acknowledgedAt': acknowledgedAt,
  'content': {
    'title': 'إنذار أول',
    'number': 'HL-000007',
    'stamp': null,
    'meta': [
      {'label': 'التاريخ', 'value': '2026-12-20', 'type': 'date'},
      {'label': 'الموجّه إليه', 'value': 'إلى الموظف: سارة'},
    ],
    'sections': [
      {
        'kind': 'fields',
        'items': [
          {'label': 'الرقم الوظيفي', 'value': 'EMP-1', 'type': 'code'},
        ],
      },
      {'kind': 'text', 'text': 'نحيطكم علماً…'},
      {'kind': 'text', 'text': 'وهذا إنذار نهائي', 'tone': 'warning'},
      {'kind': 'qr_code', 'data': 'من إصدار أحدث'},
      {
        'kind': 'signatures',
        'labels': ['إدارة الموارد البشرية', 'توقيع الموظف بالاستلام'],
      },
    ],
    'footer': 'رقم الخطاب HL-000007',
  },
};

void main() {
  setUpAll(() async {
    await initializeDateFormatting('ar');
    DateFormat.useNativeDigitsByDefaultFor('ar', false);
  });

  group('HrLetter', () {
    test('a warning waits for acknowledgement until it is given', () {
      final open = HrLetter.fromJson(_warning());
      expect(open.isWarning, isTrue);
      expect(open.needsAcknowledgement, isTrue);
      expect(open.issuedOn, DateTime.utc(2026, 12, 20));

      final done = HrLetter.fromJson(
        _warning(acknowledgedAt: '2026-12-21T07:30:00.000Z'),
      );
      expect(done.needsAcknowledgement, isFalse);
      expect(done.acknowledgedAt, DateTime.utc(2026, 12, 21, 7, 30));
    });

    test('a certificate is never acknowledged', () {
      final letter = HrLetter.fromJson(const {
        'id': 'l2',
        'type': 'salary_certificate',
        'title': 'تعريف بالراتب',
        'number': 'HL-000008',
        'issuedOn': '2026-12-22',
      });
      expect(letter.needsAcknowledgement, isFalse);
      expect(letter.content, isNull);
    });

    test('content keeps the sections in order and skips unknown kinds', () {
      final content = HrLetter.fromJson(_warning()).content!;
      expect(content.meta, hasLength(2));
      expect(content.sections.map((s) => s.runtimeType), [
        LetterFields,
        LetterText,
        LetterText,
        LetterSignatures,
      ]);
      expect((content.sections[2] as LetterText).warning, isTrue);
      expect((content.sections[1] as LetterText).warning, isFalse);
      expect(content.footer, 'رقم الخطاب HL-000007');
    });
  });

  group('letterValue', () {
    final fmt = CompanyFormat(currency: 'SAR');

    test('money is read as Decimal in the company currency', () {
      const field = LetterField(
        label: 'الراتب الأساسي',
        value: '1500.5',
        type: LetterFieldType.money,
      );
      expect(letterValue(fmt, field), '1,500.50 ر.س');
    });

    test('a day stays the same day, and empty values show a dash', () {
      const day = LetterField(
        label: 'التاريخ',
        value: '2026-12-01',
        type: LetterFieldType.date,
      );
      expect(letterValue(fmt, day), contains('2026'));
      expect(letterValue(fmt, day), startsWith('1 '));
      expect(letterValue(fmt, const LetterField(label: 'x')), '—');
    });
  });

  test('acknowledging posts to the own-letter route', () async {
    final adapter = FakeAdapter(
      (_) => jsonResponse(
        200,
        envelope(_warning(acknowledgedAt: '2026-12-21T07:30:00.000Z')),
      ),
    );
    final letter = await HrLettersRepositoryImpl(
      fakeApi(adapter),
    ).acknowledge('l1');

    final request = adapter.requests.single;
    expect(request.method, 'POST');
    expect(request.path, '/hr-letters/me/l1/acknowledge');
    expect(letter.needsAcknowledgement, isFalse);
  });

  testWidgets('the paper renders every section on a phone width', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360 * 3, 1400 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final content = HrLetter.fromJson(_warning()).content!;
    await tester.pumpWidget(
      CompanyFormatScope(
        format: CompanyFormat(currency: 'SAR'),
        child: MaterialApp(
          theme: StbTheme.light,
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              body: SingleChildScrollView(child: LetterPaper(content: content)),
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('إنذار أول'), findsOneWidget);
    expect(find.text('وهذا إنذار نهائي'), findsOneWidget);
    expect(find.text('توقيع الموظف بالاستلام'), findsOneWidget);
    expect(find.textContaining('HL-000007'), findsWidgets);
  });
}
