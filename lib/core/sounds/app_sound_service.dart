import 'package:audioplayers/audioplayers.dart';

class AppSoundService {
  AppSoundService._();

  static final AudioPlayer _player = AudioPlayer();

  static bool enabled = true;

  static double masterVolume = 0.75;

  static Future<void> playTap() =>
      _play('sounds/tap.mp3', volume: 0.45);

  static Future<void> playSuccess() =>
      _play('sounds/success.mp3');

  static Future<void> playError() =>
      _play('sounds/fail_soft.mp3', volume: 0.55);

  static Future<void> playAchievement() =>
      _play('sounds/achievement.mp3');

  static Future<void> playReward() =>
      _play('sounds/reward.mp3');

  static Future<void> playChallenge() =>
      _play('sounds/challenge.mp3');

  static Future<void> _play(
      String asset, {
        double volume = 1,
      }) async {
    if (!enabled) return;

    try {
      await _player.stop();

      await _player.play(
        AssetSource(asset),
        volume: volume * masterVolume,
      );
    } catch (_) {}
  }

  static Future<void> enable() async {
    enabled = true;
  }

  static Future<void> disable() async {
    enabled = false;
    await _player.stop();
  }

  static Future<void> setMasterVolume(double value) async {
    masterVolume = value.clamp(0.0, 1.0);
  }
}