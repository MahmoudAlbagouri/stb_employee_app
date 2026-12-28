import 'package:stb_core/widgets/stb_badge.dart';
import 'package:stb_core/widgets/stb_tone.dart';

import '../../domain/attendance_status.dart';

extension AttendanceStatusUi on AttendanceStatus {
  StbTone get tone => switch (this) {
    AttendanceStatus.present ||
    AttendanceStatus.unclassified => StbTone.success,
    AttendanceStatus.late ||
    AttendanceStatus.earlyLeave ||
    AttendanceStatus.lateAndEarlyLeave ||
    AttendanceStatus.incomplete => StbTone.warning,
    AttendanceStatus.absent => StbTone.danger,
    AttendanceStatus.onLeave || AttendanceStatus.onMission => StbTone.info,
    AttendanceStatus.offDay ||
    AttendanceStatus.holiday ||
    AttendanceStatus.notEmployed => StbTone.neutral,
  };

  /// شارته في يوم: بصمة واحدة اليوم = حضر ولم ينصرف بعد، لا نسيان بصمة.
  StbBadge badge({required bool isToday}) =>
      isToday && this == AttendanceStatus.incomplete
      ? const StbBadge(label: 'في الدوام', tone: StbTone.success)
      : StbBadge(label: label, tone: tone);
}

/// `8 س 30 د` — المدد تُعرض بالساعات والدقائق.
String formatMinutes(int minutes) {
  if (minutes <= 0) return '0 د';
  final hours = minutes ~/ 60;
  final rest = minutes % 60;
  if (hours == 0) return '$rest د';
  return rest == 0 ? '$hours س' : '$hours س $rest د';
}
