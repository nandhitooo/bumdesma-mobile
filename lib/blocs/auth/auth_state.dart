import 'package:equatable/equatable.dart';

import '../../models/user.dart';

enum AuthOperation {
  none,
  login,
  changePassword,
  updateEmail,
  updatePhoto,
  logout,
  restore,
  sessionExpired,
}

enum AuthStatus { initial, loading, success, failure }

class AuthState extends Equatable {
  final AppUser? user;
  final AuthOperation operation;
  final AuthStatus status;
  final String? error;

  const AuthState({
    this.user,
    this.operation = AuthOperation.none,
    this.status = AuthStatus.initial,
    this.error,
  });

  bool get loading => status == AuthStatus.loading;
  bool get isLoggedIn => user != null;
  bool get mustChangePassword => user?.mustChangePassword ?? false;
  bool get mustAddEmail => user?.mustAddEmail ?? false;

  AuthState copyWith({
    AppUser? user,
    bool clearUser = false,
    AuthOperation? operation,
    AuthStatus? status,
    String? error,
    bool clearError = false,
  }) {
    return AuthState(
      user: clearUser ? null : (user ?? this.user),
      operation: operation ?? this.operation,
      status: status ?? this.status,
      error: clearError ? null : (error ?? this.error),
    );
  }

  @override
  List<Object?> get props => [user, operation, status, error];
}
