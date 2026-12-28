import 'package:stb_core/network/api_client.dart';
import 'package:stb_core/utils/json.dart';

import '../../../core/labor/labor_labels.dart';
import '../domain/hr_followup.dart';

class HrFollowupRepositoryImpl implements HrFollowupRepository {
  const HrFollowupRepositoryImpl(this._api);

  final ApiClient _api;

  @override
  Future<HrFollowup> followup() async {
    final (json, labels) = await (
      _api.getMap('/dashboard/hr-followup'),
      fetchLaborLabels(_api),
    ).wait;
    return parseFollowup(json, residency: labels.strOrNull('residency'));
  }
}

HrFollowup parseFollowup(JsonMap json, {String? residency}) {
  final payroll = json.mapOrNull('payroll');
  return HrFollowup(
    groups: [
      for (final group in json.mapList('groups'))
        if (FollowupKind.parse(group.str('kind')) case final kind?)
          FollowupGroup(
            kind: kind,
            // الوثيقة باسمها في دولة الشركة: إقامة، تصريح عمل…
            label: kind == FollowupKind.residency
                ? '${residency ?? 'الإقامة'}: ${kind.label}'
                : kind.label,
            total: group.integer('total'),
            items: group.mapList('items').map(_item).toList(),
          ),
    ],
    payroll: payroll == null
        ? null
        : FollowupPayroll(
            month: payroll.integer('month'),
            year: payroll.integer('year'),
            isDraft: payroll.str('state') == 'draft',
          ),
  );
}

FollowupItem _item(JsonMap json) => FollowupItem(
  id: json.str('id'),
  employeeId: json.str('employeeId'),
  name: json.str('name', 'موظف'),
  code: json.strOrNull('code'),
  daysLeft: json.intOrNull('daysLeft'),
  amount: json.moneyOrNull('amount'),
  missing: json.strList('missing'),
);
