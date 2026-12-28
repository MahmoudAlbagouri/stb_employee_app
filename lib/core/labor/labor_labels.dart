import 'package:stb_core/error/app_failure.dart';
import 'package:stb_core/network/api_client.dart';
import 'package:stb_core/utils/json.dart';

/// مسميات قانون العمل في دولة الشركة (الجنسية، وثيقة الوافد). الشاشة لا تتوقف
/// عليها: بدونها يُستعمل المسمى العام.
Future<JsonMap> fetchLaborLabels(ApiClient api) async {
  try {
    return (await api.getMap('/hr-settings/labor')).obj('labels');
  } on AppFailure {
    return const {};
  }
}
