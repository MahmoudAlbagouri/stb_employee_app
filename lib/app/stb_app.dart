import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:stb_core/di/service_locator.dart';
import 'package:stb_core/network/connectivity_cubit.dart';
import 'package:stb_core/theme/stb_theme.dart';
import 'package:stb_core/theme/stb_theme_crossfade.dart';
import 'package:stb_core/theme/theme_cubit.dart';

import '../core/device/app_lock.dart';
import '../features/auth/presentation/bloc/auth_bloc.dart';
import 'app_lock_gate.dart';
import 'router/app_router.dart';
import 'session_scope.dart';

/// جذر التطبيق: عربي من اليمين لليسار، بثيمي الهوية.
class StbApp extends StatefulWidget {
  const StbApp({super.key});

  @override
  State<StbApp> createState() => _StbAppState();
}

class _StbAppState extends State<StbApp> {
  late final AuthBloc _authBloc = getIt<AuthBloc>()..add(const AuthStarted());
  late final GoRouter _router = buildRouter(_authBloc);

  @override
  void dispose() {
    _router.dispose();
    _authBloc.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider.value(value: _authBloc),
        BlocProvider(create: (_) => getIt<ThemeCubit>()),
        BlocProvider(create: (_) => getIt<ConnectivityCubit>()),
        BlocProvider.value(value: getIt<AppLockCubit>()),
      ],
      child: BlocBuilder<ThemeCubit, ThemeMode>(
        builder: (context, themeMode) => MaterialApp.router(
          title: 'STB',
          debugShowCheckedModeBanner: false,
          routerConfig: _router,
          theme: StbTheme.light,
          darkTheme: StbTheme.dark,
          themeMode: themeMode,
          // لا lerp للثيم كل إطار (يعيد بناء الشجرة كلها): المزج في StbThemeCrossfade
          themeAnimationStyle: AnimationStyle.noAnimation,
          locale: const Locale('ar'),
          supportedLocales: const [Locale('ar')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          // تكبير الخط محترم حتى حد: بعده لا تتسع الكروت والشريط السفلي
          builder: (context, child) => MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.2,
            child: StbThemeCrossfade(
              child: AppLockGate(
                child: SessionScope(child: child ?? const SizedBox.shrink()),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
