import 'package:audioplayers/audioplayers.dart';

class AppSoundService {
  AppSoundService._();

  static final AudioPlayer _player = AudioPlayer();

  static Future<void> playTap() async {
    await _play('sounds/tap.mp3');
  }

  static Future<void> playSuccess() async {
    await _play('sounds/success.mp3');
  }

  static Future<void> playError() async {
    await _play('sounds/fail_soft.mp3');
  }

  static Future<void> playAchievement() async {
    await _play('sounds/achievement.mp3');
  }

  static Future<void> playReward() async {
    await _play('sounds/reward.mp3');
  }

  static Future<void> playChallenge() async {
    await _play('sounds/challenge.mp3');
  }

  static Future<void> _play(String assetPath) async {
    try {
      await _player.stop();
      await _player.play(
        AssetSource(assetPath),
        volume: 0.7,
      );
    } catch (_) {}
  }
}