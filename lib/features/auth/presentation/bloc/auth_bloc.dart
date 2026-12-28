import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:stb_core/session/session.dart';
import 'package:stb_core/session/session_manager.dart';

import '../../../../core/access/capabilities.dart';
import '../../domain/auth_repository.dart';

part 'auth_event.dart';
part 'auth_state.dart';

/// مصدر حالة الدخول في التطبيق كله، ومنه يقرر الموجّه أي شاشة تظهر.
///
/// يستمع لـ `SessionManager` ولا يُخبَر بالدخول أو الخروج: أي تغيير في الجلسة
/// (دخول، تجديد يحمل صلاحية جديدة، جلسة رفضها السيرفر) يصل هنا من مكان واحد.
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc(this._repository, this._sessions) : super(const AuthInitial()) {
    on<AuthStarted>(_onStarted);
    on<AuthLogoutRequested>(_onLogoutRequested);
    on<_AuthSessionChanged>(_onSessionChanged);
    _subscription = _sessions.changes.listen(
      (session) => add(_AuthSessionChanged(session)),
    );
  }

  final AuthRepository _repository;
  final SessionManager _sessions;
  late final StreamSubscription<Session?> _subscription;

  Set<String>? _features;
  int _teamSize = 0;

  /// صلاحيات المستخدم الحالي، تُقرأ وقت الطلب لا وقت إنشاء الـ Cubit.
  Capabilities? get capabilities => switch (state) {
    Authenticated(:final capabilities) => capabilities,
    _ => null,
  };

  Future<void> _onStarted(AuthStarted event, Emitter<AuthState> emit) async {
    if (await _repository.isUpdateRequired()) {
      emit(const AuthUpdateRequired());
      return;
    }
    if (await _sessions.restore() == null) emit(const Unauthenticated());
  }

  Future<void> _onLogoutRequested(
    AuthLogoutRequested event,
    Emitter<AuthState> emit,
  ) => _repository.logout();

  Future<void> _onSessionChanged(
    _AuthSessionChanged event,
    Emitter<AuthState> emit,
  ) async {
    final session = event.session;
    if (session == null) {
      _features = null;
      _teamSize = 0;
      emit(const Unauthenticated());
      return;
    }
    if (!session.isDisclaimerAccepted) {
      emit(const DisclaimerRequired());
      return;
    }

    // الشاشة تفتح فوراً، ومميزات الباقة وفريقه يُكملان الصورة حين يصلان
    emit(_authenticated(session));
    // الفريق يُقرأ مع كل تجديد للجلسة: إنابة عن مدير تبدأ وتنتهي بتاريخها
    final (features, team) = await (
      _features == null ? _repository.planFeatures() : Future.value(_features),
      _repository.teamSize(),
    ).wait;
    // خرج أو تجدّدت الجلسة أثناء السؤال: جواب القديمة لا يخص من بعدها
    if (_sessions.current != session) return;
    _features = features ?? _features;
    _teamSize = team ?? _teamSize;
    emit(_authenticated(session));
  }

  Authenticated _authenticated(Session session) => Authenticated(
    Capabilities(session, features: _features, teamSize: _teamSize),
  );

  @override
  Future<void> close() async {
    await _subscription.cancel();
    return super.close();
  }
}
