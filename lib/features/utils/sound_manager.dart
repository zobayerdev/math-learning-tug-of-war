import 'package:audioplayers/audioplayers.dart';

class SoundManager {
  static final AudioPlayer _bgmPlayer = AudioPlayer();
  static bool isMuted = false;

  // ব্যাকগ্রাউন্ড মিউজিক চালু করা (লুপ মোডে)
  static Future<void> playBgm() async {
    if (isMuted) return;
    await _bgmPlayer.setReleaseMode(ReleaseMode.loop);
    await _bgmPlayer.setVolume(0.3); // মিউজিকের ভলিউম একটু কম রাখা ভালো
    await _bgmPlayer.play(AssetSource('sounds/bg_music.mp3'));
  }

  static Future<void> stopBgm() async {
    await _bgmPlayer.stop();
  }

  // ছোট সাউন্ড ইফেক্ট (SFX) প্লে করা (একসাথে একাধিক ক্লিক সাপোর্ট করবে)
  static Future<void> playSfx(String fileName) async {
    if (isMuted) return;
    final player = AudioPlayer();
    await player.setPlayerMode(PlayerMode.lowLatency);
    await player.play(AssetSource('sounds/$fileName'));
    player.onPlayerComplete.listen((_) => player.dispose());
  }
}
