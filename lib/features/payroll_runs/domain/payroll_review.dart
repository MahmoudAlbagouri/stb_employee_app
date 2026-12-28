import 'package:decimal/decimal.dart';
import 'package:equatable/equatable.dart';

/// مراجعة مسودة قبل صرفها: ما تغيّر عن الشهر السابق وما يحتاج نظراً. لا تمنع
/// الصرف: القرار لصاحبه.
class PayrollReview extends Equatable {
  const PayrollReview({
    this.previousNet,
    this.difference,
    this.changes = const [],
    this.issues = const [],
    this.outside = const [],
    this.pendingRequests = 0,
  });

  /// `null`: لا مسير للشهر السابق نقارن به
  final Decimal? previousNet;
  final Decimal? difference;

  /// الأكبر فرقاً أولاً
  final List<PayrollChange> changes;
  final List<PayrollIssue> issues;

  /// نشطون بلا أي مسير هذا الشهر
  final List<String> outside;

  /// معلّق يخص الشهر: اعتماده بعد الصرف لا يدخله
  final int pendingRequests;

  /// ما يُحل قبل الصرف
  int get blockers =>
      issues.where((issue) => issue.severity == IssueSeverity.danger).length;

  @override
  List<Object?> get props => [
    previousNet,
    difference,
    changes,
    issues,
    outside,
    pendingRequests,
  ];
}

enum PayrollChangeKind { up, down, joined, left }

class PayrollChange extends Equatable {
  const PayrollChange({
    required this.name,
    required this.kind,
    required this.difference,
    this.reasons = const [],
  });

  final String name;
  final PayrollChangeKind kind;
  final Decimal difference;

  /// أسماء ما غيّر صافيه: المكافآت، الغياب…
  final List<String> reasons;

  @override
  List<Object?> get props => [name, kind, difference, reasons];
}

enum IssueSeverity { danger, warning, info }

class PayrollIssue extends Equatable {
  const PayrollIssue({
    required this.name,
    required this.detail,
    required this.severity,
  });

  final String name;
  final String detail;
  final IssueSeverity severity;

  @override
  List<Object?> get props => [name, detail, severity];
}
