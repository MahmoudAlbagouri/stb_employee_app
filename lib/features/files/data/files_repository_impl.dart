import 'package:stb_core/error/app_failure.dart';
import 'package:stb_core/network/api_client.dart';

import '../domain/app_file.dart';
import '../domain/files_repository.dart';

class FilesRepositoryImpl implements FilesRepository {
  const FilesRepositoryImpl(this._api);

  final ApiClient _api;

  @override
  Future<AppFile> upload(
    FileCategory category, {
    required List<int> bytes,
    required String filename,
  }) async {
    final files = await _api.upload(
      '/files/${category.name}',
      bytes: bytes,
      filename: filename,
    );
    if (files.isEmpty) throw const UnexpectedFailure();
    return AppFile.fromJson(files.first);
  }
}
