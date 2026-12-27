import 'package:flutter_bloc/flutter_bloc.dart';

import '../../models/piket_assignment.dart';
import '../../models/work_schedule.dart';
import '../../services/settings_service.dart';
import 'settings_event.dart';
import 'settings_state.dart';

class SettingsBloc extends Bloc<SettingsEvent, SettingsState> {
  SettingsBloc() : super(const SettingsState()) {
    on<SettingsLoadIfNeeded>(_onLoadIfNeeded);
    on<SettingsRefreshRequested>(_onRefreshRequested);
  }

  /// Memuat schedule sekali saja per sesi aplikasi (dipanggil dari
  /// Dashboard). Layar lain yang butuh data terbaru bisa memicu
  /// [SettingsRefreshRequested] secara eksplisit.
  Future<void> _onLoadIfNeeded(
    SettingsLoadIfNeeded event,
    Emitter<SettingsState> emit,
  ) async {
    if (state.schedule != null || state.loading) return;
    await _refresh(emit);
  }

  Future<void> _onRefreshRequested(
    SettingsRefreshRequested event,
    Emitter<SettingsState> emit,
  ) async {
    await _refresh(emit);
  }

  Future<void> _refresh(Emitter<SettingsState> emit) async {
    emit(state.copyWith(status: SettingsLoadStatus.loading));

    var hadFailure = false;
    WorkSchedule? schedule = state.schedule;
    List<PiketAssignment> piketAssignments = state.piketAssignments;

    // Dua permintaan terpisah: kegagalan salah satu tidak menghapus data yang
    // lain (mis. jadwal piket gagal dimuat tetap menyisakan jam kerja lama).
    try {
      schedule = await SettingsService.instance.getWorkSchedule();
    } catch (_) {
      // Biarkan schedule lama (atau null) — UI pemanggil wajib punya
      // fallback yang aman kalau schedule belum berhasil dimuat.
      hadFailure = true;
    }
    try {
      piketAssignments = await SettingsService.instance.getMyPiket();
    } catch (_) {
      // Jadwal piket gagal dimuat: kartu "Piket Berikutnya" tidak ditampilkan.
      hadFailure = true;
    }

    emit(
      state.copyWith(
        schedule: schedule,
        piketAssignments: piketAssignments,
        status: hadFailure ? SettingsLoadStatus.failure : SettingsLoadStatus.success,
      ),
    );
  }
}
