import 'package:equatable/equatable.dart';

import '../../models/piket_assignment.dart';
import '../../models/work_schedule.dart';

enum SettingsLoadStatus { idle, loading, success, failure }

/// Cache ringan untuk WorkSchedule (jam kerja, toleransi, radius geofencing)
/// dari backend, dipakai bersama oleh Dashboard, AttendanceSummaryCard, dan
/// ScanSelectScreen supaya tidak ada lagi teks jam/radius yang di-hardcode
/// di UI — semua mengikuti data yang diatur Admin dari Website.
class SettingsState extends Equatable {
  final WorkSchedule? schedule;
  final List<PiketAssignment> piketAssignments;
  final SettingsLoadStatus status;

  const SettingsState({
    this.schedule,
    this.piketAssignments = const [],
    this.status = SettingsLoadStatus.idle,
  });

  bool get loading => status == SettingsLoadStatus.loading;

  /// Jadwal piket terdekat pegawai (hari ini atau setelahnya), atau null kalau
  /// tidak ada. Menjadi sumber kartu "Piket Berikutnya" di Dashboard.
  PiketAssignment? get nextPiket {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final upcoming =
        piketAssignments.where((p) => !p.tanggal.isBefore(today)).toList()
          ..sort((a, b) => a.tanggal.compareTo(b.tanggal));
    return upcoming.isEmpty ? null : upcoming.first;
  }

  SettingsState copyWith({
    WorkSchedule? schedule,
    List<PiketAssignment>? piketAssignments,
    SettingsLoadStatus? status,
  }) {
    return SettingsState(
      schedule: schedule ?? this.schedule,
      piketAssignments: piketAssignments ?? this.piketAssignments,
      status: status ?? this.status,
    );
  }

  @override
  List<Object?> get props => [schedule, piketAssignments, status];
}
