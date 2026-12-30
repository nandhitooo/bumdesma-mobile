import 'package:equatable/equatable.dart';

abstract class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => const [];
}

class LoginRequested extends AuthEvent {
  final String nip;
  final String password;

  const LoginRequested({required this.nip, required this.password});

  @override
  List<Object?> get props => [nip, password];
}

class ChangePasswordRequested extends AuthEvent {
  final String oldPassword;
  final String newPassword;
  final String? email;

  const ChangePasswordRequested({
    required this.oldPassword,
    required this.newPassword,
    this.email,
  });

  @override
  List<Object?> get props => [oldPassword, newPassword, email];
}

class UpdateEmailRequested extends AuthEvent {
  final String email;

  const UpdateEmailRequested({required this.email});

  @override
  List<Object?> get props => [email];
}

class UpdatePhotoRequested extends AuthEvent {
  final List<int> bytes;
  final String filename;
  final String contentType;

  const UpdatePhotoRequested({
    required this.bytes,
    required this.filename,
    required this.contentType,
  });

  @override
  List<Object?> get props => [bytes, filename, contentType];
}

class LogoutRequested extends AuthEvent {
  const LogoutRequested();
}

class SessionRestoreRequested extends AuthEvent {
  const SessionRestoreRequested();
}

class SessionExpired extends AuthEvent {
  final String? reason;

  const SessionExpired({this.reason});

  @override
  List<Object?> get props => [reason];
}
