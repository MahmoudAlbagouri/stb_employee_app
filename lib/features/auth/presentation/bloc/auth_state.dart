part of 'auth_bloc.dart';

sealed class AuthState extends Equatable {
  const AuthState();

  @override
  List<Object?> get props => const [];
}

/// قبل معرفة الجلسة: شاشة البداية.
final class AuthInitial extends AuthState {
  const AuthInitial();
}

/// هذا الإصدار أقدم من أقل إصدار يقبله السيرفر.
final class AuthUpdateRequired extends AuthState {
  const AuthUpdateRequired();
}

final class Unauthenticated extends AuthState {
  const Unauthenticated();
}

/// دخل ولم يوافق على الإقرار: `DisclaimerGuard` يحجب باقي المسارات.
final class DisclaimerRequired extends AuthState {
  const DisclaimerRequired();
}

final class Authenticated extends AuthState {
  const Authenticated(this.capabilities);

  final Capabilities capabilities;

  @override
  List<Object?> get props => [capabilities];
}
