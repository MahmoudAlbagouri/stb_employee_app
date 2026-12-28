import 'package:decimal/decimal.dart';
import 'package:equatable/equatable.dart';

/// فاتورة شراء مسودة تنتظر الاعتماد: لم تدخل بضاعتها المخزن بعد.
class PurchaseDraft extends Equatable {
  const PurchaseDraft({
    required this.id,
    required this.number,
    required this.supplier,
    required this.warehouse,
    required this.total,
    required this.linesCount,
    this.invoiceDate,
    this.supplierReference,
    this.note,
  });

  final String id;
  final String number;
  final String supplier;
  final String warehouse;
  final Decimal total;
  final int linesCount;
  final DateTime? invoiceDate;

  /// رقم فاتورة المورد
  final String? supplierReference;
  final String? note;

  @override
  List<Object?> get props => [id, total, linesCount];
}

class PurchaseLine {
  const PurchaseLine({
    required this.product,
    required this.unit,
    required this.quantity,
    required this.unitPrice,
    required this.total,
  });

  final String product;
  final String unit;
  final num quantity;
  final Decimal unitPrice;
  final Decimal total;
}

class PurchaseDraftDetail {
  const PurchaseDraftDetail({
    required this.draft,
    required this.lines,
    required this.subtotal,
    required this.discountTotal,
    required this.taxTotal,
  });

  final PurchaseDraft draft;
  final List<PurchaseLine> lines;
  final Decimal subtotal;
  final Decimal discountTotal;
  final Decimal taxTotal;
}

abstract interface class PurchasesRepository {
  /// المسودات، الأحدث أولاً
  Future<List<PurchaseDraft>> drafts();

  Future<int> draftsCount();

  Future<PurchaseDraftDetail> draft(String id);

  /// الاعتماد: تدخل البضاعة المخزن ويُحدَّث متوسط التكلفة ويُستحق للمورد.
  Future<void> approve(String id);
}
