import 'package:intl/intl.dart';
import 'package:stb_core/network/api_client.dart';

import '../domain/team_day.dart';

class TeamAttendanceRepositoryImpl implements TeamAttendanceRepository {
  const TeamAttendanceRepositoryImpl(this._api);

  final ApiClient _api;

  @override
  Future<List<TeamDayRow>> day(DateTime date) async {
    final rows = await _api.getList(
      '/attendance/summary/daily',
      query: {'date': DateFormat('yyyy-MM-dd').format(date)},
    );
    return rows.map(TeamDayRow.fromJson).toList();
  }
}
