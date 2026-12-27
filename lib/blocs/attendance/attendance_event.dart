import 'package:equatable/equatable.dart';

import '../../models/attendance.dart';

abstract class AttendanceEvent extends Equatable {
  const AttendanceEvent();

  @override
  List<Object?> get props => const [];
}

class TodayRefreshRequested extends AttendanceEvent {
  final String nip;

  const TodayRefreshRequested(this.nip);

  @override
  List<Object?> get props => [nip];
}

class ScanRequested extends AttendanceEvent {
  final String nip;
  final ScanType type;
  final String token;

  const ScanRequested({
    required this.nip,
    required this.type,
    required this.token,
  });

  @override
  List<Object?> get props => [nip, type, token];
}
