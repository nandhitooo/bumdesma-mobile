import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/network/api_client.dart';
import '../../core/network/session_store.dart';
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
    on<SessionRestoreRequested>(_onSessionRestoreRequested);
    on<SessionExpired>(_onSessionExpired);
    on<ChangePasswordRequested>(_onChangePasswordRequested);
    on<UpdateEmailRequested>(_onUpdateEmailRequested);
    on<UpdatePhotoRequested>(_onUpdatePhotoRequested);
    on<LogoutRequested>(_onLogoutRequested);

    ApiClient.instance.onSessionExpired = (reason) =>
        add(SessionExpired(reason: reason));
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
      await SessionStore.saveUser(user);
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
      final updatedUser = currentUser.copyWith(
        mustChangePassword: false,
        email: resolvedEmail,
        mustAddEmail: resolvedEmail == null || resolvedEmail.isEmpty,
      );
      await SessionStore.saveUser(updatedUser);
      emit(
        state.copyWith(
          user: updatedUser,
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
      final updatedUser = currentUser.copyWith(
        email: event.email,
        mustAddEmail: false,
      );
      await SessionStore.saveUser(updatedUser);
      emit(
        state.copyWith(
          user: updatedUser,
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

  Future<void> _onUpdatePhotoRequested(
    UpdatePhotoRequested event,
    Emitter<AuthState> emit,
  ) async {
    final currentUser = state.user;
    if (currentUser == null) return;

    emit(
      state.copyWith(
        operation: AuthOperation.updatePhoto,
        status: AuthStatus.loading,
        clearError: true,
      ),
    );

    try {
      final photoUrl = await AuthService.instance.uploadPhoto(
        nip: currentUser.nip,
        bytes: event.bytes,
        filename: event.filename,
        contentType: event.contentType,
      );
      final updatedUser = currentUser.copyWith(photoUrl: photoUrl);
      await SessionStore.saveUser(updatedUser);
      emit(
        state.copyWith(
          user: updatedUser,
          operation: AuthOperation.updatePhoto,
          status: AuthStatus.success,
          clearError: true,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          operation: AuthOperation.updatePhoto,
          status: AuthStatus.failure,
          error: e is AuthException
              ? e.message
              : _friendlyError(
                  e,
                  fallback: 'Gagal mengunggah foto profil. Coba lagi.',
                ),
        ),
      );
    }
  }

  Future<void> _onSessionRestoreRequested(
    SessionRestoreRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(
      state.copyWith(
        operation: AuthOperation.restore,
        status: AuthStatus.loading,
        clearError: true,
      ),
    );

    try {
      final accessToken = await SessionStore.getAccessToken();
      final refreshToken = await SessionStore.getRefreshToken();
      final nip = await SessionStore.getNip();
      final user = await SessionStore.getUser();

      if (accessToken == null ||
          accessToken.isEmpty ||
          refreshToken == null ||
          refreshToken.isEmpty ||
          nip == null ||
          nip.isEmpty ||
          user == null) {
        await SessionStore.clear();
        emit(
          state.copyWith(
            clearUser: true,
            operation: AuthOperation.restore,
            status: AuthStatus.failure,
            clearError: true,
          ),
        );
        return;
      }

      // Layar ganti password butuh password sementara yang tidak disimpan,
      // jadi sesi yang masih wajib ganti password tidak dipulihkan.
      if (user.mustChangePassword) {
        await SessionStore.clear();
        emit(
          state.copyWith(
            clearUser: true,
            operation: AuthOperation.restore,
            status: AuthStatus.failure,
            clearError: true,
          ),
        );
        return;
      }

      unawaited(FcmPushService.instance.start(nip: nip));
      emit(
        state.copyWith(
          user: user,
          operation: AuthOperation.restore,
          status: AuthStatus.success,
          clearError: true,
        ),
      );
    } catch (_) {
      try {
        await SessionStore.clear();
      } catch (_) {}
      emit(
        state.copyWith(
          clearUser: true,
          operation: AuthOperation.restore,
          status: AuthStatus.failure,
          clearError: true,
        ),
      );
    }
  }

  void _onSessionExpired(SessionExpired event, Emitter<AuthState> emit) {
    if (state.user == null &&
        state.operation == AuthOperation.sessionExpired) {
      return;
    }
    unawaited(FcmPushService.instance.stop());
    final accountInactive = event.reason == kAccountInactiveCode;
    emit(
      state.copyWith(
        clearUser: true,
        operation: AuthOperation.sessionExpired,
        status: AuthStatus.success,
        error: accountInactive
            ? 'Akun Anda telah dinonaktifkan. Silakan hubungi Admin.'
            : 'Sesi berakhir, silakan login lagi.',
      ),
    );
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
    // Kegagalan stop() tidak boleh menghalangi logout.
    try {
      await FcmPushService.instance.stop();
    } catch (_) {}
    try {
      await AuthService.instance.logout();
    } catch (_) {
      // Logout offline tetap berhasil: sesi lokal dibersihkan di bawah.
    }
    await SessionStore.clear();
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
