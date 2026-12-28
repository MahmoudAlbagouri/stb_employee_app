import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:stp_employee/features/files/domain/app_file.dart';
import 'package:stp_employee/features/files/domain/files_repository.dart';
import 'package:stp_employee/features/files/presentation/cubit/attachments_cubit.dart';
import 'package:stp_employee/features/files/presentation/widgets/attachments_list.dart';

class _FakeFiles implements FilesRepository {
  Completer<void>? gate;
  Object? failure;
  int uploads = 0;

  @override
  Future<AppFile> upload(
    FileCategory category, {
    required List<int> bytes,
    required String filename,
  }) async {
    uploads++;
    await gate?.future;
    final error = failure;
    if (error != null) throw error;
    return AppFile(
      id: 'f$uploads',
      name: filename,
      mimeType: 'application/pdf',
    );
  }
}

void main() {
  late _FakeFiles files;
  late AttachmentsCubit cubit;

  setUp(() {
    files = _FakeFiles();
    cubit = AttachmentsCubit(files, FileCategory.request);
  });

  tearDown(() => cubit.close());

  test('a form waits for an upload, then sends its id', () async {
    files.gate = Completer<void>();
    final adding = cubit.add([1], 'تقرير.pdf');
    expect(cubit.state.isUploading, isTrue);
    expect(cubit.state.fileIds, isEmpty);

    files.gate!.complete();
    await adding;
    expect(cubit.state.isUploading, isFalse);
    expect(cubit.state.fileIds, ['f1']);
  });

  test('a failed upload leaves the form as it was, with the error', () async {
    files.failure = StateError('offline');
    await cubit.add([1], 'a.pdf');
    expect(cubit.state.items, isEmpty);
    expect(cubit.state.error, isNotNull);
  });

  test('removing while uploading drops the result', () async {
    files.gate = Completer<void>();
    final adding = cubit.add([1], 'a.pdf');
    cubit.remove(cubit.state.items.single);
    files.gate!.complete();
    await adding;
    expect(cubit.state.fileIds, isEmpty);
  });

  test('too big or too many never reaches the server', () async {
    await cubit.add(List.filled(FileCategory.maxBytes + 1, 0), 'big.pdf');
    expect(files.uploads, 0);
    expect(cubit.state.error, isNotNull);

    for (var i = 0; i < FileCategory.maxFiles + 2; i++) {
      await cubit.add([1], '$i.pdf');
    }
    expect(files.uploads, FileCategory.maxFiles);
    expect(cubit.state.isFull, isTrue);
  });

  test('a file from the live stream has no link yet', () {
    final file = AppFile.fromJson({
      'id': 'f',
      'name': 'صورة.png',
      'mimeType': 'image/png',
      'size': null,
      'url': null,
    });
    expect(file.url, isNull);
    expect(file.isImage, isTrue);
    expect(fileSizeLabel(file.size), isNull);
    expect(fileSizeLabel(2048), '2 ك.ب');
    expect(fileSizeLabel(3 * 1024 * 1024), '3.0 م.ب');
  });
}
