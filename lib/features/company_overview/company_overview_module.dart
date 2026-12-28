import 'package:get_it/get_it.dart';

import 'data/company_overview_repository_impl.dart';
import 'domain/company_overview.dart';
import 'presentation/company_overview_card.dart';

void registerCompanyOverviewModule(GetIt getIt) {
  getIt
    ..registerLazySingleton<CompanyOverviewRepository>(
      () => CompanyOverviewRepositoryImpl(getIt()),
    )
    ..registerFactory(() => CompanyOverviewCubit(getIt()));
}
