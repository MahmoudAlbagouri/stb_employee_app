import 'package:decimal/decimal.dart';
import 'package:stb_core/state/paged_cubit.dart';

import 'attendance_request.dart';
import 'leave_types.dart';
import 'request_decision.dart';
import 'request_detail.dart';
import 'request_item.dart';
import 'request_rules.dart';
import 'requests_filter.dart';

/// مركز الطلبات. من يرى ومن يقرر يحسمه السيرفر لكل طلب: صاحبه، مديره في
/// الهيكل، من ينوب عنه، أو صاحب الصلاحية.
abstract interface class RequestsRepository {
  Future<Paged<RequestItem>> mine(RequestsFilter filter, int page);

  /// طلبات الشركة التي أملك عرضها، وفريقي في الهيكل.
  Future<Paged<RequestItem>> all(RequestsFilter filter, int page);

  /// ما ينتظر قراري.
  Future<Paged<RequestItem>> inbox();

  Future<RequestCounts> counts();

  Future<RequestDetail> detail(RequestKind kind, String id);

  Future<RequestDetail> decide(
    RequestKind kind,
    String id,
    RequestDecision decision,
  );

  Future<RequestEligibility> eligibility();

  /// [employeeId]: `null` = صاحب الحساب نفسه، في كل ما يلي.
  Future<LoanLimits> loanLimits({String? employeeId});

  /// أنواع الإجازة التي يختار منها: ما يطلبه لنفسه، أو كل الفعّال لمن يسجّل
  /// عن موظف — مع أرصدته منها في سنة خدمته.
  Future<LeaveOptions> leaveOptions({String? employeeId});

  Future<void> requestLeave(
    LeaveDraft draft, {
    String? employeeId,
    SubstituteChoice? substitute,
  });

  Future<void> requestAdvance({
    required Decimal amount,
    required DateTime repaymentDate,
    String? reason,
    String? employeeId,
  });

  Future<void> requestLoan({
    required Decimal totalAmount,
    required int installmentsCount,
    required DateTime startDate,
    String? reason,
    String? employeeId,
  });

  Future<void> submitResignation({
    required DateTime lastWorkingDay,
    required String reason,
  });

  /// يسحب طلب الاستقالة المعلّق.
  Future<void> cancelResignation();

  /// أسباب طلبات الحضور الثابتة لكل نوع
  Future<AttendanceReasons> attendanceReasons();

  /// طلب حضور لصاحب الحساب
  Future<void> requestAttendance(AttendanceRequestDraft draft);

  /// إلغاء طلب حضور معلّق
  Future<void> cancelAttendance(String id);

  /// يؤكد تسليم سلفة معتمدة للموظف خارج المسير.
  Future<void> disburseAdvance(String id);
}
