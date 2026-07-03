import 'package:audioplayers/audioplayers.dart';

class SoundService {
  SoundService._();

  static final SoundService instance = SoundService._();

  final AudioPlayer _player = AudioPlayer();

  bool enabled = true;

  Future<void> _play(String fileName) async {
    if (!enabled) return;

    try {
      await _player.stop();
      await _player.play(
        AssetSource('sounds/$fileName'),
      );
    } catch (_) {
      // El sonido nunca debe romper la app.
    }
  }

  Future<void> tap() => _play('tap.mp3');

  Future<void> success() => _play('success.mp3');

  Future<void> fail() => _play('fail_soft.mp3');

  Future<void> reward() => _play('reward.mp3');

  Future<void> achievement() => _play('achievement.mp3');
}