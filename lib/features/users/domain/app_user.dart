import 'package:equatable/equatable.dart';

/// حالة حساب الدخول. غير النشط لا يدخل، وجلساته تنتهي لحظة إيقافه.
enum AccountStatus {
  active('نشط'),
  inactive('موقوف'),
  suspended('معلّق');

  const AccountStatus(this.label);

  final String label;

  static AccountStatus parse(String? value) =>
      values.firstWhere((s) => s.name == value, orElse: () => inactive);
}

class AppUser extends Equatable {
  const AppUser({
    required this.id,
    required this.username,
    required this.email,
    required this.status,
    required this.isCompanyAdmin,
    this.roleName,
    this.branches = const [],
  });

  final String id;
  final String username;
  final String email;
  final AccountStatus status;

  /// مدير الشركة: كل الصلاحيات وكل الفروع
  final bool isCompanyAdmin;
  final String? roleName;

  /// فارغة = كل الفروع
  final List<String> branches;

  bool get isActive => status == AccountStatus.active;

  AppUser withStatus(AccountStatus status) => AppUser(
    id: id,
    username: username,
    email: email,
    status: status,
    isCompanyAdmin: isCompanyAdmin,
    roleName: roleName,
    branches: branches,
  );

  @override
  List<Object?> get props => [id, status, roleName, branches];
}

abstract interface class UsersRepository {
  Future<List<AppUser>> users();

  /// الإيقاف ينهي كل جلساته على السيرفر فوراً.
  Future<void> setStatus(String id, AccountStatus status);
}
