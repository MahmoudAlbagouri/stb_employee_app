import 'package:get_it/get_it.dart';

import 'data/notifications_repository_impl.dart';
import 'domain/notifications_repository.dart';
import 'presentation/bloc/notifications_bloc.dart';

void registerNotificationsModule(GetIt getIt) {
  getIt
    ..registerLazySingleton<NotificationsRepository>(
      () => NotificationsRepositoryImpl(getIt()),
    )
    ..registerFactory(() => NotificationsBloc(getIt()));
}
