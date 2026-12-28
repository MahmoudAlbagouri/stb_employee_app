import 'package:flutter_test/flutter_test.dart';
import 'package:stp_employee/features/attendance/domain/attendance_status.dart';
import 'package:stp_employee/features/attendance/presentation/widgets/attendance_status_ui.dart';
import 'package:stp_employee/features/org_chart/domain/org_node.dart';
import 'package:stp_employee/features/team_attendance/domain/team_day.dart';

OrgNode _node(String id, [String? managerId]) =>
    OrgNode(id: id, name: 'موظف $id', managerId: managerId);

void main() {
  final tree = OrgTree([
    _node('boss'),
    _node('lead', 'boss'),
    _node('a', 'lead'),
    _node('b', 'lead'),
    // مديره خارج الفروع التي يراها المستخدم
    _node('orphan', 'hidden'),
  ]);

  test('whoever has no visible manager is at the top', () {
    expect(tree.roots.map((node) => node.id), ['boss', 'orphan']);
    expect(tree.sizeUnder('boss'), 3);
    expect(tree.pathTo('a'), {'lead', 'boss'});
  });

  test('a folded team is not listed', () {
    expect(tree.rows({}).map((row) => row.node.id), ['boss', 'orphan']);
    expect(tree.rows({'boss', 'lead'}).map((row) => (row.node.id, row.depth)), [
      ('boss', 0),
      ('lead', 1),
      ('a', 2),
      ('b', 2),
      ('orphan', 0),
    ]);
  });

  test('a loop in old data does not hang', () {
    final loop = OrgTree([_node('x', 'y'), _node('y', 'x'), _node('z')]);
    expect(loop.sizeUnder('x'), 1);
    expect(loop.pathTo('x'), {'y', 'x'});
    expect(loop.rows({'x', 'y', 'z'}).map((row) => row.node.id), ['z']);
  });

  test('a node reads its attendance and leave', () {
    final node = OrgNode.fromJson({
      'id': 'e1',
      'fullName': 'فهد',
      'attendance': {'status': 'late', 'lateMinutes': 12},
      'leave': {
        'startDate': '2026-12-01',
        'endDate': '2026-12-03',
        'current': true,
        'substituteName': 'يوسف',
      },
    });
    expect(node.attendance, AttendanceStatus.late);
    expect(node.lateMinutes, 12);
    expect(node.onLeaveNow, isTrue);
    expect(node.substituteName, 'يوسف');
  });

  test('the team day groups everyone once', () {
    TeamDayGroup group(String status, [int late = 0]) => TeamDayRow.fromJson({
      'employeeName': 'علي',
      'employeeCode': '1',
      'status': status,
      'lateMinutes': late,
    }).group;

    expect(group('present'), TeamDayGroup.present);
    expect(group('late', 20), TeamDayGroup.late);
    expect(group('absent'), TeamDayGroup.absent);
    expect(group('on_leave'), TeamDayGroup.onLeave);
    expect(group('holiday'), TeamDayGroup.off);
    // حضر ولم ينصرف بعد
    expect(group('incomplete'), TeamDayGroup.present);
  });

  test('one punch today means at work, on a past day a missing punch', () {
    const status = AttendanceStatus.incomplete;
    expect(status.badge(isToday: true).label, 'في الدوام');
    expect(status.badge(isToday: false).label, 'بصمة واحدة');
    expect(AttendanceStatus.absent.badge(isToday: true).label, 'غائب');
  });

  test('a punch of an unlinked device number is still shown', () {
    final row = TeamDayRow.fromJson({
      'employeeName': null,
      'employeeCode': '77',
      'status': 'incomplete',
    });
    expect(row.name, 'رقم 77');
  });
}
