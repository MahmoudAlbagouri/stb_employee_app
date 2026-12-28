import 'package:decimal/decimal.dart';
import 'package:equatable/equatable.dart';
import 'package:stb_core/format/arabic_plural.dart';

/// أقسام «محتاج متابعة» كما يرتبها التطبيق.
enum FollowupSection {
  dates('مواعيد قريبة'),
  unpaid('معتمد ولم يُصرف'),
  missing('بيانات ناقصة');

  const FollowupSection(this.title);

  final String title;
}

/// أنواع المتابعة (`FollowupKind` في الباك إند). نوع جديد لا يعرفه التطبيق
/// يُتجاهل حتى يُحدَّث.
enum FollowupKind {
  residency('residency', FollowupSection.dates, 'انتهت أو قاربت'),
  contract('contract', FollowupSection.dates, 'عقود منتهية أو قاربت'),
  probation('probation', FollowupSection.dates, 'فترات تجربة تنتهي'),
  unpaidAdvance(
    'unpaid_advance',
    FollowupSection.unpaid,
    'سلف معتمدة لم تُصرف',
  ),
  unpaidBonus('unpaid_bonus', FollowupSection.unpaid, 'مكافآت حلّ موعد صرفها'),
  unpaidSettlement(
    'unpaid_settlement',
    FollowupSection.unpaid,
    'تسويات إجازات لم تُصرف',
  ),
  unpaidEos('unpaid_eos', FollowupSection.unpaid, 'نهاية خدمة لم تُصرف'),
  noContract('no_contract', FollowupSection.missing, 'موظفون بلا عقد'),
  noSalary('no_salary', FollowupSection.missing, 'موظفون بلا راتب مسجَّل'),
  noBankAccount(
    'no_bank_account',
    FollowupSection.missing,
    'تحويل بنكي بلا رقم حساب',
  ),
  incompleteFile('incomplete_file', FollowupSection.missing, 'ملفات ناقصة');

  const FollowupKind(this.wire, this.section, this.label);

  final String wire;
  final FollowupSection section;
  final String label;

  static FollowupKind? parse(String value) {
    for (final kind in values) {
      if (kind.wire == value) return kind;
    }
    return null;
  }
}

class FollowupItem extends Equatable {
  const FollowupItem({
    required this.id,
    required this.employeeId,
    required this.name,
    this.code,
    this.daysLeft,
    this.amount,
    this.missing = const [],
  });

  final String id;
  final String employeeId;
  final String name;
  final String? code;

  /// سالبة = مضى موعدها
  final int? daysLeft;
  final Decimal? amount;

  /// ما ينقص ملفه
  final List<String> missing;

  String get subtitle => missing.isEmpty ? code ?? '' : missing.join('، ');

  String? get dueLabel => switch (daysLeft) {
    null => null,
    0 => 'اليوم',
    final days when days < 0 => 'مضى ${daysLabel(-days)}',
    final days => 'باقي ${daysLabel(days)}',
  };

  @override
  List<Object?> get props => [id, employeeId, name, daysLeft, amount, missing];
}

class FollowupGroup extends Equatable {
  const FollowupGroup({
    required this.kind,
    required this.label,
    required this.total,
    required this.items,
  });

  final FollowupKind kind;
  final String label;

  /// العدد كله؛ [items] أول 50 منها
  final int total;
  final List<FollowupItem> items;

  @override
  List<Object?> get props => [kind, label, total, items];
}

class HrFollowup extends Equatable {
  const HrFollowup({required this.groups, this.payroll});

  final List<FollowupGroup> groups;

  /// مسير الشهر السابق إن لم يُصرف بعد
  final FollowupPayroll? payroll;

  bool get isEmpty => groups.isEmpty && payroll == null;

  int get total =>
      groups.fold(payroll == null ? 0 : 1, (sum, group) => sum + group.total);

  List<FollowupGroup> of(FollowupSection section) => [
    for (final kind in FollowupKind.values)
      if (kind.section == section)
        for (final group in groups)
          if (group.kind == kind) group,
  ];

  @override
  List<Object?> get props => [groups, payroll];
}

class FollowupPayroll extends Equatable {
  const FollowupPayroll({
    required this.month,
    required this.year,
    required this.isDraft,
  });

  final int month;
  final int year;

  /// مسودة لم تُصرف، وإلا لم يُعدّ أصلاً
  final bool isDraft;

  @override
  List<Object?> get props => [month, year, isDraft];
}

abstract interface class HrFollowupRepository {
  Future<HrFollowup> followup();
}
