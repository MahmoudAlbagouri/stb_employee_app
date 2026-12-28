/// حالة يوم الحضور — نفس قيم `AttendanceStatus` في `attendance-days.ts`.
enum AttendanceStatus {
  present('حاضر'),
  late('متأخر'),
  earlyLeave('انصراف مبكر'),
  lateAndEarlyLeave('تأخير وانصراف مبكر'),
  incomplete('بصمة واحدة'),
  absent('غائب'),
  onLeave('في إجازة'),
  onMission('في مأمورية'),
  offDay('راحة'),
  holiday('عطلة'),
  unclassified('حاضر'),
  notEmployed('قبل الالتحاق');

  const AttendanceStatus(this.label);

  final String label;

  static AttendanceStatus parse(String? value) => switch (value) {
    'present' => present,
    'late' => late,
    'early_leave' => earlyLeave,
    'late_and_early_leave' => lateAndEarlyLeave,
    'incomplete' => incomplete,
    'on_leave' => onLeave,
    'on_mission' => onMission,
    'off_day' => offDay,
    'holiday' => holiday,
    'unclassified' => unclassified,
    'not_employed' => notEmployed,
    _ => absent,
  };
}
