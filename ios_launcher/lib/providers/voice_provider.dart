import 'dart:async';
import 'package:flutter/cupertino.dart';
import 'package:permission_handler/permission_handler.dart';
import '../core/services/jarvis_brain_service.dart';
import '../core/services/native_launcher_service.dart';
import '../core/services/sound_service.dart';
import '../models/ios_notification.dart';
import 'apps_provider.dart';
import 'launcher_provider.dart';

enum VoiceAssistantStatus { idle, standby, listening, processing, speaking }

class VoiceProvider extends ChangeNotifier {
  final LauncherProvider launcher;
  final AppsProvider apps;

  StreamSubscription<JsonRecord>? _sub;
  BuildContext? _boundContext;

  VoiceAssistantStatus _status = VoiceAssistantStatus.idle;
  bool _overlayVisible = false;
  double _audioLevel = 0.0;
  String _liveTranscript = '';
  String _assistantReply = '';
  String? _actionBadge;
  List<IosNotificationItem> _highlightedNotifications = [];

  bool _awaitingNotifSelection = false;
  String? _focusedAppName;
  String? _focusedNotifKey;

  VoiceProvider({
    required this.launcher,
    required this.apps,
  });

  VoiceAssistantStatus get status => _status;
  bool get overlayVisible => _overlayVisible;
  double get audioLevel => _audioLevel;
  String get liveTranscript => _liveTranscript;
  String get assistantReply => _assistantReply;
  String? get actionBadge => _actionBadge;
  List<IosNotificationItem> get highlightedNotifications =>
      _highlightedNotifications;

  void attachContext(BuildContext context) {
    _boundContext = context;
  }

  Future<void> init() async {
    _sub ??= NativeLauncherService.voiceEventStream().listen(
      _handleNativeEvent,
      onError: (_) {},
    );
    final micGranted = await Permission.microphone.isGranted;
    await NativeLauncherService.configureVoice(
      wakeWord: launcher.assistantName,
      alwaysListen: micGranted && launcher.voiceWakeEnabled,
      speechRate: launcher.voiceRate,
      pitch: launcher.voicePitch,
    );
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  Future<void> activateManually({BuildContext? context}) async {
    if (context != null) _boundContext = context;
    final mic = await Permission.microphone.request();
    if (!mic.isGranted) {
      _overlayVisible = true;
      _status = VoiceAssistantStatus.idle;
      _assistantReply =
          'Microphone permission is required so ${launcher.assistantName} can hear your voice.';
      _actionBadge = 'Mic Permission';
      notifyListeners();
      return;
    }

    await IosFeedbackService.heavy(
      haptics: launcher.hapticsEnabled,
      sounds: launcher.soundsEnabled,
    );

    _overlayVisible = true;
    _status = VoiceAssistantStatus.listening;
    _liveTranscript = '';
    _assistantReply = '';
    _actionBadge = null;
    notifyListeners();

    await NativeLauncherService.startVoiceCommand();
  }

  Future<void> dismissOverlay() async {
    _overlayVisible = false;
    _audioLevel = 0.0;
    _awaitingNotifSelection = false;
    _focusedAppName = null;
    _focusedNotifKey = null;
    notifyListeners();
    await NativeLauncherService.stopSpeaking();
    await NativeLauncherService.stopVoiceListening();
  }

  Future<void> submitTextCommand(
    String text, {
    BuildContext? context,
  }) async {
    if (context != null) _boundContext = context;
    final clean = text.trim();
    if (clean.isEmpty) return;
    _overlayVisible = true;
    _liveTranscript = clean;
    await _executeCommand(clean);
  }

  void _handleNativeEvent(JsonRecord event) {
    final type = (event['type'] as String?) ?? '';
    if (type == 'rms') {
      _audioLevel = ((event['value'] as num?) ?? 0.0).toDouble();
      notifyListeners();
      return;
    }

    if (type == 'state') {
      final s = (event['value'] as String?) ?? 'idle';
      _status = switch (s) {
        'standby' => VoiceAssistantStatus.standby,
        'listening' => VoiceAssistantStatus.listening,
        'speaking' => VoiceAssistantStatus.speaking,
        _ => VoiceAssistantStatus.idle,
      };
      if (_status != VoiceAssistantStatus.listening) {
        _audioLevel = 0.0;
      }
      notifyListeners();
      return;
    }

    if (type == 'partial') {
      _liveTranscript = (event['text'] as String?) ?? '';
      notifyListeners();
      return;
    }

    if (type == 'wake') {
      IosFeedbackService.heavy(
        haptics: launcher.hapticsEnabled,
        sounds: launcher.soundsEnabled,
      );
      _overlayVisible = true;
      _status = VoiceAssistantStatus.listening;
      _liveTranscript = '';
      _assistantReply = '';
      _actionBadge = launcher.assistantName;
      notifyListeners();
      return;
    }

    if (type == 'wake_with_command') {
      IosFeedbackService.heavy(
        haptics: launcher.hapticsEnabled,
        sounds: launcher.soundsEnabled,
      );
      final cmd = (event['text'] as String?) ?? '';
      _overlayVisible = true;
      _liveTranscript = cmd;
      _executeCommand(cmd);
      return;
    }

    if (type == 'command') {
      final cmd = (event['text'] as String?) ?? '';
      _liveTranscript = cmd;
      _executeCommand(cmd);
      return;
    }

    if (type == 'timeout') {
      _status = launcher.voiceWakeEnabled
          ? VoiceAssistantStatus.standby
          : VoiceAssistantStatus.idle;
      if (_assistantReply.isEmpty) {
        _assistantReply = 'Tap the orb or say "${launcher.assistantName}" anytime.';
      }
      notifyListeners();
      return;
    }

    if (type == 'error') {
      _status = launcher.voiceWakeEnabled
          ? VoiceAssistantStatus.standby
          : VoiceAssistantStatus.idle;
      _assistantReply =
          (event['text'] as String?) ?? 'Could not hear clearly. Tap to retry.';
      notifyListeners();
    }
  }

  Future<void> _executeCommand(String commandText) async {
    _status = VoiceAssistantStatus.processing;
    notifyListeners();

    final result = await JarvisBrainService.processCommand(
      rawCommand: commandText,
      launcher: launcher,
      apps: apps,
      context: _boundContext,
      awaitingNotifSelection: _awaitingNotifSelection,
      focusedAppName: _focusedAppName,
      focusedNotifKey: _focusedNotifKey,
    );

    _assistantReply = result.reply;
    _actionBadge = result.actionBadge;
    _highlightedNotifications = result.highlightedNotifications;
    _awaitingNotifSelection = result.awaitingNotifSelection;
    _focusedAppName = result.focusedAppName;
    _focusedNotifKey = result.focusedNotifKey;
    _status = VoiceAssistantStatus.speaking;
    notifyListeners();

    await NativeLauncherService.speakText(
      result.reply,
      listenAfter: result.followUpListen,
    );
  }
}
