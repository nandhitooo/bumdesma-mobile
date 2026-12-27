import 'package:equatable/equatable.dart';

abstract class NotificationEvent extends Equatable {
  const NotificationEvent();

  @override
  List<Object?> get props => const [];
}

class NotificationRefreshRequested extends NotificationEvent {
  final String nip;

  const NotificationRefreshRequested(this.nip);

  @override
  List<Object?> get props => [nip];
}

class NotificationsCleared extends NotificationEvent {
  const NotificationsCleared();
}
