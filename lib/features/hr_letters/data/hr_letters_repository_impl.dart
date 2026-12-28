import 'package:stb_core/network/api_client.dart';

import '../domain/hr_letter.dart';
import '../domain/hr_letters_repository.dart';

class HrLettersRepositoryImpl implements HrLettersRepository {
  const HrLettersRepositoryImpl(this._api);

  final ApiClient _api;

  @override
  Future<List<HrLetter>> mine() async =>
      (await _api.getList('/hr-letters/me')).map(HrLetter.fromJson).toList();

  @override
  Future<HrLetter> detail(String id) async =>
      HrLetter.fromJson(await _api.getMap('/hr-letters/me/$id'));

  @override
  Future<HrLetter> acknowledge(String id) async =>
      HrLetter.fromJson(await _api.postMap('/hr-letters/me/$id/acknowledge'));
}
