import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:stb_core/state/paged_cubit.dart';

Paged<int> _page(int number, int of) =>
    Paged(items: [number], page: number, totalPages: of, total: of);

void main() {
  test(
    'a refresh during loading more is not mixed with the old page',
    () async {
      final gate = Completer<void>();
      var version = 0;
      final cubit = PagedCubit<int>((number) async {
        if (number == 2) await gate.future;
        return number == 1 ? _page(++version * 10, 3) : _page(number, 3);
      });
      await cubit.load();
      final more = cubit.loadMore();
      await cubit.refresh();
      gate.complete();
      await more;

      expect(cubit.state.dataOrNull!.items, [20]);
      await cubit.close();
    },
  );

  test('a failed page keeps what is shown and can be retried', () async {
    var fail = true;
    final cubit = PagedCubit<int>((number) async {
      if (number == 2 && fail) throw StateError('offline');
      return _page(number, 2);
    });
    await cubit.load();
    await cubit.loadMore();
    expect(cubit.state.dataOrNull!.items, [1]);

    fail = false;
    await cubit.loadMore();
    expect(cubit.state.dataOrNull!.items, [1, 2]);
    await cubit.close();
  });

  test('reads the server envelope', () {
    final page = Paged.fromJson({
      'data': [
        {'id': 'a'},
      ],
      'total': 41,
      'page': 2,
      'totalPages': 3,
    }, (json) => json['id'] as String);
    expect(page.items, ['a']);
    expect(page.hasMore, isTrue);
  });
}
