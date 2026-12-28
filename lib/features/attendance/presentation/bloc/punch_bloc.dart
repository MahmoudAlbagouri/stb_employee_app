import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:stb_core/error/app_failure.dart';

import '../../../../core/device/location_service.dart';
import '../../../files/domain/app_file.dart';
import '../../../files/domain/files_repository.dart';
import '../../domain/attendance_repository.dart';
import '../../domain/today_attendance.dart';

sealed class PunchEvent {
  const PunchEvent();
}

final class PunchRequested extends PunchEvent {
  const PunchRequested({this.selfie});

  /// صورة الموظف (JPEG) إن طلبتها الشركة
  final List<int>? selfie;
}

sealed class PunchState extends Equatable {
  const PunchState();

  bool get isBusy => false;

  @override
  List<Object?> get props => const [];
}

final class PunchIdle extends PunchState {
  const PunchIdle();
}

final class PunchLocating extends PunchState {
  const PunchLocating();

  @override
  bool get isBusy => true;
}

final class PunchSubmitting extends PunchState {
  const PunchSubmitting();

  @override
  bool get isBusy => true;
}

final class PunchSucceeded extends PunchState {
  const PunchSucceeded(this.today);

  final TodayAttendance today;

  @override
  List<Object?> get props => [today];
}

final class PunchFailed extends PunchState {
  const PunchFailed(this.failure);

  final AppFailure failure;

  @override
  List<Object?> get props => [failure];
}

/// خطوات البصمة: تحديد الموقع، ثم رفع الصورة إن وُجدت، ثم الإرسال. الحكم على
/// الموقع والجهاز والصورة من السيرفر.
class PunchBloc extends Bloc<PunchEvent, PunchState> {
  PunchBloc(this._repository, this._location, this._files)
    : super(const PunchIdle()) {
    on<PunchRequested>(_onRequested);
  }

  final AttendanceRepository _repository;
  final LocationService _location;
  final FilesRepository _files;

  Future<void> _onRequested(
    PunchRequested event,
    Emitter<PunchState> emit,
  ) async {
    if (state.isBusy) return;
    emit(const PunchLocating());
    try {
      final location = await _location.current();
      emit(const PunchSubmitting());
      final selfie = event.selfie;
      final selfieFileId = selfie == null
          ? null
          : (await _files.upload(
              FileCategory.attendance,
              bytes: selfie,
              filename: 'selfie.jpg',
            )).id;
      emit(
        PunchSucceeded(
          await _repository.punch(location, selfieFileId: selfieFileId),
        ),
      );
    } on Object catch (error) {
      emit(PunchFailed(toFailure(error)));
    }
  }
}
