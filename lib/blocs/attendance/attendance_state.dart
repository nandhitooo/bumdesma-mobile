import 'package:equatable/equatable.dart';

import '../../models/attendance.dart';

enum AttendanceLoadStatus { idle, loading, success, failure }

enum ScanRequestStatus { idle, loading, success, failure }

class AttendanceState extends Equatable {
  final DailyAttendance? today;
  final AttendanceLoadStatus todayStatus;
  final ScanRequestStatus scanStatus;
  final ScanResult? scanResult;
  final Object? scanError;

  /// Naik setiap ada permintaan scan baru, supaya dua hasil scan yang
  /// kebetulan identik tetap memicu listener di layar kamera.
  final int scanAttempt;

  const AttendanceState({
    this.today,
    this.todayStatus = AttendanceLoadStatus.idle,
    this.scanStatus = ScanRequestStatus.idle,
    this.scanResult,
    this.scanError,
    this.scanAttempt = 0,
  });

  bool get loading => todayStatus == AttendanceLoadStatus.loading;

  AttendanceState copyWith({
    DailyAttendance? today,
    AttendanceLoadStatus? todayStatus,
    ScanRequestStatus? scanStatus,
    ScanResult? scanResult,
    bool clearScanResult = false,
    Object? scanError,
    bool clearScanError = false,
    int? scanAttempt,
  }) {
    return AttendanceState(
      today: today ?? this.today,
      todayStatus: todayStatus ?? this.todayStatus,
      scanStatus: scanStatus ?? this.scanStatus,
      scanResult: clearScanResult ? null : (scanResult ?? this.scanResult),
      scanError: clearScanError ? null : (scanError ?? this.scanError),
      scanAttempt: scanAttempt ?? this.scanAttempt,
    );
  }

  @override
  List<Object?> get props => [
    today,
    todayStatus,
    scanStatus,
    scanResult,
    scanError,
    scanAttempt,
  ];
}
