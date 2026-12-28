import 'package:get_it/get_it.dart';

import 'data/messages_repository_impl.dart';
import 'domain/messages_repository.dart';

void registerMessagesModule(GetIt getIt) {
  getIt.registerLazySingleton<MessagesRepository>(
    () => MessagesRepositoryImpl(getIt()),
  );
}
