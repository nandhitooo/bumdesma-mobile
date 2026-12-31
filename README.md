# E-Absensi

Aplikasi mobile presensi pegawai berbasis QR Code untuk **BUMDESMA Podo Rukun LKD**.
Aplikasi dibuat dengan Flutter, memakai backend REST API, dan memvalidasi absensi
dengan token QR kantor serta geofencing lokasi (jarak GPS ke kantor).

## Fitur

- **Login** dengan NIP dan kata sandi, termasuk alur wajib ganti kata sandi pada
  login pertama.
- **Lupa kata sandi** lewat kode OTP yang dikirim ke email pemulihan, serta
  tautkan/ubah email pemulihan dari menu profil.
- **Dashboard**: ringkasan absensi hari ini, jadwal piket berikutnya, panel
  notifikasi, tombol aksi cepat, dan info kantor.
- **Scan QR**: pilih Absen Masuk atau Absen Pulang, pindai QR dengan kamera
  (`mobile_scanner`), lalu app memvalidasi token QR kantor dan geofencing
  (jarak GPS ke kantor memakai rumus Haversine). Hasil scan ditampilkan di
  layar hasil (tepat waktu, terlambat, diterima, lembur, atau ditolak).
- **Pengajuan Izin, Sakit, dan Cuti**: rentang tanggal, alasan, lampiran file
  (`.pdf`/`.docx`), dan status pengajuan.
- **Riwayat**: daftar absensi bulanan.
- **Notifikasi**: panel notifikasi di dalam app dengan jumlah notifikasi belum
  dibaca, ditambah push notification FCM ke notif bar (channel `piket` dan
  `izin_cuti`) bila push diaktifkan di `.env`.
- **Profil**: data pegawai, salin NIP, ubah email, ubah kata sandi, info
  aplikasi, dan keluar akun.
- **Navigasi bawah**: Beranda, Izin, Scan, Riwayat, Profil.

## Teknologi

- **Framework**: Flutter dengan constraint `>=3.44.0 <3.51.0`, Dart SDK
  `>=3.12.0 <4.0.0` (lihat `pubspec.yaml`).
- **State management**: `flutter_bloc` dan `equatable`.
- **Networking**: `http`, `http_parser`, `mime`.
- **Konfigurasi**: `flutter_dotenv`.
- **QR**: `mobile_scanner`.
- **Lokasi & geofencing**: `geolocator`, `permission_handler`,
  `google_maps_flutter`.
- **Lampiran**: `file_picker`.
- **Sesi**: `flutter_secure_storage`.
- **Push notification**: `firebase_core`, `firebase_messaging`,
  `flutter_local_notifications`, `timezone`.
- **Tanggal**: `intl`.
- **UI**: `material_ui`, `cupertino_icons`.
- **Development**: `flutter_launcher_icons`, `flutter_lints`.

## Struktur folder

```
lib/
  blocs/
    auth/           auth_bloc.dart, auth_event.dart, auth_state.dart
    attendance/     attendance_bloc.dart, attendance_event.dart, attendance_state.dart
    notification/   notification_bloc.dart, notification_event.dart, notification_state.dart
    settings/       settings_bloc.dart, settings_event.dart, settings_state.dart
  core/
    env/            env.dart (pembacaan .env)
    network/        api_client.dart, session_store.dart
    theme/          app_theme.dart
    utils/          geo_utils.dart (Haversine)
  models/           user, attendance, leave_request, notification_item,
                    piket_assignment, work_schedule
  services/         auth, attendance, leave, settings, notification
                    (interface + implementasi HTTP) dan fcm_push_service.dart
  screens/
    login/          login_screen, forgot_password_screen,
                    change_password_screen, add_email_screen
    dashboard/      dashboard_screen + widgets/
    scan/           scan_select_screen, scan_camera_screen, result/
    leave/          leave_form_screen
    history/        history_screen
    notification/   notification_panel
    profile/        profile_screen
  shell/            main_shell.dart (navigasi bawah)
  widgets/          app_header, section_card, status_badge
  main.dart
assets/images/      podo-rukun.png (logo & ikon aplikasi)
docs/               push_notifications.md
native_setup/       snippet wiring Google Maps API key ke Android/iOS native
test/               widget_test.dart
android/ ios/ linux/ web/   folder platform Flutter
.env.example        template variabel environment
```

## Alur BLoC

`lib/main.dart` memuat `.env`, mengatur locale tanggal Indonesia, memasang
implementasi HTTP untuk semua service, lalu menjalankan `MultiBlocProvider`
untuk empat BLoC. Layar memakai `context.read<XBloc>().add(...)` untuk mengirim
event, `BlocBuilder`/`BlocSelector` untuk membaca state, dan `BlocListener`
untuk navigasi atau snackbar. Semua state bersifat immutable, memakai
`Equatable`, dan diubah lewat `copyWith`.

| BLoC | Event | Isi state utama | Tanggung jawab |
| --- | --- | --- | --- |
| `AuthBloc` | `LoginRequested`, `ChangePasswordRequested`, `UpdateEmailRequested`, `LogoutRequested` | `user`, `operation`, `status`, `error` | Login dan error ramah koneksi, ganti kata sandi, ubah email, logout. Login memanggil `FcmPushService.start(nip)`; logout menunggu `FcmPushService.stop()` selesai sebelum `AuthService.logout()`. |
| `AttendanceBloc` | `TodayRefreshRequested(nip)`, `ScanRequested` | `today`, `todayStatus`, `scanStatus`, `scanResult`, `scanError`, `scanAttempt` | Memuat absensi hari ini dan menjalankan alur scan (token + geofencing), lalu memuat ulang data hari ini setelah scan. |
| `NotificationBloc` | `NotificationRefreshRequested(nip)`, `NotificationsCleared` | `unreadCount`, `status` | Memuat jumlah notifikasi belum dibaca; saat refresh gagal jumlah lama dipertahankan; panel bisa ditandai sudah dibaca. |
| `SettingsBloc` | `SettingsLoadIfNeeded`, `SettingsRefreshRequested` | `schedule`, `piketAssignments`, `status` | Memuat jadwal kerja dan jadwal piket sekali saat dibutuhkan (dengan penanganan gagal terpisah) serta getter `nextPiket`. |

## Prasyarat

- Flutter dengan versi dalam constraint `>=3.44.0 <3.51.0` dan Dart
  `>=3.12.0 <4.0.0` (dari `pubspec.yaml`). Jalankan `flutter doctor` untuk
  memastikan environment siap.
- JDK 17 untuk build Android (dipakai `sourceCompatibility`,
  `targetCompatibility`, dan `jvmTarget` di `android/app/build.gradle.kts`).
- Konfigurasi Android di repo: Gradle 9.5.0, AGP 9.3.1 dengan built-in Kotlin
  (`android.builtInKotlin=true`), `compileSdk` 37, `targetSdk` 36,
  `ndkVersion` 30.0.16248370.
- Untuk fitur push notification: file `android/app/google-services.json` dari
  Firebase (tidak di-commit; plugin google-services hanya diterapkan bila file
  ada). Langkah lengkap ada di `docs/push_notifications.md`.
- Untuk Google Maps: API key di `.env` dibaca SDK native, bukan runtime Dart.
  Snippet pemasangan ada di `native_setup/`.

## Konfigurasi `.env`

`.env` tidak di-commit (ada di `.gitignore`) dan terdaftar sebagai asset di
`pubspec.yaml`. Salin template dari `.env.example`, lalu isi dengan nilai
backend dan kantor Anda. Nama variabel yang dipakai:

```dotenv
MAPS_API_ANDROID=your-android-maps-api-key
MAPS_API_IOS=your-ios-maps-api-key
API_BASE_URL=https://api.absensi-bumdesma.example.com
OFFICE_LATITUDE=-7.000000
OFFICE_LONGITUDE=110.000000
OFFICE_RADIUS_METERS=50
PUSH_NOTIFICATIONS_ENABLED=false
```

> **`.env` ikut terbundel di APK** (terdaftar sebagai asset di `pubspec.yaml`).
> Jangan taruh secret server di `.env` (JWT secret, password DB, service account,
> dsb). Untuk production, `API_BASE_URL` wajib `https://`; build release tidak
> mengizinkan HTTP polos — cleartext hanya aktif di build debug. API key Google
> Maps juga publik di APK, jadi batasi di Google Cloud Console by package name
> (`com.bumdesma.absensi_bumdesma`) + SHA-1 fingerprint dan hanya untuk Maps SDK.

| Variabel | Fungsi |
| --- | --- |
| `MAPS_API_ANDROID`, `MAPS_API_IOS` | API key Google Maps untuk sisi native Android/iOS. |
| `API_BASE_URL` | URL dasar backend, **tanpa** akhiran `/api` (`ApiClient` yang menambahkan `/api`). |
| `OFFICE_LATITUDE`, `OFFICE_LONGITUDE` | Koordinat kantor untuk validasi geofencing. |
| `OFFICE_RADIUS_METERS` | Radius maksimal jarak dari kantor (meter). |
| `PUSH_NOTIFICATIONS_ENABLED` | `true` untuk mengaktifkan inisialisasi Firebase dan notifikasi push. |

Nilai di atas hanya contoh. Jangan menaruh key asli di file yang di-commit.

## Menjalankan aplikasi

Install dependency lebih dulu:

```bash
flutter pub get
```

Lalu atur `API_BASE_URL` sesuai cara menjalankan:

| Cara menjalankan | Nilai `API_BASE_URL` | Catatan |
| --- | --- | --- |
| HP/tablet fisik lewat USB | `http://localhost:5000` | Wajib jalankan `adb reverse tcp:5000 tcp:5000` di komputer. |
| Emulator Android (AVD) | `http://10.0.2.2:5000` | `10.0.2.2` adalah alias komputer host dari dalam emulator. |
| HP fisik lewat Wi-Fi | `http://<IP-LAN-komputer>:5000` | HP dan komputer di jaringan yang sama; port 5000 diizinkan firewall. |

Jalankan aplikasi:

```bash
flutter run
```

Untuk HP fisik lewat USB, mapping `adb reverse` hilang setiap kali adb restart
atau device tercabut. Gejalanya seperti backend mati. Jalankan ulang:

```bash
adb reverse tcp:5000 tcp:5000
adb reverse --list
```

Catatan:

- Backend harus berjalan di komputer yang sama dengan `API_BASE_URL`.
- Folder `web/` tersedia; versi web bisa dijalankan dengan
  `flutter run -d chrome`, tetapi push FCM dilewati di web (`FcmPushService`
  hanya aktif di Android/iOS).
- QR Code uji berisi token kantor: `BUMDESMA-PODORUKUN-LKD-OFFICE-TOKEN`
  (sama dengan `AttendanceService.validOfficeToken` di
  `lib/services/attendance_service.dart`).
- Saat menguji di emulator, samakan lokasi mock emulator dengan koordinat
  `OFFICE_LATITUDE`/`OFFICE_LONGITUDE` agar validasi geofencing lolos.

## Build APK

### Debug

```bash
flutter build apk --debug
```

Hasil build ada di `build/app/outputs/flutter-apk/app-debug.apk`. Build debug
mengizinkan HTTP polos (lewat `android/app/src/debug/AndroidManifest.xml`) untuk
backend lokal.

### Release (production)

1. Pastikan `.env` berisi `API_BASE_URL=https://...` (tanpa akhiran `/api`) dan
   tidak berisi secret server. Isi `.env` ikut terbundel di APK.
2. Batasi API key Google Maps di Google Cloud Console (package name
   `com.bumdesma.absensi_bumdesma` + SHA-1 keystore).
3. Buat keystore release SEKALI, lalu simpan file `.jks` dan password-nya di
   tempat aman:

   ```bash
   keytool -genkey -v -keystore android/app/upload-keystore.jks \
     -keyalg RSA -keysize 2048 -validity 10000 -alias upload
   ```

4. Salin `android/key.properties.example` menjadi `android/key.properties` dan
   isi `storePassword`, `keyPassword`, `keyAlias`, `storeFile`.
   `android/key.properties`, `*.jks`, dan `*.keystore` tidak di-commit.
5. Build:

   ```bash
   flutter build apk --release
   ```

   Hasil: `build/app/outputs/flutter-apk/app-release.apk`.

Catatan: bila `android/key.properties` belum ada, `flutter build apk --release`
tetap jalan memakai debug signing (hanya untuk uji coba) dan Gradle mencetak
peringatan. APK itu tidak boleh diunggah ke Play Store. Build release tidak
mengizinkan HTTP polos, jadi backend harus HTTPS.

## Pemeriksaan kode

```bash
flutter analyze
flutter test
```

## Catatan tambahan

- Nama tampilan aplikasi adalah **E-Absensi** (`android:label` di
  `AndroidManifest.xml`, `CFBundleDisplayName` di `Info.plist`, dan
  `MaterialApp.title`). Nama organisasi **BUMDESMA Podo Rukun LKD** tetap
  dipakai di teks identitas organisasi.
- Ikon launcher Android/iOS di-generate dari `assets/images/podo-rukun.png`
  lewat `dart run flutter_launcher_icons`. Ikon notifikasi lokal Android
  memakai `@mipmap/ic_launcher`.
- Docs push notification: `docs/push_notifications.md`.
