import 'package:decimal/decimal.dart';

/// لوحة الشركة (`GET /dashboard/overview`): كل قسم يغيب (null) إن لم تشمله
/// صلاحية المستخدم أو باقة الشركة. السيرفر يقرر، والشاشة تعرض ما وصل.
class DashboardOverview {
  const DashboardOverview({
    required this.from,
    required this.to,
    required this.days,
    required this.branchId,
    required this.branches,
    this.sales,
    this.purchasing,
    this.inventory,
    this.hr,
    this.attendance,
  });

  /// الفترة بأيام الشركة، والطرفان مشمولان
  final DateTime from;
  final DateTime to;
  final int days;

  /// الفرع المختار، أو null لكل الفروع
  final String? branchId;
  final List<NamedId> branches;

  final SalesOverview? sales;
  final PurchasingOverview? purchasing;
  final InventoryOverview? inventory;
  final HrOverview? hr;
  final AttendanceToday? attendance;

  bool get isEmpty =>
      sales == null &&
      purchasing == null &&
      inventory == null &&
      hr == null &&
      attendance == null;
}

class NamedId {
  const NamedId(this.id, this.name);

  final String id;
  final String name;
}

/// اسم ومبلغ، وعدد إن وُجد (فواتير، كمية، موظفون).
class NamedAmount {
  const NamedAmount(this.name, this.total, {this.count});

  final String name;
  final Decimal total;
  final num? count;
}

class DailySales {
  const DailySales(this.date, this.total);

  final DateTime date;
  final Decimal total;
}

class SalesOverview {
  const SalesOverview({
    required this.total,
    required this.previousTotal,
    required this.invoices,
    required this.previousInvoices,
    required this.subtotal,
    required this.grossProfit,
    required this.previousGrossProfit,
    required this.returnsTotal,
    required this.receivables,
    required this.daily,
    required this.previousDaily,
    required this.byHour,
    required this.byCategory,
    required this.paymentMethods,
    required this.topProducts,
    required this.topCustomers,
    required this.topDebtors,
    required this.branches,
    this.cashiers,
    this.openShifts,
  });

  final Decimal total;
  final Decimal previousTotal;
  final int invoices;
  final int previousInvoices;
  final Decimal subtotal;
  final Decimal grossProfit;
  final Decimal previousGrossProfit;
  final Decimal returnsTotal;

  /// ما على العملاء الآن، لا يتقيد بالفترة
  final Decimal receivables;
  final List<DailySales> daily;

  /// الفترة السابقة يوماً بيوم، بطول [daily] وترتيبه
  final List<Decimal> previousDaily;

  /// 24 خانة: مبيعات كل ساعة بتوقيت الشركة
  final List<Decimal> byHour;
  final List<NamedAmount> byCategory;
  final List<NamedAmount> paymentMethods;
  final List<NamedAmount> topProducts;
  final List<NamedAmount> topCustomers;
  final List<NamedAmount> topDebtors;
  final List<NamedAmount> branches;

  /// null إن لم تشمل الباقة نقاط البيع
  final List<NamedAmount>? cashiers;
  final int? openShifts;

  /// هامش الربح من المبيعات قبل الضريبة، بالنسبة المئوية
  double? get marginPercent => subtotal == Decimal.zero
      ? null
      : (grossProfit / subtotal).toDouble() * 100;
}

class PurchasingOverview {
  const PurchasingOverview({
    required this.total,
    required this.previousTotal,
    required this.invoices,
    required this.payables,
    required this.topSuppliers,
  });

  final Decimal total;
  final Decimal previousTotal;
  final int invoices;

  /// المستحق للموردين حتى الآن
  final Decimal payables;
  final List<NamedAmount> topSuppliers;
}

class LowStockItem {
  const LowStockItem({
    required this.product,
    required this.warehouse,
    required this.quantity,
    required this.minQuantity,
  });

  final String product;
  final String warehouse;
  final num quantity;
  final num minQuantity;
}

class InventoryOverview {
  const InventoryOverview({
    required this.value,
    required this.items,
    required this.low,
    required this.negative,
    required this.lowStock,
  });

  final Decimal value;
  final int items;
  final int low;
  final int negative;
  final List<LowStockItem> lowStock;
}

class PayrollRunTotal {
  const PayrollRunTotal({
    required this.month,
    required this.year,
    required this.total,
    required this.paid,
  });

  final int month;
  final int year;
  final Decimal total;
  final bool paid;
}

class HrOverview {
  const HrOverview({
    required this.active,
    required this.inactive,
    required this.departments,
    required this.branches,
    required this.pending,
    required this.contractsEnding,
    required this.residencyExpiring,
    required this.onLeaveToday,
    required this.newHires,
    this.payroll,
  });

  final int active;
  final int inactive;

  /// الموظفون النشطون حسب القسم (العدد في [NamedAmount.count])
  final List<NamedAmount> departments;
  final List<NamedAmount> branches;

  /// الطلبات المعلقة بأنواعها: إجازات، سلف، قروض، مكافآت، خصومات
  final Map<String, int> pending;

  /// ما يحتاج متابعة خلال 30 يوماً
  final int contractsEnding;
  final int residencyExpiring;
  final int onLeaveToday;
  final int newHires;

  /// آخر المسيرات، الأقدم أولاً. null بلا صلاحية عرضها أو مع اختيار فرع
  final List<PayrollRunTotal>? payroll;

  int get pendingTotal => pending.values.fold(0, (sum, n) => sum + n);
}

class AttendanceToday {
  const AttendanceToday({
    required this.present,
    required this.late,
    required this.onLeave,
    required this.absent,
  });

  final int present;
  final int late;
  final int onLeave;
  final int absent;

  int get total => present + late + onLeave + absent;
}
