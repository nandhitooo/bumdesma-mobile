import 'package:equatable/equatable.dart';

enum NotificationLoadStatus { idle, loading, success, failure }

class NotificationState extends Equatable {
  final int unreadCount;
  final NotificationLoadStatus status;

  const NotificationState({
    this.unreadCount = 0,
    this.status = NotificationLoadStatus.idle,
  });

  bool get hasUnread => unreadCount > 0;
  bool get loading => status == NotificationLoadStatus.loading;

  NotificationState copyWith({
    int? unreadCount,
    NotificationLoadStatus? status,
  }) {
    return NotificationState(
      unreadCount: unreadCount ?? this.unreadCount,
      status: status ?? this.status,
    );
  }

  @override
  List<Object?> get props => [unreadCount, status];
}
