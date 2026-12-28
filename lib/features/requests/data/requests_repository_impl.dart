import 'package:decimal/decimal.dart';
import 'package:stb_core/network/api_client.dart';
import 'package:stb_core/state/paged_cubit.dart';
import 'package:stb_core/utils/json.dart';

import '../domain/attendance_request.dart';
import '../domain/leave_types.dart';
import '../domain/request_decision.dart';
import '../domain/request_detail.dart';
import '../domain/request_item.dart';
import '../domain/request_rules.dart';
import '../domain/requests_filter.dart';
import '../domain/requests_repository.dart';
import 'requests_mapper.dart';

class RequestsRepositoryImpl implements RequestsRepository {
  const RequestsRepositoryImpl(this._api);

  static const _pageSize = 20;
  static const _inboxSize = 100;

  final ApiClient _api;

  Future<Paged<RequestItem>> _page(
    String path,
    Map<String, Object> query,
  ) async =>
      Paged.fromJson(await _api.getMap(path, query: query), requestFromJson);

  @override
  Future<Paged<RequestItem>> mine(RequestsFilter filter, int page) => _page(
    '/requests/mine',
    {...filter.toQuery(), 'page': page, 'limit': _pageSize},
  );

  @override
  Future<Paged<RequestItem>> all(RequestsFilter filter, int page) => _page(
    '/requests',
    {...filter.toQuery(), 'page': page, 'limit': _pageSize},
  );

  @override
  Future<Paged<RequestItem>> inbox() =>
      _page('/requests/inbox', {'limit': _inboxSize});

  @override
  Future<RequestCounts> counts() async =>
      RequestCounts.fromJson(await _api.getMap('/requests/counts'));

  @override
  Future<RequestDetail> detail(RequestKind kind, String id) async =>
      RequestDetail.fromJson(
        await _api.getMap('/requests/${kind.name}/$id'),
        kind,
      );

  @override
  Future<RequestDetail> decide(
    RequestKind kind,
    String id,
    RequestDecision decision,
  ) async => RequestDetail.fromJson(
    await _api.postMap(
      '/requests/${kind.name}/$id/decision',
      body: decision.toJson(),
    ),
    kind,
  );

  @override
  Future<RequestEligibility> eligibility() async =>
      RequestEligibility.fromJson(await _api.getMap('/requests/eligibility'));

  @override
  Future<LoanLimits> loanLimits({String? employeeId}) async =>
      LoanLimits.fromJson(
        await _api.getMap(
          employeeId == null ? '/loans/my-limits' : '/loans/limits/$employeeId',
        ),
      );

  @override
  Future<LeaveOptions> leaveOptions({String? employeeId}) async {
    final types = await _api.getList(
      '/leaves/types',
      query: {'scope': employeeId == null ? 'self' : 'active'},
    );
    // الرصيد تلميح: النموذج يعمل بدونه (من يسجّل عن غيره قد لا يرى الأرصدة)
    List<JsonMap> balances;
    try {
      balances = await _api.getList(
        employeeId == null
            ? '/leaves/my-balances'
            : '/leaves/balances/$employeeId',
      );
    } on Object {
      balances = const [];
    }
    return LeaveOptions(
      types: types.map(LeaveTypeOption.fromJson).toList(),
      balances: balances.map(LeaveTypeBalance.fromJson).toList(),
    );
  }

  @override
  Future<void> requestLeave(
    LeaveDraft draft, {
    String? employeeId,
    SubstituteChoice? substitute,
  }) {
    final partial = draft.span.isPartial;
    final hours = draft.span == LeaveSpan.hours;
    return _api.post(
      employeeId == null ? '/leaves/my-leaves' : '/leaves/admin/$employeeId',
      body: {
        'leaveTypeId': draft.leaveTypeId,
        'startDate': dayOnly(draft.startDate),
        'endDate': dayOnly(partial ? draft.startDate : draft.endDate),
        'halfDay': ?draft.span.halfDay,
        if (hours) 'fromTime': ?draft.fromTime?.toUtc().toIso8601String(),
        if (hours) 'toTime': ?draft.toTime?.toUtc().toIso8601String(),
        'reason': ?draft.reason,
        if (draft.attachmentIds.isNotEmpty)
          'attachmentFileIds': draft.attachmentIds,
        // طلب الموظف لنفسه لا يختار بديلاً: يختاره من يعتمده
        if (employeeId != null) 'substitute': ?substitute?.toJson(),
      },
    );
  }

  @override
  Future<void> requestAdvance({
    required Decimal amount,
    required DateTime repaymentDate,
    String? reason,
    String? employeeId,
  }) => _api.post(
    employeeId == null
        ? '/advances/my-advances'
        : '/advances/admin/$employeeId',
    body: {
      'amount': amount.toDouble(),
      'repaymentDate': dayOnly(repaymentDate),
      'reason': ?reason,
    },
  );

  @override
  Future<void> requestLoan({
    required Decimal totalAmount,
    required int installmentsCount,
    required DateTime startDate,
    String? reason,
    String? employeeId,
  }) => _api.post(
    employeeId == null ? '/loans/my-loans' : '/loans/admin/$employeeId',
    body: {
      'totalAmount': totalAmount.toDouble(),
      'installmentsCount': installmentsCount,
      'startDate': dayOnly(startDate),
      'reason': ?reason,
    },
  );

  @override
  Future<void> submitResignation({
    required DateTime lastWorkingDay,
    required String reason,
  }) => _api.post(
    '/resignations/my-request',
    body: {'lastWorkingDay': dayOnly(lastWorkingDay), 'reason': reason},
  );

  @override
  Future<void> cancelResignation() =>
      _api.post('/resignations/my-request/cancel');

  @override
  Future<void> disburseAdvance(String id) =>
      _api.patch('/advances/$id/disburse');

  @override
  Future<AttendanceReasons> attendanceReasons() async {
    final json = await _api.getMap('/attendance/requests/reasons');
    return {
      for (final type in AttendanceRequestType.values)
        type: {
          for (final entry in (json.mapOrNull(type.name) ?? const {}).entries)
            entry.key: '${entry.value}',
        },
    };
  }

  @override
  Future<void> requestAttendance(AttendanceRequestDraft draft) =>
      _api.post('/attendance/me/requests', body: attendanceDraftToJson(draft));

  @override
  Future<void> cancelAttendance(String id) =>
      _api.post('/attendance/me/requests/$id/cancel');
}
