import 'package:stb_core/state/paged_cubit.dart';

import '../../domain/request_item.dart';
import '../../domain/requests_filter.dart';
import '../../domain/requests_repository.dart';

typedef RequestsPageFetch =
    Future<Paged<RequestItem>> Function(RequestsFilter filter, int page);

/// قائمة طلبات بفلاترها: كل تغيير في الفلتر يبدأ من أول صفحة.
class RequestsListCubit extends PagedCubit<RequestItem> {
  RequestsListCubit(RequestsPageFetch fetch) : this._(fetch, _FilterBox());

  RequestsListCubit._(RequestsPageFetch fetch, this._box)
    : super((page) => fetch(_box.value, page));

  final _FilterBox _box;

  RequestsFilter get filter => _box.value;

  Future<void> setFilter(RequestsFilter filter) async {
    if (filter == _box.value) return;
    _box.value = filter;
    await load();
  }
}

class _FilterBox {
  RequestsFilter value = const RequestsFilter();
}

/// طلباتي: تعيش بعمر الجلسة لتتشاركها الرئيسية والتبويب.
class MyRequestsCubit extends RequestsListCubit {
  MyRequestsCubit(RequestsRepository repository) : super(repository.mine);
}

/// كل ما أملك عرضه من طلبات الشركة.
class CompanyRequestsCubit extends RequestsListCubit {
  CompanyRequestsCubit(RequestsRepository repository) : super(repository.all);
}
