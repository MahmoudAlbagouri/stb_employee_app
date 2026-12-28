import 'package:decimal/decimal.dart';
import 'package:equatable/equatable.dart';
import 'package:stb_core/utils/json.dart';

/// هل يحق له التقديم الآن (مهلة ما بعد الالتحاق).
class RequestEligibility extends Equatable {
  const RequestEligibility({
    required this.eligible,
    this.days = 0,
    this.availableFrom,
  });

  factory RequestEligibility.fromJson(JsonMap json) => RequestEligibility(
    eligible: json['eligible'] != false,
    days: json.integer('days'),
    availableFrom: json.day('availableFrom'),
  );

  final bool eligible;
  final int days;
  final DateTime? availableFrom;

  @override
  List<Object?> get props => [eligible, days, availableFrom];
}

/// ما يحق اقتراضه الآن ولماذا (`LoanLimits` في الباك إند).
class LoanLimits extends Equatable {
  const LoanLimits({
    required this.eosAccrued,
    required this.outstanding,
    required this.available,
    required this.enforced,
    required this.debtPercent,
    required this.monthlyCap,
    required this.monthlyRoom,
    required this.minAmount,
    required this.minInstallments,
  });

  factory LoanLimits.fromJson(JsonMap json) => LoanLimits(
    eosAccrued: json.money('eosAccrued'),
    outstanding: json.money('outstanding'),
    available: json.money('available'),
    enforced: json.flag('enforced'),
    debtPercent: json.money('debtPercent'),
    monthlyCap: json.money('monthlyCap'),
    monthlyRoom: json.money('monthlyRoom'),
    minAmount: json.money('minAmount'),
    minInstallments: json.integer('minInstallments', 2),
  );

  /// مكافأة نهاية خدمته لو انتهت اليوم
  final Decimal eosAccrued;

  /// المتبقي على قروضه القائمة والمعلّقة
  final Decimal outstanding;

  /// ما بقي من سقف نهاية الخدمة
  final Decimal available;

  /// السقف مفعّل، وقانون الدولة يُراكم له مكافأة
  final bool enforced;

  final Decimal debtPercent;

  /// أقصى خصم شهري للسلف والقروض معاً، وما بقي منه لقسط جديد
  final Decimal monthlyCap;
  final Decimal monthlyRoom;

  /// أقل قرض في الشركة؛ صفر = أي مبلغ
  final Decimal minAmount;
  final int minInstallments;

  /// أقل عدد أقساط يتسع له راتبه؛ `null` = لا يتسع لأقساط جديدة
  int? installmentsFor(Decimal amount) {
    if (monthlyRoom <= Decimal.zero) return null;
    final months = (amount / monthlyRoom)
        .toDecimal(scaleOnInfinitePrecision: 6)
        .ceil()
        .toBigInt()
        .toInt();
    return months < minInstallments ? minInstallments : months;
  }

  @override
  List<Object?> get props => [
    eosAccrued,
    outstanding,
    available,
    enforced,
    debtPercent,
    monthlyCap,
    monthlyRoom,
    minAmount,
    minInstallments,
  ];
}

/// عدد ما ينتظر قراري، وطلباتي المعلّقة، ومن تحتي في الهيكل.
class RequestCounts extends Equatable {
  const RequestCounts({this.inbox = 0, this.mine = 0, this.team = 0});

  factory RequestCounts.fromJson(JsonMap json) => RequestCounts(
    inbox: json.integer('inbox'),
    mine: json.integer('mine'),
    team: json.integer('team'),
  );

  final int inbox;
  final int mine;
  final int team;

  @override
  List<Object?> get props => [inbox, mine, team];
}
