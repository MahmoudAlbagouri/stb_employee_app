import 'package:flutter_test/flutter_test.dart';
import 'package:stp_employee/features/custody/domain/custody_item.dart';

void main() {
  group('CustodyItem', () {
    test('reads a custody waiting for acknowledgement', () {
      final item = CustodyItem.fromJson(const {
        'id': 'c1',
        'name': 'حاسب Dell',
        'category': 'laptop',
        'status': 'issued',
        'serialNumber': 'SN-1',
        'issuedOn': '2026-12-01',
        'expectedReturnOn': '2026-12-20',
        'acknowledgedAt': null,
        'overdue': true,
      });
      expect(item.categoryLabel, 'حاسب محمول');
      expect(item.needsAcknowledgement, isTrue);
      expect(item.overdue, isTrue);
      expect(item.issuedOn, DateTime.utc(2026, 12));
      expect(item.statusText, 'في عهدتك');
    });

    test(
      'closed custody explains how it ended and needs no acknowledgement',
      () {
        final returned = CustodyItem.fromJson(const {
          'id': 'c2',
          'name': 'جوال',
          'category': 'phone',
          'status': 'returned',
          'returnCondition': 'damaged',
        });
        expect(returned.statusText, 'أُعيدت تالفة');
        expect(returned.needsAcknowledgement, isFalse);

        final lost = CustodyItem.fromJson(const {
          'id': 'c3',
          'name': 'بطاقة',
          'category': 'something_new',
          'status': 'lost',
          'lossReason': 'stolen',
        });
        expect(lost.statusText, 'مفقودة: سُرقت');
        expect(lost.categoryLabel, 'أخرى');
      },
    );

    test('acknowledged custody stays open without asking again', () {
      final item = CustodyItem.fromJson(const {
        'id': 'c4',
        'name': 'مفتاح',
        'category': 'keys',
        'status': 'issued',
        'acknowledgedAt': '2026-12-02T08:00:00.000Z',
      });
      expect(item.needsAcknowledgement, isFalse);
      expect(item.acknowledgedAt, DateTime.utc(2026, 12, 2, 8));
    });
  });
}
