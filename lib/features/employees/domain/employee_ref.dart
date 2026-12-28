import 'package:equatable/equatable.dart';
import 'package:stb_core/utils/json.dart';

import 'employee_file.dart';

/// موظف في قائمة اختيار: لتسجيل طلب عنه، أو لرسالة تصله.
class EmployeeRef extends Equatable {
  const EmployeeRef({
    required this.id,
    required this.name,
    this.code,
    this.jobTitle,
    this.departmentName,
    this.photoUrl,
    this.phone,
    this.hasAccount = false,
  });

  factory EmployeeRef.fromJson(JsonMap json) => EmployeeRef(
    id: json.str('id'),
    name: json.str('fullName'),
    code: json.strOrNull('employeeCode'),
    jobTitle: json.strOrNull('jobTitle'),
    departmentName: json.mapOrNull('department')?.strOrNull('name'),
    photoUrl: json.mapOrNull('photo')?.strOrNull('url'),
    phone: json.strOrNull('phone'),
    hasAccount: json.mapOrNull('user') != null,
  );

  final String id;
  final String name;
  final String? code;
  final String? jobTitle;
  final String? departmentName;
  final String? photoUrl;
  final String? phone;

  /// بلا حساب دخول: لا تصله الرسائل
  final bool hasAccount;

  String get subtitle => [?jobTitle, ?departmentName].join(' · ');

  bool matches(String query) {
    final text = query.trim().toLowerCase();
    return text.isEmpty ||
        [
          name,
          ?code,
          ?phone,
          ?jobTitle,
          ?departmentName,
        ].any((field) => field.toLowerCase().contains(text));
  }

  @override
  List<Object?> get props => [
    id,
    name,
    code,
    jobTitle,
    departmentName,
    photoUrl,
    phone,
    hasAccount,
  ];
}

abstract interface class EmployeesRepository {
  /// الموظفون النشطون في فروع المستخدم.
  Future<List<EmployeeRef>> active();

  /// ملف موظف بصلاحية عرض الموظفين.
  Future<EmployeeFile> file(String id);
}
