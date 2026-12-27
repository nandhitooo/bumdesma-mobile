import 'package:flutter_bloc/flutter_bloc.dart';

import '../../services/attendance_service.dart';
import 'attendance_event.dart';
import 'attendance_state.dart';

class AttendanceBloc extends Bloc<AttendanceEvent, AttendanceState> {
  AttendanceBloc() : super(const AttendanceState()) {
    on<TodayRefreshRequested>(_onTodayRefreshRequested);
    on<ScanRequested>(_onScanRequested);
  }

  Future<void> _onTodayRefreshRequested(
    TodayRefreshRequested event,
    Emitter<AttendanceState> emit,
  ) async {
    emit(state.copyWith(todayStatus: AttendanceLoadStatus.loading));
    try {
      final today = await AttendanceService.instance.getToday(event.nip);
      emit(
        state.copyWith(
          today: today,
          todayStatus: AttendanceLoadStatus.success,
        ),
      );
    } catch (_) {
      // Biarkan data hari ini yang lama tetap tampil.
      emit(state.copyWith(todayStatus: AttendanceLoadStatus.failure));
    }
  }

  Future<void> _onScanRequested(
    ScanRequested event,
    Emitter<AttendanceState> emit,
  ) async {
    final attempt = state.scanAttempt + 1;
    emit(
      state.copyWith(
        scanAttempt: attempt,
        scanStatus: ScanRequestStatus.loading,
        clearScanResult: true,
        clearScanError: true,
      ),
    );

    var reloadingToday = false;
    try {
      final result = await AttendanceService.instance.scan(
        nip: event.nip,
        requestedType: event.type,
        scannedToken: event.token,
      );
      // Muat ulang data hari ini dulu, baru hasil scan dikirim ke layar hasil.
      reloadingToday = true;
      emit(state.copyWith(todayStatus: AttendanceLoadStatus.loading));
      final today = await AttendanceService.instance.getToday(event.nip);
      emit(
        state.copyWith(
          today: today,
          todayStatus: AttendanceLoadStatus.success,
          scanStatus: ScanRequestStatus.success,
          scanResult: result,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          todayStatus: reloadingToday
              ? AttendanceLoadStatus.failure
              : state.todayStatus,
          scanStatus: ScanRequestStatus.failure,
          scanError: e,
        ),
      );
    }
  }
}
