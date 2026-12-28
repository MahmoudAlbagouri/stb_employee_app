import 'package:equatable/equatable.dart';

/// تحويل خرج من مخزن ولم يُستلم بعد في المخزن الآخر.
class StockTransfer extends Equatable {
  const StockTransfer({
    required this.id,
    required this.number,
    required this.from,
    required this.to,
    required this.linesCount,
    this.sentAt,
    this.note,
  });

  final String id;
  final String number;
  final String from;
  final String to;
  final int linesCount;
  final DateTime? sentAt;
  final String? note;

  @override
  List<Object?> get props => [id, number, linesCount];
}

class TransferLine {
  const TransferLine({
    required this.productId,
    required this.product,
    required this.unit,
    required this.quantity,
  });

  final String productId;
  final String product;

  /// وحدة الأساس: الكميات بها
  final String unit;
  final num quantity;
}

class TransferDetail {
  const TransferDetail({required this.transfer, required this.lines});

  final StockTransfer transfer;
  final List<TransferLine> lines;
}

/// سبب عجز التحويل: مرآة TRANSFER_SHORTAGE_REASONS في السيرفر. يُحفظ على
/// السطر الناقص لتحليل الفاقد في النقل لاحقاً.
enum TransferShortageReason {
  damagedInTransit('damaged_in_transit', 'تلف في النقل'),
  lost('lost', 'فُقد في الطريق'),
  sentShort('sent_short', 'أُرسل ناقصاً'),
  theft('theft', 'سرقة'),
  other('other', 'سبب آخر');

  const TransferShortageReason(this.wire, this.label);

  final String wire;
  final String label;
}

abstract interface class TransfersRepository {
  /// ما ينتظر الاستلام في مخازن المستخدم
  Future<List<StockTransfer>> inTransit();

  Future<int> inTransitCount();

  Future<TransferDetail> transfer(String id);

  /// [received]: ما استُلم بكمية غير المرسلة فقط (العجز)؛ الباقي كاملاً.
  /// [shortageReason]: سبب العجز، يُسجَّل على كل سطر ناقص.
  Future<void> receive(
    String id, {
    Map<String, num> received = const {},
    TransferShortageReason? shortageReason,
  });
}
