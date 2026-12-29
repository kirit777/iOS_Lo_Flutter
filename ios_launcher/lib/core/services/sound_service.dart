import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';

class IosFeedbackService {
  static final AudioPlayer _player = AudioPlayer();
  static bool _configured = false;

  static Future<void> _ensureConfigured() async {
    if (_configured) return;
    _configured = true;
    try {
      await _player.setReleaseMode(ReleaseMode.stop);
      await _player.setAudioContext(
        AudioContext(
          android: const AudioContextAndroid(
            isSpeakerphoneOn: false,
            stayAwake: false,
            contentType: AndroidContentType.sonification,
            usageType: AndroidUsageType.assistanceSonification,
            audioFocus: AndroidAudioFocus.none,
          ),
        ),
      );
    } catch (_) {}
  }

  static Future<void> tap({bool haptics = true, bool sounds = true}) async {
    if (haptics) {
      await HapticFeedback.lightImpact();
    }
    if (sounds) {
      await _playAsset('sounds/ios_tap.wav');
    }
  }

  static Future<void> heavy({bool haptics = true, bool sounds = true}) async {
    if (haptics) {
      await HapticFeedback.mediumImpact();
    }
    if (sounds) {
      await _playAsset('sounds/ios_pop.wav');
    }
  }

  static Future<void> lock({bool haptics = true, bool sounds = true}) async {
    if (haptics) {
      await HapticFeedback.selectionClick();
    }
    if (sounds) {
      await _playAsset('sounds/ios_lock.wav');
    }
  }

  static Future<void> _playAsset(String assetPath) async {
    try {
      await _ensureConfigured();
      await _player.stop();
      await _player.play(AssetSource(assetPath), volume: 0.7);
    } catch (_) {}
  }
}
