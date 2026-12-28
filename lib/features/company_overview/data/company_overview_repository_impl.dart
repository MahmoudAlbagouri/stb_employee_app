import 'package:stb_core/network/api_client.dart';
import 'package:stb_core/utils/json.dart';

import '../domain/company_overview.dart';

class CompanyOverviewRepositoryImpl implements CompanyOverviewRepository {
  const CompanyOverviewRepositoryImpl(this._api);

  /// أقصر فترة يقبلها السيرفر؛ الأرقام هنا ملخص لا تقرير
  static const _days = 7;

  final ApiClient _api;

  @override
  Future<CompanyOverview> today() async {
    final json = await _api.getMap(
      '/dashboard/overview',
      query: {'days': _days},
    );
    final sales = json.mapOrNull('sales');
    final hr = json.mapOrNull('hr');
    final attendance = json.mapOrNull('attendance');
    return CompanyOverview(
      recentSales: sales?.moneyOrNull('total'),
      salesInvoices: sales?.intOrNull('invoices'),
      activeEmployees: hr?.obj('employees').intOrNull('active'),
      // المتأخر حضر: السيرفر يعدّه وحده، والبطاقة تعرض من حضر فعلاً
      presentToday: attendance == null
          ? null
          : attendance.integer('present') + attendance.integer('late'),
      lateToday: attendance?.intOrNull('late'),
      absentToday: attendance?.intOrNull('absent'),
      onLeaveToday: attendance?.intOrNull('onLeave'),
    );
  }
}
