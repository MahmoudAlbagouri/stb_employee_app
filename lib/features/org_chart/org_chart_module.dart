import 'package:get_it/get_it.dart';

import 'data/org_chart_repository_impl.dart';
import 'domain/org_node.dart';

void registerOrgChartModule(GetIt getIt) {
  getIt.registerLazySingleton<OrgChartRepository>(
    () => OrgChartRepositoryImpl(getIt()),
  );
}
