import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../blocs/attendance/attendance_bloc.dart';
import '../../blocs/attendance/attendance_event.dart';
import '../../blocs/attendance/attendance_state.dart';
import '../../blocs/auth/auth_bloc.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/responsive.dart';
import '../../models/attendance.dart';
import '../../services/attendance_service.dart';
import '../../services/attendance_sound_service.dart';
import 'result/scan_result_screen.dart';

class ScanCameraScreen extends StatefulWidget {
  final ScanType scanType;
  const ScanCameraScreen({super.key, required this.scanType});

  @override
  State<ScanCameraScreen> createState() => _ScanCameraScreenState();
}

class _ScanCameraScreenState extends State<ScanCameraScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final MobileScannerController _controller = MobileScannerController(
    autoStart: false,
    detectionSpeed: DetectionSpeed.noDuplicates,
  );
  bool _handled = false;
  bool _processing = false;
  int _lastSoundAttempt = -1;
  bool _torchOn = false;
  bool _requestingPermissions = false;
  bool _leftApp = false;
  _PermissionIssue? _permissionIssue;

  late AnimationController _animController;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat(reverse: true);
    _animation = Tween<double>(begin: 0.1, end: 0.9).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeInOut),
    );
    // Minta izin lokasi lalu kamera secara berurutan supaya dialog Android
    // tidak saling menimpa, baru kamera dijalankan manual.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _preparePermissionsAndStart();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _animController.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused) {
      _leftApp = true;
      return;
    }
    if (state != AppLifecycleState.resumed) return;
    final leftApp = _leftApp;
    _leftApp = false;
    if (leftApp && _permissionIssue != null && !_requestingPermissions) {
      _preparePermissionsAndStart();
    }
  }

  Future<void> _preparePermissionsAndStart() async {
    if (_requestingPermissions) return;
    _requestingPermissions = true;
    try {
      final locationStatus = await Permission.locationWhenInUse.request();
      if (!mounted) return;
      if (!locationStatus.isGranted) {
        setState(() {
          _permissionIssue = _permissionIssueFor(
            locationStatus,
            icon: Icons.location_off_rounded,
            title: 'Izin Lokasi Dibutuhkan',
            message:
                'Absensi membutuhkan izin lokasi untuk memvalidasi posisi Anda di area kantor.',
          );
        });
        return;
      }

      final cameraStatus = await Permission.camera.request();
      if (!mounted) return;
      if (!cameraStatus.isGranted) {
        setState(() {
          _permissionIssue = _permissionIssueFor(
            cameraStatus,
            icon: Icons.no_photography_outlined,
            title: 'Izin Kamera Dibutuhkan',
            message:
                'Pemindaian QR Code membutuhkan izin kamera untuk melanjutkan absensi.',
          );
        });
        return;
      }

      if (_permissionIssue != null) {
        setState(() => _permissionIssue = null);
      }

      // Prefetch GPS mulai setelah kedua izin selesai, paralel dengan kamera.
      AttendanceService.instance.warmUpLocation();

      try {
        await _controller.start();
      } on MobileScannerException catch (e) {
        if (!mounted) return;
        setState(() {
          _permissionIssue = _PermissionIssue(
            icon: Icons.error_outline_rounded,
            title: 'Kamera Tidak Dapat Dibuka',
            message: e.errorDetails?.message ??
                'Pastikan izin kamera diberikan, lalu coba lagi.',
            canRetry: true,
          );
        });
      }
    } finally {
      _requestingPermissions = false;
    }
  }

  _PermissionIssue _permissionIssueFor(
    PermissionStatus status, {
    required IconData icon,
    required String title,
    required String message,
  }) {
    final permanentlyDenied =
        status.isPermanentlyDenied || status.isRestricted;
    return _PermissionIssue(
      icon: icon,
      title: title,
      message: permanentlyDenied
          ? '$message Buka pengaturan aplikasi untuk mengizinkan akses.'
          : message,
      canRetry: !permanentlyDenied,
    );
  }

  Future<void> _toggleTorch() async {
    await _controller.toggleTorch();
    setState(() => _torchOn = !_torchOn);
  }

  Future<void> _switchCamera() async {
    await _controller.switchCamera();
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_handled || _processing) return;
    final code = capture.barcodes.firstOrNull?.rawValue;
    if (code == null) return;

    setState(() => _processing = true);
    _handled = true;
    await _controller.stop();

    if (!mounted) return;
    final nip = context.read<AuthBloc>().state.user?.nip ?? '';

    context.read<AttendanceBloc>().add(
      ScanRequested(nip: nip, type: widget.scanType, token: code),
    );
  }

  String _friendlyError(Object? e) {
    final msg = e.toString();
    if (msg.contains('LocationPermissionException')) {
      return msg.replaceFirst('LocationPermissionException: ', '');
    }
    return 'Gagal memproses absensi. Pastikan GPS aktif dan coba lagi.';
  }

  @override
  Widget build(BuildContext context) {
    final isMasuk = widget.scanType == ScanType.masuk;

    return BlocListener<AttendanceBloc, AttendanceState>(
      listenWhen: (previous, current) =>
          previous.scanStatus == ScanRequestStatus.loading &&
          current.scanStatus != ScanRequestStatus.loading,
      listener: (context, state) {
        // Satu suara per percobaan scan; rebuild widget tidak memicu listener.
        final attempt = state.scanAttempt;
        final shouldPlaySound = attempt != _lastSoundAttempt;
        if (shouldPlaySound) _lastSoundAttempt = attempt;

        if (state.scanStatus == ScanRequestStatus.success &&
            state.scanResult != null) {
          final result = state.scanResult!;
          if (shouldPlaySound) {
            if (result.success) {
              unawaited(AttendanceSoundService.instance.playSuccess());
            } else {
              unawaited(AttendanceSoundService.instance.playFailure());
            }
          }
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (_) => ScanResultScreen(result: result),
            ),
          );
        } else if (state.scanStatus == ScanRequestStatus.failure) {
          if (shouldPlaySound) {
            unawaited(AttendanceSoundService.instance.playFailure());
          }
          final error = state.scanError;
          final accountInactive =
              error is ApiException && error.isAccountInactive;
          if (!accountInactive) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(_friendlyError(error))),
            );
          }
          if (!mounted) return;
          setState(() {
            _processing = false;
            _handled = false;
          });
          if (!accountInactive) _controller.start();
        }
      },
      child: Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Camera feed
          MobileScanner(controller: _controller, onDetect: _onDetect),

          // Custom Viewfinder Overlay
          SafeArea(
            child: Column(
              children: [
                // Top Action Bar
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  child: ResponsiveContent(
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final compact =
                            hasLargeText(context) ||
                            constraints.maxWidth < 300;
                        final titlePill = Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.5),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: Colors.white24,
                              width: 1,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: isMasuk
                                      ? AppColors.success
                                      : AppColors.warning,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  isMasuk
                                      ? 'Scan Absen Masuk'
                                      : 'Scan Absen Pulang',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                        final backButton = _cameraButton(
                          icon: Icons.arrow_back_rounded,
                          onTap: () => Navigator.of(context).pop(),
                        );
                        final tools = Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _cameraButton(
                              icon: _torchOn
                                  ? Icons.flash_on_rounded
                                  : Icons.flash_off_rounded,
                              color: _torchOn ? Colors.amber : Colors.white,
                              onTap: _toggleTorch,
                            ),
                            const SizedBox(width: 8),
                            _cameraButton(
                              icon: Icons.cameraswitch_rounded,
                              onTap: _switchCamera,
                            ),
                          ],
                        );
                        if (compact) {
                          return Column(
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [backButton, tools],
                              ),
                              const SizedBox(height: 8),
                              Center(child: titlePill),
                            ],
                          );
                        }
                        return Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            backButton,
                            const SizedBox(width: 8),
                            Expanded(
                              child: Center(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: titlePill,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            tools,
                          ],
                        );
                      },
                    ),
                  ),
                ),

                // Center Target Box
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final boxSize = math.min(
                        270.0,
                        math.min(
                          constraints.maxWidth * 0.78,
                          constraints.maxHeight * 0.92,
                        ),
                      );
                      final cornerSize = (boxSize * 0.1).clamp(14.0, 26.0);
                      final laserWidth = math.max(40.0, boxSize - 20);
                      return Center(
                        child: Container(
                          width: boxSize,
                          height: boxSize,
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.3),
                              width: 1.5,
                            ),
                            borderRadius: BorderRadius.circular(24),
                          ),
                          child: Stack(
                            children: [
                              // Animated Scanning Laser Bar
                              AnimatedBuilder(
                                animation: _animation,
                                builder: (context, _) {
                                  return Align(
                                    alignment: Alignment(
                                      0,
                                      (_animation.value * 2) - 1,
                                    ),
                                    child: Container(
                                      width: laserWidth,
                                      height: 3,
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(2),
                                      ),
                                    ),
                                  );
                                },
                              ),
                              // Corner borders
                              Positioned(
                                top: 0,
                                left: 0,
                                child: _corner(0, cornerSize),
                              ),
                              Positioned(
                                top: 0,
                                right: 0,
                                child: _corner(1, cornerSize),
                              ),
                              Positioned(
                                bottom: 0,
                                right: 0,
                                child: _corner(2, cornerSize),
                              ),
                              Positioned(
                                bottom: 0,
                                left: 0,
                                child: _corner(3, cornerSize),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),

                // Bottom Instruction Card
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 28),
                  child: ResponsiveContent(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 16,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.75),
                        borderRadius: BorderRadius.circular(AppRadius.lg),
                        border: Border.all(color: Colors.white24, width: 1),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color:
                                  (isMasuk
                                          ? AppColors.success
                                          : AppColors.warning)
                                      .withValues(alpha: 0.2),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.qr_code_scanner_rounded,
                              color: isMasuk
                                  ? Colors.white
                                  : AppColors.warning,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 14),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Arahkan kamera ke QR Code',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                SizedBox(height: 2),
                                Text(
                                  'GPS akan divalidasi secara otomatis',
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Processing Indicator
          if (_processing)
            Container(
              color: Colors.black.withValues(alpha: 0.75),
              child: const Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 3,
                      ),
                      SizedBox(height: 18),
                      Text(
                        'Memvalidasi Presensi & Lokasi GPS...',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // Permission prompt
          if (_permissionIssue != null)
            Positioned.fill(
              child: _permissionOverlay(_permissionIssue!),
            ),
        ],
      ),
      ),
    );
  }

  Widget _permissionOverlay(_PermissionIssue issue) {
    return Container(
      color: Colors.black,
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: ResponsiveContent(
              child: Container(
                padding: const EdgeInsets.all(AppSpacing.xl),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadius.xl),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: AppColors.dangerSurface,
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                    ),
                    child: Icon(
                      issue.icon,
                      color: AppColors.danger,
                      size: 28,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    issue.title,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.sectionTitle,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    issue.message,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.caption,
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  ElevatedButton(
                    onPressed: () => openAppSettings(),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.settings_rounded, size: 18),
                        SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            'Buka Pengaturan Aplikasi',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (issue.canRetry) ...[
                    const SizedBox(height: AppSpacing.sm),
                    TextButton(
                      onPressed: _preparePermissionsAndStart,
                      child: const Text('Coba Lagi'),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.xs),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Kembali'),
                  ),
                ],
              ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _cameraButton({
    required IconData icon,
    required VoidCallback onTap,
    Color color = Colors.white,
  }) {
    return Material(
      color: Colors.black87,
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: 48,
          height: 48,
          child: Center(child: Icon(icon, color: color, size: 20)),
        ),
      ),
    );
  }

  Widget _corner(int quadrant, double size) {
    final thickness = (size / 6.5).clamp(3.0, 4.0);
    final radius = Radius.circular(size * 0.62);
    const borderColor = Colors.white;

    BorderRadius borderRadius;
    Border border;

    switch (quadrant) {
      case 0:
        borderRadius = BorderRadius.only(topLeft: radius);
        border = Border(
          top: BorderSide(color: borderColor, width: thickness),
          left: BorderSide(color: borderColor, width: thickness),
        );
        break;
      case 1:
        borderRadius = BorderRadius.only(topRight: radius);
        border = Border(
          top: BorderSide(color: borderColor, width: thickness),
          right: BorderSide(color: borderColor, width: thickness),
        );
        break;
      case 2:
        borderRadius = BorderRadius.only(bottomRight: radius);
        border = Border(
          bottom: BorderSide(color: borderColor, width: thickness),
          right: BorderSide(color: borderColor, width: thickness),
        );
        break;
      default:
        borderRadius = BorderRadius.only(bottomLeft: radius);
        border = Border(
          bottom: BorderSide(color: borderColor, width: thickness),
          left: BorderSide(color: borderColor, width: thickness),
        );
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(borderRadius: borderRadius, border: border),
    );
  }
}

class _PermissionIssue {
  final IconData icon;
  final String title;
  final String message;
  final bool canRetry;

  const _PermissionIssue({
    required this.icon,
    required this.title,
    required this.message,
    required this.canRetry,
  });
}

extension _FirstOrNull<T> on List<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
