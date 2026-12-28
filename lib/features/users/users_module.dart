import 'package:get_it/get_it.dart';

import 'data/users_repository_impl.dart';
import 'domain/app_user.dart';

void registerUsersModule(GetIt getIt) {
  getIt.registerLazySingleton<UsersRepository>(
    () => UsersRepositoryImpl(getIt()),
  );
}
