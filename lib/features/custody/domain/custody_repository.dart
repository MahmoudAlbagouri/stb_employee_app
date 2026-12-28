import 'custody_item.dart';

abstract interface class CustodyRepository {
  /// عهدي: ما في عهدتي أولاً كما يرتبه السيرفر.
  Future<List<CustodyItem>> mine();

  /// إقرار باستلام عهدة (مرة واحدة؛ الإعادة لا تغيّر وقته).
  Future<CustodyItem> acknowledge(String id);
}
