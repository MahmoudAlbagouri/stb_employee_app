import 'package:stb_core/state/resource_cubit.dart';

import '../../domain/request_detail.dart';
import '../../domain/request_item.dart';
import '../../domain/requests_repository.dart';

class RequestDetailCubit extends ResourceCubit<RequestDetail> {
  RequestDetailCubit(RequestsRepository repository, RequestKind kind, String id)
    : super(() => repository.detail(kind, id));
}
