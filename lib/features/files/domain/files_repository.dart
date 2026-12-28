import 'app_file.dart';

abstract interface class FilesRepository {
  Future<AppFile> upload(
    FileCategory category, {
    required List<int> bytes,
    required String filename,
  });
}
