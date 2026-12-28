import 'package:get_it/get_it.dart';

import 'data/files_repository_impl.dart';
import 'domain/files_repository.dart';

void registerFilesModule(GetIt getIt) {
  getIt.registerLazySingleton<FilesRepository>(
    () => FilesRepositoryImpl(getIt()),
  );
}
