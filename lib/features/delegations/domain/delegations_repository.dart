import 'delegation.dart';

abstract interface class DelegationsRepository {
  /// ما فُوّض لي وما فُوّض من صلاحياتي.
  Future<List<Delegation>> mine();

  /// كل تفويضات الشركة (صلاحية اعتماد الإجازات).
  Future<List<Delegation>> all();

  Future<void> revoke(String id);

  Future<SubstituteOptions> substitutes({
    required String employeeId,
    required DateTime from,
    required DateTime to,
  });
}
