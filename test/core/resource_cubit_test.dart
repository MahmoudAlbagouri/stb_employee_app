import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stb_core/error/app_failure.dart';
import 'package:stb_core/state/resource_cubit.dart';
import 'package:stb_core/state/resource_state.dart';
import 'package:stb_core/state/submit_cubit.dart';

void main() {
  const failure = NetworkFailure();

  group('ResourceCubit', () {
    blocTest<ResourceCubit<int>, ResourceState<int>>(
      'load shows loading then data',
      build: () => ResourceCubit(() async => 1),
      act: (cubit) => cubit.load(),
      expect: () => const [ResourceLoading<int>(), ResourceLoaded<int>(1)],
    );

    blocTest<ResourceCubit<int>, ResourceState<int>>(
      'a first load that fails shows the failure',
      build: () => ResourceCubit(() async => throw failure),
      act: (cubit) => cubit.load(),
      expect: () => const [
        ResourceLoading<int>(),
        ResourceFailed<int>(failure),
      ],
    );

    blocTest<ResourceCubit<int>, ResourceState<int>>(
      'a failed refresh keeps what is on screen',
      build: () {
        var calls = 0;
        return ResourceCubit(() async {
          calls += 1;
          if (calls == 2) throw failure;
          return 1;
        });
      },
      act: (cubit) async {
        await cubit.load();
        await cubit.refresh();
      },
      expect: () => const [
        ResourceLoading<int>(),
        ResourceLoaded<int>(1),
        ResourceLoaded<int>(1, refreshError: failure),
      ],
    );

    blocTest<ResourceCubit<int>, ResourceState<int>>(
      'a closed cubit ignores a late response',
      build: () => ResourceCubit(() async {
        await Future<void>.delayed(const Duration(milliseconds: 5));
        return 1;
      }),
      act: (cubit) async {
        final pending = cubit.load();
        await cubit.close();
        await pending;
      },
      expect: () => const [ResourceLoading<int>()],
    );
  });

  group('SubmitCubit', () {
    test('a double tap submits once', () async {
      final cubit = SubmitCubit();
      var calls = 0;
      Future<void> action() async {
        calls += 1;
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }

      await Future.wait([cubit.run(action), cubit.run(action)]);

      expect(calls, 1);
      expect(cubit.state.status, SubmitStatus.succeeded);
      await cubit.close();
    });

    test('never exposes a raw exception to the UI', () async {
      final cubit = SubmitCubit();

      await cubit.run(() async => throw StateError('internal'));

      expect(cubit.state.failure, isA<UnexpectedFailure>());
      await cubit.close();
    });
  });
}
