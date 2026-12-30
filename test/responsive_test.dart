import 'package:file_picker/file_picker.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'package:absensi_bumdesma/blocs/attendance/attendance_bloc.dart';
import 'package:absensi_bumdesma/blocs/auth/auth_bloc.dart';
import 'package:absensi_bumdesma/blocs/auth/auth_state.dart';
import 'package:absensi_bumdesma/blocs/notification/notification_bloc.dart';
import 'package:absensi_bumdesma/blocs/settings/settings_bloc.dart';
import 'package:absensi_bumdesma/core/theme/app_theme.dart';
import 'package:absensi_bumdesma/models/attendance.dart';
import 'package:absensi_bumdesma/models/leave_request.dart';
import 'package:absensi_bumdesma/models/notification_item.dart';
import 'package:absensi_bumdesma/models/piket_assignment.dart';
import 'package:absensi_bumdesma/models/user.dart';
import 'package:absensi_bumdesma/models/work_schedule.dart';
import 'package:absensi_bumdesma/screens/login/add_email_screen.dart';
import 'package:absensi_bumdesma/screens/login/change_password_screen.dart';
import 'package:absensi_bumdesma/screens/login/forgot_password_screen.dart';
import 'package:absensi_bumdesma/screens/dashboard/dashboard_screen.dart';
import 'package:absensi_bumdesma/screens/history/history_screen.dart';
import 'package:absensi_bumdesma/screens/leave/leave_form_screen.dart';
import 'package:absensi_bumdesma/screens/login/login_screen.dart';
import 'package:absensi_bumdesma/screens/notification/notification_panel.dart';
import 'package:absensi_bumdesma/screens/profile/profile_screen.dart';
import 'package:absensi_bumdesma/screens/scan/result/scan_result_screen.dart';
import 'package:absensi_bumdesma/screens/scan/scan_select_screen.dart';
import 'package:absensi_bumdesma/services/attendance_service.dart';
import 'package:absensi_bumdesma/services/auth_service.dart';
import 'package:absensi_bumdesma/services/leave_service.dart';
import 'package:absensi_bumdesma/services/notification_service.dart';
import 'package:absensi_bumdesma/services/settings_service.dart';
import 'package:absensi_bumdesma/shell/main_shell.dart';
import 'package:absensi_bumdesma/widgets/status_badge.dart';

class _TestConfig {
  final String name;
  final Size size;
  final double textScale;

  const _TestConfig(this.name, this.size, this.textScale);
}

const _configs = [
  _TestConfig('320x568 font 1.3', Size(320, 568), 1.3),
  _TestConfig('360x640 font 1.3', Size(360, 640), 1.3),
  _TestConfig('412x915 font 1.0', Size(412, 915), 1.0),
  _TestConfig('568x320 landscape font 1.3', Size(568, 320), 1.3),
  _TestConfig('800x1280 tablet', Size(800, 1280), 1.0),
];

const _testUser = AppUser(
  nip: '3124510004',
  nama: 'Fernandhito Dian Pratama',
  jabatan: 'Staff IT',
  departemen: 'Operasional',
  email: 'dhitopratama2005@gmail.com',
);

class _SeededAuthBloc extends AuthBloc {
  _SeededAuthBloc(AuthState initial) {
    emit(initial);
  }
}

class _FakeAuthService implements AuthService {
  @override
  Future<AppUser> login({
    required String nip,
    required String password,
  }) async => _testUser;

  @override
  Future<void> changePassword({
    required String nip,
    required String oldPassword,
    required String newPassword,
    String? email,
  }) async {}

  @override
  Future<void> updateEmail({required String nip, required String email}) async {}

  @override
  Future<String> uploadPhoto({
    required String nip,
    required List<int> bytes,
    required String filename,
    required String contentType,
  }) async => '/uploads/foto-profil/test.jpg';

  @override
  Future<void> forgotPassword(String nip) async {}

  @override
  Future<void> resetPassword({
    required String nip,
    required String otp,
    required String newPassword,
  }) async {}

  @override
  Future<void> logout() async {}
}

class _FakeAttendanceService implements AttendanceService {
  @override
  Future<ScanResult> scan({
    required String nip,
    required ScanType requestedType,
    required String scannedToken,
  }) async => ScanResult(
    success: true,
    requestedType: requestedType,
    status: AttendanceStatus.tepatWaktu,
    timestamp: DateTime(2026, 12, 28, 8, 5),
    message: 'Presensi berhasil.',
  );

  @override
  Future<DailyAttendance?> getToday(String nip) async {
    final date = DateTime(2026, 12, 28);
    return DailyAttendance(
      date: date,
      jamMasuk: DateTime(2026, 12, 28, 8, 5),
      jamPulang: DateTime(2026, 12, 28, 16, 10),
      statusMasuk: AttendanceStatus.tepatWaktu,
      statusPulang: AttendanceStatus.lembur,
      lemburMenit: 10,
    );
  }

  @override
  Future<List<DailyAttendance>> getHistory(
    String nip, {
    required DateTime month,
  }) async => [
    DailyAttendance(
      date: DateTime(2026, 12, 25),
      statusMasuk: AttendanceStatus.izinCuti,
    ),
    DailyAttendance(
      date: DateTime(2026, 12, 31),
      statusMasuk: AttendanceStatus.izinCuti,
    ),
    DailyAttendance(
      date: DateTime(2026, 12, 24),
      jamMasuk: DateTime(2026, 12, 24, 8, 0),
      jamPulang: DateTime(2026, 12, 24, 16, 5),
      statusMasuk: AttendanceStatus.tepatWaktu,
      statusPulang: AttendanceStatus.diterima,
    ),
    DailyAttendance(
      date: DateTime(2026, 12, 28),
      jamMasuk: DateTime(2026, 12, 28, 8, 5),
      jamPulang: DateTime(2026, 12, 28, 16, 10),
      statusMasuk: AttendanceStatus.tepatWaktu,
      statusPulang: AttendanceStatus.lembur,
      lemburMenit: 10,
    ),
    DailyAttendance(
      date: DateTime(2026, 12, 26),
      jamMasuk: DateTime(2026, 12, 26, 8, 35),
      jamPulang: DateTime(2026, 12, 26, 12, 5),
      statusMasuk: AttendanceStatus.terlambat,
      statusPulang: AttendanceStatus.diterima,
      terlambatMenit: 20,
    ),
  ];

  @override
  void warmUpLocation() {}
}

class _FakeLeaveService implements LeaveService {
  @override
  Future<List<LeaveRequest>> getMyLeaveRequests(String nip) async => [
    LeaveRequest(
      id: 'LV-1',
      type: LeaveType.izin,
      startDate: DateTime(2026, 12, 25),
      endDate: DateTime(2026, 12, 25),
      reason:
          'Keperluan keluarga mendesak di luar kota dan harus hadir langsung.',
      submittedAt: DateTime(2026, 12, 27, 10, 0),
      status: LeaveStatus.menunggu,
    ),
    LeaveRequest(
      id: 'LV-2',
      type: LeaveType.cuti,
      startDate: DateTime(2026, 12, 31),
      endDate: DateTime(2026, 12, 31),
      reason: 'Cuti tahunan.',
      submittedAt: DateTime(2026, 12, 19, 7, 30),
      status: LeaveStatus.disetujui,
    ),
  ];

  @override
  Future<LeaveRequest> submit({
    required String nip,
    required LeaveType type,
    required DateTime startDate,
    required DateTime endDate,
    required String reason,
    PlatformFile? attachment,
  }) async => LeaveRequest(
    id: 'LV-3',
    type: type,
    startDate: startDate,
    endDate: endDate,
    reason: reason,
    submittedAt: DateTime(2026, 12, 28),
  );

  @override
  Future<bool> isOnApprovedLeave(String nip, DateTime date) async => false;
}

class _FakeNotificationService implements NotificationService {
  @override
  Future<List<AppNotification>> getNotifications(String nip) async => [
    AppNotification(
      id: 'N-1',
      type: NotificationType.piket,
      title: 'Jadwal Piket Sabtu',
      description:
          'Anda dijadwalkan piket pada Sabtu, 3 Januari 2027 pukul 09.00 WIB.',
      createdAt: DateTime(2026, 12, 28, 9, 15),
    ),
    AppNotification(
      id: 'N-2',
      type: NotificationType.izinCuti,
      title: 'Pengajuan Izin Disetujui',
      description: 'Pengajuan izin Anda telah disetujui oleh Admin/Atasan.',
      createdAt: DateTime(2026, 12, 27, 14, 40),
      read: true,
    ),
  ];

  @override
  Future<int> unreadCount(String nip) async => 1;

  @override
  Future<void> markAllRead(String nip) async {}
}

class _EmptyNotificationService implements NotificationService {
  @override
  Future<List<AppNotification>> getNotifications(String nip) async => [];

  @override
  Future<int> unreadCount(String nip) async => 0;

  @override
  Future<void> markAllRead(String nip) async {}
}

class _NotificationHost extends StatelessWidget {
  const _NotificationHost();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () => showNotificationPanel(context, _testUser.nip),
            child: const Text('Buka Notifikasi'),
          ),
        ),
      ),
    );
  }
}

class _FakeSettingsService implements SettingsService {
  @override
  Future<WorkSchedule> getWorkSchedule() async => const WorkSchedule(
    jamMasuk: TimeOfDay(hour: 8, minute: 0),
    jamPulang: TimeOfDay(hour: 16, minute: 0),
    toleransiMenit: 15,
    officeLatitude: -7.5188,
    officeLongitude: 111.8965,
    radiusMeters: 50,
    sabtuJamMasuk: TimeOfDay(hour: 9, minute: 0),
    sabtuJamPulang: TimeOfDay(hour: 12, minute: 0),
  );

  @override
  Future<bool> isAssignedSaturdayPiket(String nip) async => true;

  @override
  Future<List<PiketAssignment>> getMyPiket() async => [
    PiketAssignment(tanggal: DateTime(2027, 1, 3), source: 'rotation'),
  ];

  @override
  Future<List<DateTime>> getNationalHolidays() async => [];
}

Future<void> _setSurface(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Widget _app({
  required Widget home,
  required double textScale,
  List<BlocProvider<dynamic>> providers = const [],
}) {
  final app = MaterialApp(
    theme: AppTheme.light,
    builder: (context, child) {
      final data = MediaQuery.of(context);
      return MediaQuery(
        data: data.copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      );
    },
    home: home,
  );
  if (providers.isEmpty) return app;
  return MultiBlocProvider(providers: providers, child: app);
}

Future<void> _pumpAuthScreen(
  WidgetTester tester,
  Widget screen, {
  required _TestConfig config,
}) async {
  await _setSurface(tester, config.size);
  final authBloc = _SeededAuthBloc(const AuthState(user: _testUser));
  addTearDown(authBloc.close);
  await tester.pumpWidget(
    _app(
      home: screen,
      textScale: config.textScale,
      providers: [BlocProvider<AuthBloc>.value(value: authBloc)],
    ),
  );
  await tester.pump();
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID', null);
  });

  setUp(() {
    AuthService.instance = _FakeAuthService();
    AttendanceService.instance = _FakeAttendanceService();
    LeaveService.instance = _FakeLeaveService();
    NotificationService.instance = _FakeNotificationService();
    SettingsService.instance = _FakeSettingsService();
  });

  List<BlocProvider<dynamic>> shellProviders(
    List<BlocBase<dynamic>> created,
  ) {
    final authBloc = _SeededAuthBloc(const AuthState(user: _testUser));
    final attendanceBloc = AttendanceBloc();
    final notificationBloc = NotificationBloc();
    final settingsBloc = SettingsBloc();
    created.addAll([
      authBloc,
      attendanceBloc,
      notificationBloc,
      settingsBloc,
    ]);
    return [
      BlocProvider<AuthBloc>.value(value: authBloc),
      BlocProvider<AttendanceBloc>.value(value: attendanceBloc),
      BlocProvider<NotificationBloc>.value(value: notificationBloc),
      BlocProvider<SettingsBloc>.value(value: settingsBloc),
    ];
  }

  group('Auth screens', () {
    for (final config in _configs) {
      testWidgets('LoginScreen at ${config.name}', (tester) async {
        await _setSurface(tester, config.size);
        final authBloc = AuthBloc();
        addTearDown(authBloc.close);
        await tester.pumpWidget(
          _app(
            home: const LoginScreen(),
            textScale: config.textScale,
            providers: [BlocProvider<AuthBloc>.value(value: authBloc)],
          ),
        );
        await tester.pump();
        expect(find.text('Masuk Sekarang'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('ForgotPasswordScreen at ${config.name}', (tester) async {
        await _setSurface(tester, config.size);
        await tester.pumpWidget(
          _app(
            home: const ForgotPasswordScreen(),
            textScale: config.textScale,
          ),
        );
        await tester.pump();
        expect(find.text('Kirim Kode OTP Pemulihan'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.enterText(find.byType(TextField).first, '3124510004');
        final submitButton = find.text('Kirim Kode OTP Pemulihan');
        await tester.ensureVisible(submitButton);
        await tester.pump();
        await tester.tap(submitButton);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('Verifikasi OTP & Buat Sandi'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('ChangePasswordScreen at ${config.name}', (tester) async {
        await _pumpAuthScreen(
          tester,
          const ChangePasswordScreen(isVoluntary: true),
          config: config,
        );
        expect(find.text('Simpan Perubahan'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('AddEmailScreen at ${config.name}', (tester) async {
        await _pumpAuthScreen(
          tester,
          const AddEmailScreen(),
          config: config,
        );
        expect(find.text('Simpan Email'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

  });

  group('Izin dan riwayat', () {
    for (final config in _configs) {
      testWidgets('LeaveFormScreen at ${config.name}', (tester) async {
        await _setSurface(tester, config.size);
        final authBloc = _SeededAuthBloc(const AuthState(user: _testUser));
        addTearDown(authBloc.close);
        await tester.pumpWidget(
          _app(
            home: const LeaveFormScreen(),
            textScale: config.textScale,
            providers: [BlocProvider<AuthBloc>.value(value: authBloc)],
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        expect(find.text('Pengajuan Izin & Cuti'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.tap(find.text('Riwayat'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        expect(find.text('Menunggu'), findsWidgets);
        expect(tester.takeException(), isNull);
      });

      testWidgets('HistoryScreen at ${config.name}', (tester) async {
        await _setSurface(tester, config.size);
        final authBloc = _SeededAuthBloc(const AuthState(user: _testUser));
        addTearDown(authBloc.close);
        await tester.pumpWidget(
          _app(
            home: const HistoryScreen(),
            textScale: config.textScale,
            providers: [BlocProvider<AuthBloc>.value(value: authBloc)],
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        expect(find.text('Riwayat Kehadiran'), findsOneWidget);
        expect(tester.takeException(), isNull);

        for (var i = 0; i < 6; i++) {
          await tester.drag(
            find.byType(CustomScrollView),
            const Offset(0, -350),
          );
          await tester.pump();
        }
        expect(find.text('Piket Sabtu'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('HistoryScreen sorts shuffled attendance across filters', (
      tester,
    ) async {
      await _setSurface(tester, const Size(412, 915));
      final authBloc = _SeededAuthBloc(const AuthState(user: _testUser));
      addTearDown(authBloc.close);
      await tester.pumpWidget(
        _app(
          home: const HistoryScreen(),
          textScale: 1.0,
          providers: [BlocProvider<AuthBloc>.value(value: authBloc)],
        ),
      );
      await tester.pumpAndSettle();

      final dates = [
        DateTime(2026, 12, 28),
        DateTime(2026, 12, 26),
        DateTime(2026, 12, 25),
        DateTime(2026, 12, 24),
      ];
      double topFor(DateTime date) => tester
          .getTopLeft(
            find.text(DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(date)),
          )
          .dy;

      for (var i = 0; i < dates.length - 1; i++) {
        expect(topFor(dates[i]), lessThan(topFor(dates[i + 1])));
      }

      final timelyFilter = find.text('Tepat Waktu (2)');
      await tester.ensureVisible(timelyFilter);
      await tester.tap(timelyFilter);
      await tester.pumpAndSettle();
      expect(topFor(dates[0]), lessThan(topFor(dates[3])));

      final lateFilter = find.text('Terlambat (1)');
      await tester.ensureVisible(lateFilter);
      await tester.tap(lateFilter);
      await tester.pumpAndSettle();
      expect(
        find.text(DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(dates[1])),
        findsOneWidget,
      );

      final otherFilter = find.text('Izin / Tidak Masuk');
      await tester.ensureVisible(otherFilter);
      await tester.tap(otherFilter);
      await tester.pumpAndSettle();
      expect(
        find.text(DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(dates[2])),
        findsOneWidget,
      );
    });

    testWidgets('HistoryScreen shows approved leave badge on both rows', (
      tester,
    ) async {
      await _setSurface(tester, const Size(412, 915));
      final authBloc = _SeededAuthBloc(const AuthState(user: _testUser));
      addTearDown(authBloc.close);
      await tester.pumpWidget(
        _app(
          home: const HistoryScreen(),
          textScale: 1.0,
          providers: [BlocProvider<AuthBloc>.value(value: authBloc)],
        ),
      );
      await tester.pumpAndSettle();

      final badges = tester
          .widgetList<LeaveTypeBadge>(find.byType(LeaveTypeBadge))
          .toList();
      expect(badges, hasLength(2));
      expect(badges.every((badge) => badge.type == LeaveType.cuti), isTrue);
      expect(LeaveTypeBadge.colorFor(LeaveType.cuti), AppColors.info);
    });
  });

  group('Profil dan notifikasi', () {
    for (final config in _configs) {
      testWidgets('ProfileScreen at ${config.name}', (tester) async {
        await _setSurface(tester, config.size);
        final authBloc = _SeededAuthBloc(const AuthState(user: _testUser));
        addTearDown(authBloc.close);
        await tester.pumpWidget(
          _app(
            home: const ProfileScreen(),
            textScale: config.textScale,
            providers: [BlocProvider<AuthBloc>.value(value: authBloc)],
          ),
        );
        await tester.pump();
        expect(find.text('Profil Pegawai'), findsOneWidget);
        expect(find.text('Keluar dari Akun'), findsOneWidget);
        expect(tester.takeException(), isNull);

        final about = find.text('Tentang Aplikasi');
        await tester.ensureVisible(about);
        await tester.pump();
        await tester.tap(about);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        expect(find.text('Aplikasi Presensi Pegawai v1.0.0'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('NotificationPanel at ${config.name}', (tester) async {
        await _setSurface(tester, config.size);
        await tester.pumpWidget(
          _app(
            home: const _NotificationHost(),
            textScale: config.textScale,
          ),
        );
        await tester.pump();
        await tester.tap(find.text('Buka Notifikasi'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        expect(find.text('Notifikasi & Informasi'), findsOneWidget);
        expect(find.text('Jadwal Piket Sabtu'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('NotificationPanel empty at 320x568 font 1.3', (
      tester,
    ) async {
      NotificationService.instance = _EmptyNotificationService();
      await _setSurface(tester, const Size(320, 568));
      await tester.pumpWidget(
        _app(home: const _NotificationHost(), textScale: 1.3),
      );
      await tester.pump();
      await tester.tap(find.text('Buka Notifikasi'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('Belum Ada Notifikasi'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('Scan', () {
    for (final config in _configs) {
      testWidgets('ScanSelectScreen at ${config.name}', (tester) async {
        await _setSurface(tester, config.size);
        final authBloc = _SeededAuthBloc(const AuthState(user: _testUser));
        addTearDown(authBloc.close);
        await tester.pumpWidget(
          _app(
            home: const ScanSelectScreen(),
            textScale: config.textScale,
            providers: [BlocProvider<AuthBloc>.value(value: authBloc)],
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        expect(find.text('Scan QR Presensi'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('ScanResultScreen at ${config.name}', (tester) async {
        await _setSurface(tester, config.size);
        await tester.pumpWidget(
          _app(
            home: ScanResultScreen(
              result: ScanResult(
                success: true,
                requestedType: ScanType.pulang,
                status: AttendanceStatus.lembur,
                timestamp: DateTime(2026, 12, 28, 16, 10),
                lemburMenit: 10,
                message: 'Presensi pulang berhasil.',
              ),
            ),
            textScale: config.textScale,
          ),
        );
        await tester.pump();
        expect(find.text('Kembali ke Beranda'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(
          _app(
            home: ScanResultScreen(
              result: ScanResult(
                success: false,
                requestedType: ScanType.masuk,
                status: AttendanceStatus.ditolakGeofence,
                timestamp: DateTime(2026, 12, 28, 8, 5),
                message:
                    'Anda berada di luar radius kantor. Dekatkan diri ke area kantor lalu coba lagi.',
              ),
            ),
            textScale: config.textScale,
          ),
        );
        await tester.pump();
        expect(find.text('Presensi Ditolak'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('Dashboard dan shell', () {
    for (final config in _configs) {
      testWidgets('DashboardScreen at ${config.name}', (tester) async {
        await _setSurface(tester, config.size);
        final created = <BlocBase<dynamic>>[];
        addTearDown(() async {
          for (final bloc in created) {
            await bloc.close();
          }
        });
        await tester.pumpWidget(
          _app(
            home: const DashboardScreen(),
            textScale: config.textScale,
            providers: shellProviders(created),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        expect(find.text('Status Presensi Hari Ini'), findsOneWidget);
        expect(find.text('Menu & Aksi Cepat'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      });

      testWidgets('MainShell at ${config.name}', (tester) async {
        await _setSurface(tester, config.size);
        final created = <BlocBase<dynamic>>[];
        addTearDown(() async {
          for (final bloc in created) {
            await bloc.close();
          }
        });
        await tester.pumpWidget(
          _app(
            home: const MainShell(),
            textScale: config.textScale,
            providers: shellProviders(created),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        expect(find.text('Beranda'), findsOneWidget);
        expect(find.text('Profil'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      });
    }
  });
}
