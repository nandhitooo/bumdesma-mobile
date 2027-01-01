import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/responsive.dart';
import '../../../models/attendance.dart';
import '../../../shell/main_shell.dart';
import '../../../widgets/app_header.dart';
import '../../../widgets/status_badge.dart';

class _ResultVisual {
  final Color color;
  final Color surface;
  final IconData icon;
  final String heading;
  final String subtitle;

  const _ResultVisual({
    required this.color,
    required this.surface,
    required this.icon,
    required this.heading,
    required this.subtitle,
  });
}

class ScanResultScreen extends StatelessWidget {
  final ScanResult result;
  const ScanResultScreen({super.key, required this.result});

  bool get _isRejected => !result.success;

  _ResultVisual get _visual {
    if (_isRejected) {
      return const _ResultVisual(
        color: AppColors.danger,
        surface: AppColors.dangerSurface,
        icon: Icons.close_rounded,
        heading: 'Presensi Ditolak',
        subtitle: 'Sistem tidak dapat memvalidasi absensi Anda',
      );
    }
    switch (result.status) {
      case AttendanceStatus.tepatWaktu:
        return _ResultVisual(
          color: AppColors.success,
          surface: AppColors.successSurface,
          icon: Icons.check_rounded,
          heading: 'Presensi Berhasil Diterima',
          subtitle: result.dalamToleransi
              ? 'Kehadiran Anda tercatat Tepat Waktu (Dalam Toleransi)'
              : 'Kehadiran Anda telah tercatat tepat waktu',
        );
      case AttendanceStatus.diterima:
        return const _ResultVisual(
          color: AppColors.success,
          surface: AppColors.successSurface,
          icon: Icons.check_rounded,
          heading: 'Presensi Berhasil Diterima',
          subtitle: 'Kehadiran Anda telah tercatat tepat waktu',
        );
      case AttendanceStatus.terlambat:
        return const _ResultVisual(
          color: AppColors.warning,
          surface: AppColors.warningSurface,
          icon: Icons.check_rounded,
          heading: 'Presensi Diterima (Terlambat)',
          subtitle: 'Kehadiran tercatat dengan status terlambat',
        );
      case AttendanceStatus.lembur:
        return const _ResultVisual(
          color: AppColors.warning,
          surface: AppColors.warningSurface,
          icon: Icons.check_rounded,
          heading: 'Presensi Pulang (Lembur)',
          subtitle: 'Jam kepulangan dan lembur berhasil dicatat',
        );
      default:
        return const _ResultVisual(
          color: AppColors.danger,
          surface: AppColors.dangerSurface,
          icon: Icons.close_rounded,
          heading: 'Presensi Ditolak',
          subtitle: 'Terjadi kendala saat memvalidasi absensi',
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final visual = _visual;
    final isMasuk = result.requestedType == ScanType.masuk;
    final hari = DateFormat('EEEE', 'id_ID').format(result.timestamp);
    final tanggal = DateFormat('d MMMM yyyy', 'id_ID').format(result.timestamp);
    final jam = DateFormat('HH:mm:ss').format(result.timestamp);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          AppHeader(
            title: 'Hasil Presensi',
            subtitle: isMasuk ? 'Absen Masuk' : 'Absen Pulang',
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.xl,
                AppSpacing.lg,
                AppSpacing.lg,
              ),
              child: ResponsiveContent(
                child: _buildCard(
                  visual: visual,
                  isMasuk: isMasuk,
                  hari: hari,
                  tanggal: tanggal,
                  jam: jam,
                ),
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.sm,
                AppSpacing.lg,
                AppSpacing.lg,
              ),
              child: ResponsiveContent(
                child: ElevatedButton(
                  onPressed: () => Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(builder: (_) => const MainShell()),
                    (route) => false,
                  ),
                  child: const Text('Kembali ke Beranda'),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCard({
    required _ResultVisual visual,
    required bool isMasuk,
    required String hari,
    required String tanggal,
    required String jam,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: AppColors.cardBorder, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildStatusHeader(visual),
          if (!_isRejected) ...[
            const SizedBox(height: AppSpacing.xl),
            _buildTimeBlock(jam),
          ],
          const SizedBox(height: AppSpacing.lg),
          if (_isRejected) ...[
            _buildRejectionReason(),
            const SizedBox(height: AppSpacing.lg),
          ],
          _buildDetails(isMasuk, hari, tanggal),
          if (!_isRejected && !isMasuk) ...[
            const SizedBox(height: AppSpacing.lg),
            _buildPulangNote(),
          ],
        ],
      ),
    );
  }

  Widget _buildStatusHeader(_ResultVisual visual) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: visual.surface,
            shape: BoxShape.circle,
            border: Border.all(
              color: visual.color.withValues(alpha: 0.4),
              width: 1,
            ),
          ),
          child: Icon(visual.icon, color: visual.color, size: 26),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                visual.heading,
                style: AppTextStyles.screenTitle.copyWith(
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(visual.subtitle, style: AppTextStyles.caption),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTimeBlock(String jam) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.lg,
      ),
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.cardBorder, width: 1),
      ),
      child: Column(
        children: [
          Text('Waktu Presensi', style: AppTextStyles.caption),
          const SizedBox(height: AppSpacing.xs),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              jam,
              style: AppTextStyles.screenTitle.copyWith(
                fontSize: 36,
                height: 1.1,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text('WIB', style: AppTextStyles.caption),
        ],
      ),
    );
  }

  Widget _buildRejectionReason() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.dangerSurface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.dangerBorder, width: 1),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.info_outline_rounded,
            color: AppColors.danger,
            size: 20,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Alasan Penolakan',
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.danger,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  result.message,
                  style: AppTextStyles.body.copyWith(
                    color: AppColors.danger,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetails(bool isMasuk, String hari, String tanggal) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.cardBorder, width: 1),
      ),
      child: Column(
        children: [
          _row(
            'Jenis Presensi',
            isMasuk ? 'Absen Masuk' : 'Absen Pulang',
            isFirst: true,
          ),
          _divider(),
          _row('Hari / Tanggal', '$hari, $tanggal'),
          _divider(),
          if (isMasuk &&
              result.status == AttendanceStatus.terlambat &&
              result.terlambatMenit != null &&
              result.terlambatMenit! > 0) ...[
            _row(
              'Terlambat',
              '${result.terlambatMenit} Menit',
              valueColor: AppColors.warning,
            ),
            _divider(),
          ],
          if (!isMasuk &&
              result.lemburMenit != null &&
              result.lemburMenit! > 0) ...[
            _row(
              'Lembur',
              '${result.lemburMenit} Menit',
              valueColor: AppColors.warning,
            ),
            _divider(),
          ],
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final label = Text(
                  'Status Validasi',
                  style: AppTextStyles.caption,
                );
                final badge = StatusBadge(
                  status: result.status,
                  compact: true,
                  dalamToleransi: result.dalamToleransi,
                );
                final stacked =
                    hasLargeText(context) || constraints.maxWidth < 210;
                if (stacked) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      label,
                      const SizedBox(height: AppSpacing.xs),
                      badge,
                    ],
                  );
                }
                return Row(
                  children: [
                    Expanded(child: label),
                    const SizedBox(width: AppSpacing.sm),
                    Flexible(
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: badge,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPulangNote() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: Border.all(color: AppColors.cardBorder, width: 1),
      ),
      child: const Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.directions_walk_rounded,
            size: 16,
            color: AppColors.textSecondary,
          ),
          SizedBox(width: AppSpacing.sm),
          Flexible(
            child: Text(
              'Hati-hati di perjalanan pulang ya!',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _divider() => const Divider(
    height: 1,
    indent: AppSpacing.md,
    endIndent: AppSpacing.md,
    color: AppColors.cardBorder,
  );

  Widget _row(
    String label,
    String value, {
    bool isFirst = false,
    Color? valueColor,
  }) {
    final labelWidget = Text(label, style: AppTextStyles.caption);
    final valueStyle = AppTextStyles.body.copyWith(
      fontWeight: FontWeight.w600,
      color: valueColor ?? AppColors.textPrimary,
    );
    final valueWidget = Text(value, style: valueStyle);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.md,
        isFirst ? AppSpacing.md : AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.sm,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final stacked =
              hasLargeText(context) || constraints.maxWidth < 230;
          if (stacked) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                labelWidget,
                const SizedBox(height: AppSpacing.xs),
                valueWidget,
              ],
            );
          }
          // Label selebar teksnya, nilai mengisi sisa ruang (lebih lebar dari
          // label) dan rata kanan, termasuk saat teks nilai lebih dari satu
          // baris. Sejajar dengan nilai "Absen Masuk" dan badge status.
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              labelWidget,
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  value,
                  textAlign: TextAlign.right,
                  style: valueStyle,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
