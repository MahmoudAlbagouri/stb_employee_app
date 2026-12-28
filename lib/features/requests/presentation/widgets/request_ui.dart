import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:stb_core/format/arabic_plural.dart';
import 'package:stb_core/format/company_format.dart';
import 'package:stb_core/theme/stb_colors.dart';
import 'package:stb_core/widgets/stb_tone.dart';

import '../../../../core/routing/app_routes.dart';
import '../../domain/attendance_request.dart';
import '../../domain/request_item.dart';

extension RequestKindUi on RequestKind {
  IconData get icon => switch (this) {
    RequestKind.leave => LucideIcons.calendarDays,
    RequestKind.advance => LucideIcons.handCoins,
    RequestKind.loan => LucideIcons.landmark,
    RequestKind.resignation => LucideIcons.userMinus,
    RequestKind.attendance => LucideIcons.fingerprint,
    RequestKind.bonus => LucideIcons.gift,
    RequestKind.deduction => LucideIcons.circleMinus,
  };

  Color color(BuildContext context) {
    final colors = context.colors;
    return switch (this) {
      RequestKind.leave => colors.accent,
      RequestKind.advance => colors.success,
      RequestKind.loan => colors.warning,
      RequestKind.resignation || RequestKind.deduction => colors.danger,
      RequestKind.bonus || RequestKind.attendance => colors.info,
    };
  }

  /// نموذج طلب جديد من هذا النوع؛ `null` = لا يُطلب من التطبيق.
  String? get newRoute => switch (this) {
    RequestKind.leave => AppRoutes.newLeave,
    RequestKind.advance => AppRoutes.newAdvance,
    RequestKind.loan => AppRoutes.newLoan,
    RequestKind.resignation => AppRoutes.newResignation,
    RequestKind.attendance => AppRoutes.newAttendance,
    RequestKind.bonus || RequestKind.deduction => null,
  };
}

extension RequestStatusUi on RequestStatus {
  StbTone get tone => switch (this) {
    RequestStatus.pending => StbTone.warning,
    RequestStatus.approved ||
    RequestStatus.paid ||
    RequestStatus.completed => StbTone.success,
    RequestStatus.active => StbTone.info,
    RequestStatus.rejected => StbTone.danger,
    RequestStatus.cancelled => StbTone.neutral,
  };
}

extension RequestItemUi on RequestItem {
  String title(CompanyFormat fmt) {
    final money = amount == null ? '' : ' ${fmt.money(amount!)}';
    return switch (kind) {
      RequestKind.leave => 'إجازة ${detail ?? ''}'.trim(),
      RequestKind.resignation => 'طلب استقالة',
      RequestKind.attendance =>
        AttendanceRequestType.parse(detail)?.label ?? kind.label,
      _ => '${kind.label}$money',
    };
  }

  String subtitle(CompanyFormat fmt) => switch (kind) {
    RequestKind.leave =>
      '${fmt.shortDay(startDate)} ← ${fmt.shortDay(endDate)}'
          ' · ${daysLabel(days)}',
    RequestKind.advance => 'السداد: ${fmt.day(startDate)}',
    RequestKind.loan =>
      '${installmentsCount ?? 0} قسط · يبدأ ${fmt.day(startDate)}',
    RequestKind.resignation => 'آخر يوم عمل: ${fmt.day(endDate)}',
    RequestKind.attendance => [
      if (startDate != endDate && endDate != null)
        '${fmt.shortDay(startDate)} ← ${fmt.shortDay(endDate)}'
      else
        fmt.day(startDate),
      if (installmentsCount != null) '$installmentsCount دقيقة',
    ].join(' · '),
    RequestKind.bonus => 'تُصرف ${fmt.day(startDate)}',
    RequestKind.deduction => 'يبدأ ${fmt.day(startDate)}',
  };
}
