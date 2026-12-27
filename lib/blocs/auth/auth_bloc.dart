import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/network/api_client.dart';
import '../../services/auth_service.dart';
import '../../services/fcm_push_service.dart';
import 'auth_event.dart';
import 'auth_state.dart';

/// Membedakan kegagalan JARINGAN dari kegagalan lain. Tanpa ini,
/// SocketException dari http.post (ApiClient) lolos sampai sini dan
/// ditelan jadi "Terjadi kesalahan. Coba lagi." — gejala backend mati
/// / adb reverse hilang tidak terlihat.
///
/// URL dalam pesan diambil dari ApiClient.baseUrl (hasil normalisasi
/// API_BASE_URL di .env + akhiran /api), jadi selalu cocok dengan
/// konfigurasi aktif — localhost + adb reverse (HP fisik), 10.0.2.2
/// (emulator), atau IP LAN (Wi-Fi).
String _friendlyError(Object e, {required String fallback}) {
  // SocketException (native) / ClientException (package http) = koneksi
  // gagal total atau terputus di tengah request. Dideteksi lewat string
  // supaya file ini tetap bisa dikompilasi untuk web (tanpa dart:io).
  final errorText = e.toString();
  final isConnectionFailure =
      errorText.contains('SocketException') ||
      errorText.contains('ClientException');
  if (!isConnectionFailure) return fallback;

  final url = ApiClient.instance.baseUrl;
  final port = Uri.parse(url).port;
  return 'Tidak bisa terhubung ke server ($url). Pastikan backend '
      'berjalan; kalau pakai HP fisik + adb reverse, jalankan: '
      'adb reverse tcp:$port tcp:$port';
}

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc() : super(const AuthState()) {
    on<LoginRequested>(_onLoginRequested);
    on<ChangePasswordRequested>(_onChangePasswordRequested);
    on<UpdateEmailRequested>(_onUpdateEmailRequested);
    on<LogoutRequested>(_onLogoutRequested);
  }

  Future<void> _onLoginRequested(
    LoginRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(
      state.copyWith(
        operation: AuthOperation.login,
        status: AuthStatus.loading,
        clearError: true,
      ),
    );

    try {
      final user = await AuthService.instance.login(
        nip: event.nip,
        password: event.password,
      );
      // Aktifkan push FCM untuk sesi ini: minta izin notifikasi (Android
      // 13+/iOS), lalu daftarkan token perangkat ke backend atas NIP ini
      // supaya keputusan izin/cuti & jadwal piket muncul di notif bar HP.
      // Fire-and-forget: login tidak boleh nunggu jaringan push.
      unawaited(FcmPushService.instance.start(nip: event.nip));
      emit(
        state.copyWith(
          user: user,
          operation: AuthOperation.login,
          status: AuthStatus.success,
          clearError: true,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          operation: AuthOperation.login,
          status: AuthStatus.failure,
          error: e is AuthException
              ? e.message
              : _friendlyError(e, fallback: 'Terjadi kesalahan. Coba lagi.'),
        ),
      );
    }
  }

  Future<void> _onChangePasswordRequested(
    ChangePasswordRequested event,
    Emitter<AuthState> emit,
  ) async {
    final currentUser = state.user;
    if (currentUser == null) return;

    emit(
      state.copyWith(
        operation: AuthOperation.changePassword,
        status: AuthStatus.loading,
        clearError: true,
      ),
    );

    try {
      await AuthService.instance.changePassword(
        nip: currentUser.nip,
        oldPassword: event.oldPassword,
        newPassword: event.newPassword,
        email: event.email,
      );
      final resolvedEmail = (event.email != null && event.email!.isNotEmpty)
          ? event.email
          : currentUser.email;
      emit(
        state.copyWith(
          user: currentUser.copyWith(
            mustChangePassword: false,
            email: resolvedEmail,
            mustAddEmail: resolvedEmail == null || resolvedEmail.isEmpty,
          ),
          operation: AuthOperation.changePassword,
          status: AuthStatus.success,
          clearError: true,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          operation: AuthOperation.changePassword,
          status: AuthStatus.failure,
          error: e is AuthException
              ? e.message
              : _friendlyError(e, fallback: 'Gagal mengubah password. Coba lagi.'),
        ),
      );
    }
  }

  Future<void> _onUpdateEmailRequested(
    UpdateEmailRequested event,
    Emitter<AuthState> emit,
  ) async {
    final currentUser = state.user;
    if (currentUser == null) return;

    emit(
      state.copyWith(
        operation: AuthOperation.updateEmail,
        status: AuthStatus.loading,
        clearError: true,
      ),
    );

    try {
      await AuthService.instance.updateEmail(
        nip: currentUser.nip,
        email: event.email,
      );
      emit(
        state.copyWith(
          user: currentUser.copyWith(email: event.email, mustAddEmail: false),
          operation: AuthOperation.updateEmail,
          status: AuthStatus.success,
          clearError: true,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          operation: AuthOperation.updateEmail,
          status: AuthStatus.failure,
          error: e is AuthException
              ? e.message
              : _friendlyError(e, fallback: 'Gagal menyimpan email. Coba lagi.'),
        ),
      );
    }
  }

  Future<void> _onLogoutRequested(
    LogoutRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(
      state.copyWith(
        operation: AuthOperation.logout,
        status: AuthStatus.loading,
        clearError: true,
      ),
    );

    // Lepas ikatan token push dengan NIP ini di backend SEBELUM sesi
    // dihapus: endpoint /api/push/unregister butuh Authorization Bearer,
    // yang sudah tidak ada kalau SessionStore sudah dibersihkan dulu.
    await FcmPushService.instance.stop();
    await AuthService.instance.logout();
    emit(
      state.copyWith(
        clearUser: true,
        operation: AuthOperation.logout,
        status: AuthStatus.success,
        clearError: true,
      ),
    );
  }
}
