import 'package:flutter_bloc/flutter_bloc.dart';

import '../../services/notification_service.dart';
import 'notification_event.dart';
import 'notification_state.dart';

/// Drives the red dot on the Dashboard's notification bell. Refreshed on
/// Dashboard load/pull-to-refresh, and whenever the notification panel is
/// opened/closed (which marks everything read on the backend).
class NotificationBloc extends Bloc<NotificationEvent, NotificationState> {
  NotificationBloc() : super(const NotificationState()) {
    on<NotificationRefreshRequested>(_onRefreshRequested);
    on<NotificationsCleared>(_onCleared);
  }

  Future<void> _onRefreshRequested(
    NotificationRefreshRequested event,
    Emitter<NotificationState> emit,
  ) async {
    if (event.nip.isEmpty) return;
    emit(state.copyWith(status: NotificationLoadStatus.loading));
    try {
      final count = await NotificationService.instance.unreadCount(event.nip);
      emit(
        state.copyWith(
          unreadCount: count,
          status: NotificationLoadStatus.success,
        ),
      );
    } catch (_) {
      // Keep the last known count on a transient network failure rather
      // than flashing the dot away.
      emit(state.copyWith(status: NotificationLoadStatus.failure));
    }
  }

  /// Optimistically clears the dot the moment the bell is tapped (the
  /// notification panel marks everything read as soon as it opens), then
  /// refresh afterwards to reconcile with the server.
  void _onCleared(
    NotificationsCleared event,
    Emitter<NotificationState> emit,
  ) {
    emit(state.copyWith(unreadCount: 0));
  }
}
