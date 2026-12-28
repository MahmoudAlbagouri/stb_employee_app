import 'package:equatable/equatable.dart';
import 'package:stb_core/utils/json.dart';

import '../../attendance/domain/attendance_status.dart';

/// موظف في الهيكل بما تعرضه بطاقته.
class OrgNode extends Equatable {
  const OrgNode({
    required this.id,
    required this.name,
    this.code,
    this.jobTitle,
    this.managerId,
    this.departmentName,
    this.branchName,
    this.phone,
    this.email,
    this.photoUrl,
    this.shiftName,
    this.hireDate,
    this.attendance,
    this.checkIn,
    this.lateMinutes = 0,
    this.leaveStart,
    this.leaveEnd,
    this.onLeaveNow = false,
    this.substituteName,
  });

  factory OrgNode.fromJson(JsonMap json) {
    final attendance = json.mapOrNull('attendance');
    final leave = json.obj('leave');
    return OrgNode(
      id: json.str('id'),
      name: json.str('fullName'),
      code: json.strOrNull('employeeCode'),
      jobTitle: json.strOrNull('jobTitle'),
      managerId: json.strOrNull('managerId'),
      departmentName: json.strOrNull('departmentName'),
      branchName: json.strOrNull('branchName'),
      phone: json.strOrNull('phone'),
      email: json.strOrNull('email'),
      photoUrl: json.mapOrNull('photo')?.strOrNull('url'),
      shiftName: json.strOrNull('shiftName'),
      hireDate: json.day('hireDate'),
      attendance: attendance == null
          ? null
          : AttendanceStatus.parse(attendance.strOrNull('status')),
      checkIn: attendance?.instant('checkIn'),
      lateMinutes: attendance?.integer('lateMinutes') ?? 0,
      leaveStart: leave.day('startDate'),
      leaveEnd: leave.day('endDate'),
      onLeaveNow: leave.flag('current'),
      substituteName: leave.strOrNull('substituteName'),
    );
  }

  final String id;
  final String name;
  final String? code;
  final String? jobTitle;

  /// `null` = قمة الهيكل (أو مديره خارج ما يحق له رؤيته)
  final String? managerId;
  final String? departmentName;
  final String? branchName;
  final String? phone;
  final String? email;
  final String? photoUrl;
  final String? shiftName;
  final DateTime? hireDate;

  /// حالته اليوم؛ `null` = الحضور ليس في خطة الشركة
  final AttendanceStatus? attendance;
  final DateTime? checkIn;
  final int lateMinutes;
  final DateTime? leaveStart;
  final DateTime? leaveEnd;
  final bool onLeaveNow;
  final String? substituteName;

  String get subtitle => [?jobTitle, ?departmentName].join(' · ');

  bool matches(String query) =>
      name.contains(query) ||
      (code?.contains(query) ?? false) ||
      (jobTitle?.contains(query) ?? false) ||
      (departmentName?.contains(query) ?? false);

  @override
  List<Object?> get props => [
    id,
    name,
    code,
    jobTitle,
    managerId,
    departmentName,
    branchName,
    phone,
    email,
    photoUrl,
    shiftName,
    hireDate,
    attendance,
    checkIn,
    lateMinutes,
    leaveStart,
    leaveEnd,
    onLeaveNow,
    substituteName,
  ];
}

/// الهيكل شجرة: كل مدير وفريقه بترتيب السيرفر.
class OrgTree {
  OrgTree(this.nodes) {
    final known = {for (final node in nodes) node.id};
    for (final node in nodes) {
      final manager = known.contains(node.managerId) ? node.managerId : null;
      (_children[manager] ??= []).add(node);
    }
  }

  final List<OrgNode> nodes;
  final _children = <String?, List<OrgNode>>{};

  List<OrgNode> get roots => _children[null] ?? const [];

  List<OrgNode> teamOf(String id) => _children[id] ?? const [];

  OrgNode? find(String id) => nodes.where((node) => node.id == id).firstOrNull;

  /// كل من تحته، لا المباشرين وحدهم
  int sizeUnder(String id) {
    var count = 0;
    final seen = {id};
    final queue = [...teamOf(id)];
    while (queue.isNotEmpty) {
      final node = queue.removeLast();
      if (!seen.add(node.id)) continue;
      count++;
      queue.addAll(teamOf(node.id));
    }
    return count;
  }

  /// من فوقه حتى القمة: ما يُفتح ليظهر
  Set<String> pathTo(String id) {
    final path = <String>{};
    var current = find(id)?.managerId;
    while (current != null && path.add(current)) {
      current = find(current)?.managerId;
    }
    return path;
  }

  /// الصفوف الظاهرة بعمقها، والمطوي لا يظهر فريقه.
  List<({OrgNode node, int depth})> rows(Set<String> expanded) {
    final result = <({OrgNode node, int depth})>[];
    final seen = <String>{};
    void walk(List<OrgNode> level, int depth) {
      for (final node in level) {
        if (!seen.add(node.id)) continue;
        result.add((node: node, depth: depth));
        if (expanded.contains(node.id)) walk(teamOf(node.id), depth + 1);
      }
    }

    walk(roots, 0);
    return result;
  }
}

abstract interface class OrgChartRepository {
  Future<OrgTree> tree();
}
