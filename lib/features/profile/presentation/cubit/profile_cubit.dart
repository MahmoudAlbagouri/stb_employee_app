import 'package:stb_core/state/resource_cubit.dart';

import '../../domain/employee_profile.dart';
import '../../domain/profile_repository.dart';

class ProfileCubit extends ResourceCubit<EmployeeProfile> {
  ProfileCubit(ProfileRepository repository) : super(repository.me);
}
