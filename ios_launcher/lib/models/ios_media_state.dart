import 'dart:typed_data';

class IosMediaState {
  final bool hasActive;
  final bool isPlaying;
  final String title;
  final String artist;
  final String packageName;
  final String appName;
  final int durationMs;
  final int positionMs;
  final Uint8List? artworkBytes;

  const IosMediaState({
    this.hasActive = false,
    this.isPlaying = false,
    this.title = '',
    this.artist = '',
    this.packageName = '',
    this.appName = '',
    this.durationMs = 0,
    this.positionMs = 0,
    this.artworkBytes,
  });

  factory IosMediaState.fromMap(Map<dynamic, dynamic> map) {
    final rawArt = map['artwork'];
    Uint8List? bytes;
    if (rawArt is Uint8List && rawArt.isNotEmpty) {
      bytes = rawArt;
    }
    return IosMediaState(
      hasActive: (map['hasActive'] as bool?) ?? false,
      isPlaying: (map['isPlaying'] as bool?) ?? false,
      title: (map['title'] as String?) ?? '',
      artist: (map['artist'] as String?) ?? '',
      packageName: (map['packageName'] as String?) ?? '',
      appName: (map['appName'] as String?) ?? '',
      durationMs: (map['durationMs'] as num?)?.toInt() ?? 0,
      positionMs: (map['positionMs'] as num?)?.toInt() ?? 0,
      artworkBytes: bytes,
    );
  }

  double get progress {
    if (durationMs <= 0) return 0.35;
    return (positionMs / durationMs).clamp(0.0, 1.0);
  }
}
