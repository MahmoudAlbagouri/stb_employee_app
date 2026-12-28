import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:stb_core/format/arabic_plural.dart';
import 'package:stb_core/format/bidi.dart';
import 'package:stb_core/format/company_format.dart';
import 'package:stb_core/utils/json.dart';
import 'package:timezone/data/latest_10y.dart' as timezones;

void main() {
  setUpAll(() async {
    timezones.initializeTimeZones();
    await initializeDateFormatting('ar');
    DateFormat.useNativeDigitsByDefaultFor('ar', false);
  });

  group('CompanyFormat', () {
    test('money follows the company currency decimals', () {
      final amount = Decimal.parse('1500.5');

      expect(CompanyFormat(currency: 'SAR').money(amount), '1,500.50 ر.س');
      expect(CompanyFormat(currency: 'KWD').money(amount), '1,500.500 د.ك');
    });

    test('an unknown currency falls back without breaking', () {
      expect(CompanyFormat(currency: 'XXX').currency.symbol, 'ر.س');
    });

    test('times use the company zone, not the phone', () {
      final noonUtc = DateTime.utc(2026, 10, 31, 12);

      expect(
        CompanyFormat(timezone: 'Asia/Riyadh').time(noonUtc),
        contains('3:00'),
      );
      expect(
        CompanyFormat(timezone: 'Africa/Cairo').time(noonUtc),
        contains('2:00'),
      );
    });

    test('an unknown zone does not crash', () {
      expect(
        CompanyFormat(timezone: 'Mars/Base').time(DateTime.utc(2026)),
        isNotEmpty,
      );
    });

    test('a company hour is the same instant wherever the phone is', () {
      final day = DateTime.utc(2026, 12, 24);
      expect(
        CompanyFormat(timezone: 'Asia/Riyadh').instantAt(day, 9, 0),
        DateTime.utc(2026, 12, 24, 6),
      );
      expect(
        CompanyFormat(timezone: 'Africa/Cairo').instantAt(day, 0, 30),
        DateTime.utc(2026, 12, 23, 22, 30),
      );
    });

    test('digits stay Latin, like the web', () {
      expect(CompanyFormat().day(DateTime.utc(2026, 10, 31)), '31 أكتوبر 2026');
    });
  });

  test('day counts read as Arabic, not "3 يوم"', () {
    expect(daysLabel(1), 'يوم واحد');
    expect(daysLabel(2), 'يومان');
    expect(daysLabel(3), '3 أيام');
    expect(daysLabel(10), '10 أيام');
    expect(requestsLabel(1), 'طلب واحد');
    expect(requestsLabel(5), '5 طلبات');
    expect(requestsLabel(12), '12 طلباً');
    expect(daysLabel(11), '11 يوماً');
  });

  test('ltrValue keeps a leading plus in place inside Arabic text', () {
    final value = ltrValue('+966501234567');

    expect(value.runes.first, 0x200E);
    expect(value.substring(1), '+966501234567');
  });

  group('JsonRead', () {
    test('decimal columns arrive as strings and stay exact', () {
      final JsonMap json = {'amount': '0.300', 'plain': 1500};

      expect(json.money('amount'), Decimal.parse('0.3'));
      expect(json.money('plain'), Decimal.fromInt(1500));
      expect(json.money('missing'), Decimal.zero);
    });

    test('a date-only value never shifts a day', () {
      final JsonMap json = {
        'date': '2026-10-31',
        'iso': '2026-10-31T00:00:00.000Z',
      };

      expect(json.day('date'), DateTime.utc(2026, 10, 31));
      expect(json.day('iso'), DateTime.utc(2026, 10, 31));
    });

    test('nested reads tolerate missing objects', () {
      const JsonMap json = {};

      expect(json.obj('a').obj('b').str('c', 'fallback'), 'fallback');
      expect(json.mapList('items'), isEmpty);
    });
  });
}
