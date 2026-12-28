import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:stb_core/error/app_failure.dart';

import '../../domain/app_file.dart';
import '../../domain/files_repository.dart';

/// مرفق في نموذج: يُرفع فور اختياره، والنموذج يرسل معرّفه.
class AttachmentDraft extends Equatable {
  const AttachmentDraft({required this.key, required this.name, this.file});

  final int key;
  final String name;

  /// `null` = لم يكتمل رفعه بعد
  final AppFile? file;

  @override
  List<Object?> get props => [key, name, file];
}

class AttachmentsState extends Equatable {
  const AttachmentsState({this.items = const [], this.error});

  final List<AttachmentDraft> items;

  /// خطأ آخر رفع: يُعرض مرة، والمرفق يُزال
  final AppFailure? error;

  bool get isUploading => items.any((item) => item.file == null);
  bool get isFull => items.length >= FileCategory.maxFiles;
  List<String> get fileIds => [for (final item in items) ?item.file?.id];

  @override
  List<Object?> get props => [items, error];
}

class AttachmentsCubit extends Cubit<AttachmentsState> {
  AttachmentsCubit(this._repository, this._category)
    : super(const AttachmentsState());

  final FilesRepository _repository;
  final FileCategory _category;
  int _nextKey = 0;

  Future<void> add(List<int> bytes, String filename) async {
    if (state.isFull) return;
    if (bytes.length > FileCategory.maxBytes) {
      emit(
        AttachmentsState(
          items: state.items,
          error: ApiFailure('«$filename» أكبر من 5 ميجابايت', statusCode: 413),
        ),
      );
      return;
    }
    final key = _nextKey++;
    emit(
      AttachmentsState(
        items: [
          ...state.items,
          AttachmentDraft(key: key, name: filename),
        ],
      ),
    );
    try {
      final file = await _repository.upload(
        _category,
        bytes: bytes,
        filename: filename,
      );
      if (isClosed) return;
      emit(
        AttachmentsState(
          items: [
            for (final item in state.items)
              item.key == key
                  ? AttachmentDraft(key: key, name: file.name, file: file)
                  : item,
          ],
        ),
      );
    } on Object catch (error) {
      if (isClosed) return;
      emit(AttachmentsState(items: _without(key), error: toFailure(error)));
    }
  }

  void remove(AttachmentDraft draft) =>
      emit(AttachmentsState(items: _without(draft.key)));

  List<AttachmentDraft> _without(int key) => [
    for (final item in state.items)
      if (item.key != key) item,
  ];
}
