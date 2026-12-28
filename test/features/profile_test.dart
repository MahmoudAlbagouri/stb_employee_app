import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:stb_core/format/company_format.dart';
import 'package:stb_core/theme/stb_theme.dart';
import 'package:stp_employee/features/profile/data/profile_repository_impl.dart';
import 'package:stp_employee/features/profile/domain/employee_profile.dart';
import 'package:stp_employee/features/profile/presentation/widgets/bonuses_card.dart';

import '../support/fake_api.dart';

/// ما يعيده `GET /profile/me` مما يخص المكافآت
Future<EmployeeProfile> _profile({Object? bonuses, bool hasEmployee = true}) =>
    ProfileRepositoryImpl(
      fakeApi(
        FakeAdapter(
          (options) => jsonResponse(
            200,
            envelope(
              options.path == '/profile/me'
                  ? {
                      'personal': {
                        'user': {'username': 'sara', 'email': 's@example.com'},
                        'employee': hasEmployee ? {'fullName': 'سارة'} : null,
                      },
                      'financial': {'bonuses': ?bonuses},
                    }
                  : <String, Object>{},
            ),
          ),
        ),
      ),
    ).me();

ProfileBonuses _bonuses(int count) => ProfileBonuses(
  total: Decimal.fromInt(count * 100),
  items: [
    for (var i = 1; i <= count; i++)
      ProfileBonus(
        id: 'b$i',
        amount: Decimal.fromInt(100),
        payoutDate: DateTime.utc(2026, 12, i),
        notes: i == 1 ? null : 'سبب $i',
        isPaid: i.isOdd,
      ),
  ],
);

Future<void> _pumpCard(WidgetTester tester, ProfileBonuses bonuses) =>
    tester.pumpWidget(
      CompanyFormatScope(
        format: CompanyFormat(currency: 'SAR'),
        child: MaterialApp(
          theme: StbTheme.light,
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              body: SingleChildScrollView(child: BonusesCard(bonuses: bonuses)),
            ),
          ),
        ),
      ),
    );

LeaveBalance _balance({required double total, required double remaining}) =>
    LeaveBalance(
      year: 2026,
      totalAllowance: total,
      consumedDays: total - remaining,
      remaining: remaining,
    );

void main() {
  setUpAll(() async {
    await initializeDateFormatting('ar');
    DateFormat.useNativeDigitsByDefaultFor('ar', false);
  });

  test('the balance ring follows what is left, not what was used', () {
    expect(_balance(total: 30, remaining: 30).remainingShare, 1);
    expect(_balance(total: 30, remaining: 7.5).remainingShare, 0.25);
    expect(_balance(total: 30, remaining: 0).remainingShare, 0);
  });

  test('no allowance means an empty ring, not a division by zero', () {
    expect(_balance(total: 0, remaining: 0).remainingShare, 0);
  });

  group('my bonuses', () {
    test('come with their date, exact amount and whether paid', () async {
      final profile = await _profile(
        bonuses: {
          'total': 1500.55,
          'items': [
            {
              'id': 'b1',
              'amount': 1500.55,
              'payoutDate': '2026-12-01',
              'notes': 'تميّز',
              'isPaid': true,
            },
          ],
        },
      );
      expect(profile.bonuses?.total, Decimal.parse('1500.55'));
      expect(
        profile.bonuses?.items.single,
        ProfileBonus(
          id: 'b1',
          amount: Decimal.parse('1500.55'),
          payoutDate: DateTime.utc(2026, 12),
          notes: 'تميّز',
          isPaid: true,
        ),
      );
    });

    test('are hidden on an older server or without an employee file', () async {
      expect((await _profile()).bonuses, isNull);
      final account = await _profile(
        bonuses: {'total': 0, 'items': <Object>[]},
        hasEmployee: false,
      );
      expect(account.bonuses, isNull);
    });

    testWidgets('the card shows the latest, and all on request', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 1200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await _pumpCard(tester, _bonuses(7));
      expect(tester.takeException(), isNull);
      expect(find.text('مكافأة'), findsOneWidget);
      expect(find.text('صُرفت'), findsNWidgets(3));
      expect(find.text('لم تُصرف بعد'), findsNWidgets(2));
      expect(find.text('سبب 7'), findsNothing);

      await tester.tap(find.text('عرض الكل (7)'));
      await tester.pump();
      expect(find.text('سبب 7'), findsOneWidget);
    });

    testWidgets('an employee with none is told so', (tester) async {
      await _pumpCard(tester, _bonuses(0));
      expect(find.text('لا مكافآت مسجلة لك بعد.'), findsOneWidget);
    });
  });
}
