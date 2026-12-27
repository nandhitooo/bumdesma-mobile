import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'blocs/attendance/attendance_bloc.dart';
import 'blocs/auth/auth_bloc.dart';
import 'blocs/auth/auth_state.dart';
import 'blocs/notification/notification_bloc.dart';
import 'blocs/settings/settings_bloc.dart';
import 'core/env/env.dart';
import 'services/fcm_push_service.dart';
import 'core/theme/app_theme.dart';
import 'screens/login/login_screen.dart';
import 'screens/splash/splash_screen.dart';
import 'services/attendance_service.dart';
import 'services/auth_service.dart';
import 'services/http_attendance_service.dart';
import 'services/http_auth_service.dart';
import 'services/http_leave_service.dart';
import 'services/http_notification_service.dart';
import 'services/http_settings_service.dart';
import 'services/leave_service.dart';
import 'services/notification_service.dart';
import 'services/settings_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Env.load();
  await initializeDateFormatting('id_ID', null);

  if (Env.pushNotificationsEnabled) {
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  }

  AuthService.instance = HttpAuthService();
  AttendanceService.instance = HttpAttendanceService();
  LeaveService.instance = HttpLeaveService();
  SettingsService.instance = HttpSettingsService();
  NotificationService.instance = HttpNotificationService();

  runApp(const AppRoot());
}

class AppRoot extends StatelessWidget {
  const AppRoot({super.key});

  @override
  Widget build(BuildContext context) {
    return const AbsensiBumdesmaApp();
  }
}

class AbsensiBumdesmaApp extends StatefulWidget {
  const AbsensiBumdesmaApp({super.key});

  @override
  State<AbsensiBumdesmaApp> createState() => _AbsensiBumdesmaAppState();
}

class _AbsensiBumdesmaAppState extends State<AbsensiBumdesmaApp> {
  final _navigatorKey = GlobalKey<NavigatorState>();
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => AuthBloc()),
        BlocProvider(create: (_) => AttendanceBloc()),
        BlocProvider(create: (_) => NotificationBloc()),
        BlocProvider(create: (_) => SettingsBloc()),
      ],
      child: BlocListener<AuthBloc, AuthState>(
        listenWhen: (previous, current) =>
            previous != current &&
            current.operation == AuthOperation.sessionExpired &&
            current.status == AuthStatus.success,
        listener: (context, state) {
          final navigator = _navigatorKey.currentState;
          if (navigator != null) {
            navigator.pushAndRemoveUntil(
              MaterialPageRoute(builder: (_) => const LoginScreen()),
              (route) => false,
            );
          }
          _messengerKey.currentState?.showSnackBar(
            SnackBar(
              content: Text(
                state.error ?? 'Sesi berakhir, silakan login lagi.',
              ),
            ),
          );
        },
        child: MaterialApp(
          title: 'E-Absensi',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          navigatorKey: _navigatorKey,
          scaffoldMessengerKey: _messengerKey,
          home: const SplashScreen(),
        ),
      ),
    );
  }
}
