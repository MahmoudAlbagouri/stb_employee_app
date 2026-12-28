import 'hr_letter.dart';

abstract interface class HrLettersRepository {
  /// خطاباتي الصادرة (غير الملغاة)، الأحدث أولاً.
  Future<List<HrLetter>> mine();

  /// خطاب بمحتواه كما صدر.
  Future<HrLetter> detail(String id);

  /// إقرار باستلام إنذار (مرة واحدة؛ الإعادة لا تغيّر وقته).
  Future<HrLetter> acknowledge(String id);
}
