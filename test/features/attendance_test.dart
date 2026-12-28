import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stb_core/error/app_failure.dart';
import 'package:stp_employee/core/device/location_service.dart';
import 'package:stp_employee/features/attendance/data/attendance_mapper.dart';
import 'package:stp_employee/features/attendance/domain/attendance_repository.dart';
import 'package:stp_employee/features/attendance/domain/attendance_status.dart';
import 'package:stp_employee/features/attendance/domain/today_attendance.dart';
import 'package:stp_employee/features/attendance/presentation/bloc/punch_bloc.dart';
import 'package:stp_employee/features/attendance/presentation/cubit/attendance_cubits.dart';
import 'package:stp_employee/features/attendance/presentation/widgets/attendance_status_ui.dart';
import 'package:stp_employee/features/files/domain/app_file.dart';
import 'package:stp_employee/features/files/domain/files_repository.dart';

class MockAttendanceRepository extends Mock implements AttendanceRepository {}

class MockLocationService extends Mock implements LocationService {}

class MockFilesRepository extends Mock implements FilesRepository {}

void main() {
  const location = DeviceLocation(
    latitude: 24.7,
    longitude: 46.6,
    accuracy: 10,
    isMocked: false,
  );
  final today = TodayAttendance(
    date: DateTime.utc(2026, 10, 31),
    status: AttendanceStatus.present,
    minutes: 0,
    lateMinutes: 0,
    punches: const [],
    mobilePunch: const MobilePunchPolicy(allowed: true),
  );

  setUpAll(() {
    registerFallbackValue(location);
    registerFallbackValue(FileCategory.attendance);
  });

  late MockAttendanceRepository repository;
  late MockLocationService locations;
  late MockFilesRepository files;

  setUp(() {
    repository = MockAttendanceRepository();
    locations = MockLocationService();
    files = MockFilesRepository();
    when(locations.current).thenAnswer((_) async => location);
  });

  void punchAnswers(Future<TodayAttendance> Function() answer) => when(
    () => repository.punch(any(), selfieFileId: any(named: 'selfieFileId')),
  ).thenAnswer((_) => answer());

  group('PunchBloc', () {
    blocTest<PunchBloc, PunchState>(
      'locates, submits, then succeeds',
      setUp: () => punchAnswers(() async => today),
      build: () => PunchBloc(repository, locations, files),
      act: (bloc) => bloc.add(const PunchRequested()),
      expect: () => [
        const PunchLocating(),
        const PunchSubmitting(),
        PunchSucceeded(today),
      ],
      verify: (_) {
        verify(() => repository.punch(location)).called(1);
        verifyZeroInteractions(files);
      },
    );

    blocTest<PunchBloc, PunchState>(
      'uploads the selfie first and sends its id with the punch',
      setUp: () {
        when(
          () => files.upload(
            any(),
            bytes: any(named: 'bytes'),
            filename: any(named: 'filename'),
          ),
        ).thenAnswer(
          (_) async => const AppFile(
            id: 'f1',
            name: 'selfie.jpg',
            mimeType: 'image/jpeg',
          ),
        );
        punchAnswers(() async => today);
      },
      build: () => PunchBloc(repository, locations, files),
      act: (bloc) => bloc.add(const PunchRequested(selfie: [0xff, 0xd8])),
      expect: () => [
        const PunchLocating(),
        const PunchSubmitting(),
        PunchSucceeded(today),
      ],
      verify: (_) {
        verify(
          () => files.upload(
            FileCategory.attendance,
            bytes: [0xff, 0xd8],
            filename: 'selfie.jpg',
          ),
        ).called(1);
        verify(() => repository.punch(location, selfieFileId: 'f1')).called(1);
      },
    );

    blocTest<PunchBloc, PunchState>(
      'a failed selfie upload sends no punch',
      setUp: () => when(
        () => files.upload(
          any(),
          bytes: any(named: 'bytes'),
          filename: any(named: 'filename'),
        ),
      ).thenThrow(const ApiFailure('الملف كبير', statusCode: 400)),
      build: () => PunchBloc(repository, locations, files),
      act: (bloc) => bloc.add(const PunchRequested(selfie: [0xff])),
      expect: () => const [
        PunchLocating(),
        PunchSubmitting(),
        PunchFailed(ApiFailure('الملف كبير', statusCode: 400)),
      ],
      verify: (_) => verifyNever(
        () => repository.punch(any(), selfieFileId: any(named: 'selfieFileId')),
      ),
    );

    blocTest<PunchBloc, PunchState>(
      'no location means nothing is sent',
      setUp: () => when(
        locations.current,
      ).thenThrow(const UnexpectedFailure('إذن الموقع مغلق')),
      build: () => PunchBloc(repository, locations, files),
      act: (bloc) => bloc.add(const PunchRequested()),
      expect: () => const [
        PunchLocating(),
        PunchFailed(UnexpectedFailure('إذن الموقع مغلق')),
      ],
      verify: (_) => verifyNever(
        () => repository.punch(any(), selfieFileId: any(named: 'selfieFileId')),
      ),
    );

    blocTest<PunchBloc, PunchState>(
      'shows the reason the server refused',
      setUp: () => when(
        () => repository.punch(any(), selfieFileId: any(named: 'selfieFileId')),
      ).thenThrow(const ApiFailure('أنت خارج نطاق الفرع', statusCode: 403)),
      build: () => PunchBloc(repository, locations, files),
      act: (bloc) => bloc.add(const PunchRequested()),
      expect: () => const [
        PunchLocating(),
        PunchSubmitting(),
        PunchFailed(ApiFailure('أنت خارج نطاق الفرع', statusCode: 403)),
      ],
    );

    blocTest<PunchBloc, PunchState>(
      'a second tap during a punch is ignored',
      setUp: () => punchAnswers(() async {
        await Future<void>.delayed(const Duration(milliseconds: 150));
        return today;
      }),
      build: () => PunchBloc(repository, locations, files),
      act: (bloc) async {
        bloc.add(const PunchRequested());
        await Future<void>.delayed(const Duration(milliseconds: 20));
        bloc.add(const PunchRequested());
      },
      wait: const Duration(milliseconds: 250),
      verify: (_) => verify(
        () => repository.punch(any(), selfieFileId: any(named: 'selfieFileId')),
      ).called(1),
    );
  });

  group('mapper', () {
    test('reads the response of /attendance/me/today', () {
      final parsed = todayFromJson({
        'date': '2026-10-31',
        'status': 'late',
        'checkIn': '2026-10-31T06:15:00.000Z',
        'checkOut': null,
        'minutes': 0,
        'lateMinutes': 15,
        'holidayName': null,
        'shift': {'name': 'صباحي', 'startTime': '09:00', 'endTime': '17:00'},
        'punches': ['2026-10-31T06:15:00.000Z'],
        'mobilePunch': {
          'allowed': false,
          'blockedReason': 'راجع إدارة شركتك',
          'branchName': 'الرئيسي',
        },
      });

      expect(parsed.status, AttendanceStatus.late);
      expect(parsed.hasCheckedIn, isTrue);
      expect(parsed.punches, hasLength(1));
      expect(parsed.shift?.name, 'صباحي');
      expect(parsed.mobilePunch.allowed, isFalse);
      expect(parsed.mobilePunch.blockedReason, 'راجع إدارة شركتك');
      expect(parsed.mobilePunch.selfie, SelfieMode.off);
    });

    test('reads a split shift, today\'s own times and the selfie policy', () {
      final parsed = todayFromJson({
        'date': '2026-10-31',
        'shift': {
          'name': 'مقسّمة',
          'startTime': '08:00:00',
          'endTime': '12:00:00',
          'secondStart': '16:00:00',
          'secondEnd': '20:00:00',
          'times': '08:00-12:00 / 16:00-20:00',
        },
        'mobilePunch': {'allowed': true, 'selfie': 'required'},
      });

      expect(parsed.shift?.secondStart, '16:00');
      expect(parsed.shift?.secondEnd, '20:00');
      expect(parsed.shift?.label, '08:00-12:00 / 16:00-20:00');
      expect(parsed.mobilePunch.selfie, SelfieMode.required);
    });

    test('a split shift without the server text still shows both parts', () {
      const shift = ShiftInfo(
        name: 'مقسّمة',
        startTime: '08:00',
        endTime: '12:00',
        secondStart: '16:00',
        secondEnd: '20:00',
      );

      expect(shift.label, '08:00 - 12:00 / 16:00 - 20:00');
    });

    test('an unknown selfie mode falls back to off', () {
      expect(SelfieMode.parse('camera'), SelfieMode.off);
      expect(SelfieMode.parse(null), SelfieMode.off);
    });

    test('a single punch is not a check-out too', () {
      const punch = '2026-10-31T06:15:00.000Z';
      final parsed = todayFromJson({
        'date': '2026-10-31',
        'status': 'incomplete',
        'checkIn': punch,
        'checkOut': punch,
      });

      expect(parsed.hasCheckedIn, isTrue);
      expect(parsed.checkOut, isNull);
    });

    test('shift times drop the seconds the database returns', () {
      final parsed = todayFromJson({
        'date': '2026-10-31',
        'shift': {
          'name': 'صباحي',
          'startTime': '09:00:00',
          'endTime': '17:00:00',
        },
      });

      expect(parsed.shift?.startTime, '09:00');
      expect(parsed.shift?.endTime, '17:00');
    });

    test('shows the newest day first', () {
      final report = monthFromJson({
        'month': 10,
        'year': 2026,
        'dailyBreakdown': [
          {'date': '2026-10-01', 'status': 'present'},
          {'date': '2026-10-02', 'status': 'absent'},
        ],
      });

      expect(report.days.first.date, DateTime.utc(2026, 10, 2));
    });

    test('every status the server can send has a label and a tone', () {
      const serverValues = [
        'present',
        'late',
        'early_leave',
        'late_and_early_leave',
        'incomplete',
        'absent',
        'on_leave',
        'on_mission',
        'off_day',
        'holiday',
        'unclassified',
        'not_employed',
      ];
      final parsed = serverValues.map(AttendanceStatus.parse).toSet();

      expect(parsed, hasLength(serverValues.length));
      expect(parsed.map((status) => status.tone), isNotEmpty);
    });
  });

  group('MonthCursor', () {
    test('crosses the year boundary', () {
      final cursor = MonthCursor(DateTime(2026))..shift(-1);

      expect(cursor.month, 12);
      expect(cursor.year, 2025);
    });
  });

  test('formatMinutes reads as hours and minutes', () {
    expect(formatMinutes(0), '0 د');
    expect(formatMinutes(45), '45 د');
    expect(formatMinutes(120), '2 س');
    expect(formatMinutes(510), '8 س 30 د');
  });
}
