import 'package:stb_core/utils/json.dart';

import '../domain/attendance_request.dart';
import '../domain/request_item.dart';

/// سطر من `/requests/mine` و`/requests/inbox` و`/requests`.
RequestItem requestFromJson(JsonMap json) => RequestItem(
  id: json.str('id'),
  kind: RequestKind.parse(json.strOrNull('type')) ?? RequestKind.leave,
  status: RequestStatus.parse(json.strOrNull('status')),
  employee: RequestEmployee.fromJson(json.obj('employee')),
  date: json.instant('createdAt'),
  amount: json.moneyOrNull('amount'),
  installmentsCount: json.intOrNull('count'),
  detail: json.strOrNull('detail'),
  startDate: json.day('startDate'),
  endDate: json.day('endDate'),
  awaiting: json.strOrNull('awaiting'),
);

/// `YYYY-MM-DD` بلا منطقة زمنية.
String dayOnly(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

/// جسم `POST /attendance/me/requests`: الأوقات UTC، والأيام بلا منطقة.
JsonMap attendanceDraftToJson(AttendanceRequestDraft draft) => {
  'type': draft.type.name,
  'reasonCode': draft.reasonCode,
  'punchTime': ?draft.punchTime?.toUtc().toIso8601String(),
  'punchType': ?draft.punchType,
  'fromTime': ?draft.fromTime?.toUtc().toIso8601String(),
  'toTime': ?draft.toTime?.toUtc().toIso8601String(),
  'date': ?(draft.date == null ? null : dayOnly(draft.date!)),
  'endDate': ?(draft.endDate == null ? null : dayOnly(draft.endDate!)),
  'minutes': ?draft.minutes,
  'note': ?draft.note,
};
