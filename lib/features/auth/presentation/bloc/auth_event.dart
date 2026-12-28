part of 'auth_bloc.dart';

sealed class AuthEvent {
  const AuthEvent();
}

/// فتح التطبيق: فحص الإصدار ثم استعادة الجلسة المحفوظة.
final class AuthStarted extends AuthEvent {
  const AuthStarted();
}

final class AuthLogoutRequested extends AuthEvent {
  const AuthLogoutRequested();
}

final class _AuthSessionChanged extends AuthEvent {
  const _AuthSessionChanged(this.session);

  final Session? session;
}
