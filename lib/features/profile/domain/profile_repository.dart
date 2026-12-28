import 'employee_profile.dart';

abstract interface class ProfileRepository {
  Future<EmployeeProfile> me();
}
