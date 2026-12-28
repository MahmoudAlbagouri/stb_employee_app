import 'payslip.dart';

abstract interface class PayslipsRepository {
  /// قسائم الموظف، الأحدث أولاً.
  Future<List<PayslipSummary>> list();

  Future<PayslipDetail> detail(String id);

  /// القسيمة ملف PDF بشعار الشركة.
  Future<List<int>> pdf(String id);
}
