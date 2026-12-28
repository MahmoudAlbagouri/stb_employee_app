import 'package:decimal/decimal.dart';
import 'package:equatable/equatable.dart';

/// أرقام الشركة السريعة للمالك والمديرين. كل قسم `null` إن كان خارج الباقة أو
/// بلا صلاحية عرض — القرار من السيرفر.
class CompanyOverview extends Equatable {
  const CompanyOverview({
    this.recentSales,
    this.salesInvoices,
    this.activeEmployees,
    this.presentToday,
    this.lateToday,
    this.absentToday,
    this.onLeaveToday,
  });

  final Decimal? recentSales;
  final int? salesInvoices;
  final int? activeEmployees;
  final int? presentToday;
  final int? lateToday;
  final int? absentToday;
  final int? onLeaveToday;

  bool get isEmpty =>
      recentSales == null && activeEmployees == null && presentToday == null;

  @override
  List<Object?> get props => [
    recentSales,
    salesInvoices,
    activeEmployees,
    presentToday,
    lateToday,
    absentToday,
    onLeaveToday,
  ];
}

abstract interface class CompanyOverviewRepository {
  Future<CompanyOverview> today();
}
