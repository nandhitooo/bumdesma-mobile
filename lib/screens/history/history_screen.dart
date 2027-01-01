import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../../blocs/auth/auth_bloc.dart';
import '../../blocs/auth/auth_state.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/responsive.dart';
import '../../models/attendance.dart';
import '../../models/leave_request.dart';
import '../../services/attendance_service.dart';
import '../../services/leave_service.dart';
import '../../widgets/app_header.dart';
import '../../widgets/section_card.dart';
import '../../widgets/status_badge.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

typedef _HistoryData = ({
  List<DailyAttendance> attendances,
  List<LeaveRequest> leaveRequests,
});

class _HistoryScreenState extends State<HistoryScreen> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  int _filterIndex =
      0; // 0: Semua, 1: Tepat Waktu, 2: Terlambat, 3: Cuti/Lainnya
  String? _loadedNip;
  DateTime? _loadedMonth;
  Future<_HistoryData>? _historyFuture;

  Future<_HistoryData> _historyFor(String nip) {
    if (_historyFuture == null ||
        _loadedNip != nip ||
        _loadedMonth != _month) {
      _loadedNip = nip;
      _loadedMonth = _month;
      _historyFuture = _loadHistory(nip);
    }
    return _historyFuture!;
  }

  Future<_HistoryData> _loadHistory(String nip) async {
    final attendanceFuture =
        AttendanceService.instance.getHistory(nip, month: _month);
    final leaveFuture = LeaveService.instance.getMyLeaveRequests(nip);
    return (
      attendances: await attendanceFuture,
      leaveRequests: await leaveFuture,
    );
  }

  Future<void> _pickMonth() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _month,
      firstDate: DateTime(DateTime.now().year - 2),
      lastDate: DateTime.now(),
      initialDatePickerMode: DatePickerMode.year,
      helpText: 'Pilih Bulan',
    );
    if (picked != null) {
      setState(() => _month = DateTime(picked.year, picked.month));
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocSelector<AuthBloc, AuthState, String>(
      selector: (state) => state.user?.nip ?? '',
      builder: (context, nip) => Scaffold(
      backgroundColor: AppColors.background,
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: AppHeader(
              title: 'Riwayat Kehadiran',
              subtitle: 'Rekap absensi bulanan dan rincian waktu kerja',
              bottom: Row(
                children: [
                  Flexible(
                    child: Material(
                      color: Colors.transparent,
                    child: InkWell(
                      onTap: _pickMonth,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.transparent,
                          borderRadius: BorderRadius.circular(AppRadius.md),
                          border: Border.all(color: Colors.white54, width: 1),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.calendar_month_rounded,
                              size: 16,
                              color: Colors.white,
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                DateFormat('MMMM yyyy', 'id_ID').format(_month),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            const Icon(
                              Icons.keyboard_arrow_down_rounded,
                              size: 18,
                              color: Colors.white,
                            ),
                          ],
                        ),
                      ),
                    ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          FutureBuilder<_HistoryData>(
            future: _historyFor(nip),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: EmptyState(
                      icon: Icons.error_outline_rounded,
                      title: 'Gagal Memuat Riwayat',
                      message: 'Periksa koneksi lalu coba lagi.',
                      action: ElevatedButton(
                        onPressed: () => setState(() => _historyFuture = null),
                        child: const Text('Coba Lagi'),
                      ),
                    ),
                  ),
                );
              }
              if (!snapshot.hasData) {
                return const SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: CircularProgressIndicator(
                      color: AppColors.primary,
                    ),
                  ),
                );
              }

                final data = snapshot.data!;
                final allItems = List<DailyAttendance>.of(data.attendances)
                  ..sort((a, b) => b.date.compareTo(a.date));

                // Compute monthly stats
                final totalHadir = allItems
                    .where((d) => d.jamMasuk != null)
                    .length;
                final tepatWaktu = allItems
                    .where((d) => d.statusMasuk == AttendanceStatus.tepatWaktu)
                    .length;
                final terlambat = allItems
                    .where((d) => d.statusMasuk == AttendanceStatus.terlambat)
                    .length;

                // Filter items
                final items = allItems.where((item) {
                  if (_filterIndex == 1) {
                    return item.statusMasuk == AttendanceStatus.tepatWaktu;
                  }
                  if (_filterIndex == 2) {
                    return item.statusMasuk == AttendanceStatus.terlambat;
                  }
                  if (_filterIndex == 3) {
                    return item.statusMasuk == AttendanceStatus.izinCuti ||
                        item.jamMasuk == null;
                  }
                  return true;
                }).toList();

              return SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
                sliver: SliverToBoxAdapter(
                  child: ResponsiveContent(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                    // Monthly metrics card
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(AppRadius.lg),
                        border: Border.all(
                          color: AppColors.cardBorder,
                          width: 1.1,
                        ),
                        boxShadow: AppShadows.soft,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: _MetricItem(
                              label: 'Total Hadir',
                              count: totalHadir,
                              color: AppColors.primary,
                            ),
                          ),
                          _dividerVertical(),
                          Expanded(
                            child: _MetricItem(
                              label: 'Tepat Waktu',
                              count: tepatWaktu,
                              color: AppColors.success,
                            ),
                          ),
                          _dividerVertical(),
                          Expanded(
                            child: _MetricItem(
                              label: 'Terlambat',
                              count: terlambat,
                              color: AppColors.warning,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Filter chips
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _filterChip(0, 'Semua (${allItems.length})'),
                          const SizedBox(width: 8),
                          _filterChip(1, 'Tepat Waktu ($tepatWaktu)'),
                          const SizedBox(width: 8),
                          _filterChip(2, 'Terlambat ($terlambat)'),
                          const SizedBox(width: 8),
                          _filterChip(3, 'Izin / Tidak Masuk'),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    if (items.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 24),
                        child: EmptyState(
                          icon: Icons.event_busy_rounded,
                          title: 'Tidak Ada Data',
                          message:
                              'Tidak ditemukan riwayat kehadiran untuk filter ini.',
                        ),
                      )
                    else
                      ...items.map(
                        (rec) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _DayCard(
                            record: rec,
                            leaveType: _approvedLeaveTypeFor(
                              rec,
                              data.leaveRequests,
                            ),
                          ),
                        ),
                      ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
      ),
    );
  }

  Widget _dividerVertical() =>
      Container(height: 36, width: 1, color: AppColors.cardBorder);

  Widget _filterChip(int index, String label) {
    final selected = _filterIndex == index;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => setState(() => _filterIndex = index),
      selectedColor: AppColors.primary,
      backgroundColor: AppColors.surface,
      labelStyle: TextStyle(
        color: selected ? Colors.white : AppColors.textSecondary,
        fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
        fontSize: 12,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: selected ? AppColors.primary : AppColors.cardBorder,
          width: 1,
        ),
      ),
    );
  }
}

class _MetricItem extends StatelessWidget {
  final String label;
  final int count;
  final Color color;

  const _MetricItem({
    required this.label,
    required this.count,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          '$count',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: color,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 12,
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w400,
          ),
        ),
      ],
    );
  }
}

LeaveType? _approvedLeaveTypeFor(
  DailyAttendance record,
  List<LeaveRequest> leaveRequests,
) {
  if (record.statusMasuk != AttendanceStatus.izinCuti) return null;

  final date = DateTime(record.date.year, record.date.month, record.date.day);
  for (final request in leaveRequests) {
    if (request.status != LeaveStatus.disetujui) continue;
    final start = DateTime(
      request.startDate.year,
      request.startDate.month,
      request.startDate.day,
    );
    final end = DateTime(
      request.endDate.year,
      request.endDate.month,
      request.endDate.day,
    );
    if (!date.isBefore(start) && !date.isAfter(end)) return request.type;
  }
  return null;
}

class _DayCard extends StatelessWidget {
  final DailyAttendance record;
  final LeaveType? leaveType;

  const _DayCard({required this.record, this.leaveType});

  @override
  Widget build(BuildContext context) {
    final dateLabel = DateFormat(
      'EEEE, d MMMM yyyy',
      'id_ID',
    ).format(record.date);

    return SectionCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.calendar_today_rounded,
                  size: 14,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    Text(
                      dateLabel,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    if (record.date.weekday == DateTime.saturday)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.info.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: AppColors.info.withValues(alpha: 0.3),
                          ),
                        ),
                        child: const Text(
                          'Piket Sabtu',
                          style: TextStyle(
                            color: AppColors.info,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _HistoryRow(
            icon: Icons.login_rounded,
            iconColor: AppColors.success,
            title: 'Absen Masuk',
            time: record.jamMasuk,
            status: record.statusMasuk,
            dalamToleransi: record.dalamToleransi,
            leaveType: leaveType,
            extraText:
                record.statusMasuk == AttendanceStatus.terlambat &&
                    record.terlambatMenit != null
                ? '${record.terlambatMenit}m'
                : null,
          ),
          const SizedBox(height: 8),
          _HistoryRow(
            icon: Icons.logout_rounded,
            iconColor: AppColors.danger,
            title: 'Absen Pulang',
            time: record.jamPulang,
            status: record.statusPulang,
            leaveType: leaveType,
            extraText: record.lemburMenit != null && record.lemburMenit! > 0
                ? '+${record.lemburMenit}m'
                : null,
          ),
        ],
      ),
    );
  }
}

class _HistoryRow extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final DateTime? time;
  final AttendanceStatus? status;
  final bool dalamToleransi;
  final LeaveType? leaveType;
  final String? extraText;

  const _HistoryRow({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.time,
    required this.status,
    this.dalamToleransi = false,
    this.leaveType,
    this.extraText,
  });

  @override
  Widget build(BuildContext context) {
    final iconBox = Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        color: iconColor.withValues(alpha: 0.15),
        shape: BoxShape.circle,
      ),
      child: Icon(icon, color: iconColor, size: 16),
    );
    // Baris leave tanpa jam tidak menampilkan "--:--" sama sekali, termasuk
    // jarak kosongnya. Badge tetap di sisi kanan.
    final hideTime =
        time == null &&
        (leaveType != null || status == AttendanceStatus.izinCuti);
    final timeWidget = hideTime
        ? null
        : Text(
            time == null ? '--:--' : DateFormat('HH:mm').format(time!),
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: time == null
                  ? AppColors.textMuted
                  : AppColors.textPrimary,
            ),
          );
    final statusWidget = leaveType != null
        ? LeaveTypeBadge(type: leaveType!, compact: true)
        : status != null
        ? StatusBadge(
            status: status!,
            compact: true,
            dalamToleransi: dalamToleransi,
          )
        : Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: AppColors.textMuted.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text(
              'Belum Absen',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final stacked =
              hasLargeText(context) || constraints.maxWidth < 270;
          if (stacked) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                iconBox,
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [?timeWidget, statusWidget],
                      ),
                    ],
                  ),
                ),
              ],
            );
          }
          return Row(
            children: [
              iconBox,
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
              ),
              if (timeWidget != null) ...[
                timeWidget,
                const SizedBox(width: 8),
              ],
              statusWidget,
            ],
          );
        },
      ),
    );
  }
}
