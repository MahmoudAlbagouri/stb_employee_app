import 'dashboard_overview.dart';

/// فترة اللوحة: آخر N يوماً، أو من يوم إلى يوم (حتى سنة).
class DashboardPeriod {
  const DashboardPeriod.last(int this.days) : from = null, to = null;

  const DashboardPeriod.between(DateTime this.from, DateTime this.to)
    : days = null;

  /// ما يقبله السيرفر لـ «آخر N يوماً»
  static const presets = [7, 30, 90];

  final int? days;
  final DateTime? from;
  final DateTime? to;

  bool get isCustom => from != null;
}

abstract interface class DashboardRepository {
  /// [branchId] فرع واحد بدل كل الفروع المسموحة.
  Future<DashboardOverview> overview(
    DashboardPeriod period, {
    String? branchId,
  });
}
