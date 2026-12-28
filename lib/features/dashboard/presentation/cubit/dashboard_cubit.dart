import 'package:stb_core/state/resource_cubit.dart';

import '../../domain/dashboard_overview.dart';
import '../../domain/dashboard_repository.dart';

/// ما تعرضه اللوحة: الفترة والفرع. الافتراضي آخر 30 يوماً لكل الفروع، كالويب.
class DashboardFilter {
  DashboardPeriod period = const DashboardPeriod.last(30);
  String? branchId;
}

class DashboardCubit extends ResourceCubit<DashboardOverview> {
  factory DashboardCubit(DashboardRepository repository) =>
      DashboardCubit._(repository, DashboardFilter());

  DashboardCubit._(DashboardRepository repository, this.filter)
    : super(
        () => repository.overview(filter.period, branchId: filter.branchId),
      );

  final DashboardFilter filter;

  Future<void> setPeriod(DashboardPeriod period) {
    filter.period = period;
    return load();
  }

  Future<void> setBranch(String? branchId) {
    filter.branchId = branchId;
    return load();
  }
}
