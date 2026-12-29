import 'package:audioplayers/audioplayers.dart';

/// Memutar suara pendek untuk hasil percobaan scan absensi.
///
/// Suara hanya pelengkap: setiap kegagalan memutar audio ditelan agar
/// tidak mengganggu alur absensi.
class AttendanceSoundService {
  AttendanceSoundService._();

  static final AttendanceSoundService instance = AttendanceSoundService._();

  final AudioPlayer _player = AudioPlayer();

  Future<void> playSuccess() => _play('sounds/scan_success.wav');

  Future<void> playFailure() => _play('sounds/scan_failure.wav');

  Future<void> _play(String assetPath) async {
    try {
      await _player.stop();
      await _player.play(AssetSource(assetPath));
    } catch (_) {
      // Diabaikan dengan sengaja: audio tidak boleh memblokir absensi.
    }
  }

  Future<void> dispose() async {
    try {
      await _player.dispose();
    } catch (_) {}
  }
}
