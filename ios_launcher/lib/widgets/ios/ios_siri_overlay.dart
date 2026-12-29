import 'dart:math' as math;
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/ios_animations.dart';
import '../../core/theme/ios_theme.dart';
import '../../providers/apps_provider.dart';
import '../../providers/launcher_provider.dart';
import '../../providers/voice_provider.dart';

class IosSiriOverlay extends StatefulWidget {
  const IosSiriOverlay({super.key});

  @override
  State<IosSiriOverlay> createState() => _IosSiriOverlayState();
}

class _IosSiriOverlayState extends State<IosSiriOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _glowCtrl;
  final TextEditingController _textCtrl = TextEditingController();
  bool _showKeyboardInput = false;

  @override
  void initState() {
    super.initState();
    _glowCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();
  }

  @override
  void dispose() {
    _glowCtrl.dispose();
    _textCtrl.dispose();
    super.dispose();
  }

  void _submitTyped(VoiceProvider voice) {
    final text = _textCtrl.text.trim();
    if (text.isEmpty) return;
    _textCtrl.clear();
    setState(() => _showKeyboardInput = false);
    voice.submitTextCommand(text, context: context);
  }

  @override
  Widget build(BuildContext context) {
    final voice = context.watch<VoiceProvider>();
    final launcher = context.watch<LauncherProvider>();
    final apps = context.watch<AppsProvider>();

    if (!voice.overlayVisible) {
      return const SizedBox.shrink();
    }

    final name = launcher.assistantName;
    final statusLabel = switch (voice.status) {
      VoiceAssistantStatus.listening => 'Listening...',
      VoiceAssistantStatus.processing => 'Thinking...',
      VoiceAssistantStatus.speaking => 'Speaking',
      VoiceAssistantStatus.standby => 'Say "$name"',
      VoiceAssistantStatus.idle => 'Tap orb to speak',
    };

    return Material(
      color: Colors.transparent,
        child: Stack(
          children: [
            // Tap outside to dismiss
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => voice.dismissOverlay(),
              child: ColoredBox(
                color: Colors.black.withValues(alpha: 0.34),
                child: const SizedBox.expand(),
              ),
            ),

            // iOS 18 Apple Intelligence Iridescent Edge Glow
            IgnorePointer(
              child: AnimatedBuilder(
                animation: _glowCtrl,
                builder: (ctx, _) => CustomPaint(
                  painter: _SiriEdgeGlowPainter(
                    progress: _glowCtrl.value,
                    audioLevel: voice.audioLevel,
                    active: voice.status == VoiceAssistantStatus.listening ||
                        voice.status == VoiceAssistantStatus.speaking,
                  ),
                  child: const SizedBox.expand(),
                ),
              ),
            ),

            // Bottom Siri / Jarvis Command & Response Dock
            Align(
              alignment: Alignment.bottomCenter,
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    14,
                    12,
                    14,
                    MediaQuery.of(context).viewInsets.bottom + 14,
                  ),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
                    decoration: ShapeDecoration(
                      color: const Color(0xF2121318),
                      shape: ContinuousRectangleBorder(
                        borderRadius: BorderRadius.circular(64),
                        side: BorderSide(
                          color: Colors.white.withValues(alpha: 0.16),
                          width: 0.9,
                        ),
                      ),
                      shadows: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.55),
                          blurRadius: 28,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Header Row
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [
                                    Color(0xFF007AFF),
                                    Color(0xFFAF52DE),
                                    Color(0xFFFF2D55),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Text(
                                name,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              statusLabel,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.68),
                                fontSize: 12.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const Spacer(),
                            if (voice.actionBadge != null) ...[
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  voice.actionBadge!,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                            ],
                            GestureDetector(
                              onTap: () => voice.dismissOverlay(),
                              child: Container(
                                width: 28,
                                height: 28,
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.12),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  CupertinoIcons.xmark,
                                  color: Colors.white70,
                                  size: 14,
                                ),
                              ),
                            ),
                          ],
                        ),

                        // Live User Transcript
                        if (voice.liveTranscript.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          Text(
                            '"${voice.liveTranscript}"',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.65),
                              fontSize: 14.5,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ],

                        // Assistant Spoken Reply
                        if (voice.assistantReply.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(
                            voice.assistantReply,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                              height: 1.35,
                            ),
                          ),
                        ] else if (voice.liveTranscript.isEmpty) ...[
                          const SizedBox(height: 10),
                          Text(
                            'Ask anything — check notifications, call contacts, control your phone, or open any app.',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.56),
                              fontSize: 13.5,
                              height: 1.3,
                            ),
                          ),
                        ],

                        // Interactive Notification Cards (when inspecting notifications)
                        if (voice.highlightedNotifications.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxHeight: 165),
                            child: ListView.separated(
                              shrinkWrap: true,
                              physics: const BouncingScrollPhysics(),
                              itemCount: voice.highlightedNotifications.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 7),
                              itemBuilder: (ctx, idx) {
                                final item =
                                    voice.highlightedNotifications[idx];
                                return GestureDetector(
                                  onTap: () async {
                                    await voice.dismissOverlay();
                                    await apps.openNotification(item.key);
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 9,
                                    ),
                                    decoration: BoxDecoration(
                                      color:
                                          Colors.white.withValues(alpha: 0.09),
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                item.title.isNotEmpty
                                                    ? '${item.appName} • ${item.title}'
                                                    : item.appName,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                              if (item.text.isNotEmpty)
                                                Text(
                                                  item.text,
                                                  maxLines: 2,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    color: Colors.white
                                                        .withValues(
                                                            alpha: 0.72),
                                                    fontSize: 12,
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        const Icon(
                                          CupertinoIcons.chevron_right,
                                          color: Colors.white38,
                                          size: 14,
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ],

                        // Quick Suggestion Chips
                        if (voice.highlightedNotifications.isEmpty &&
                            !_showKeyboardInput) ...[
                          const SizedBox(height: 12),
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            physics: const BouncingScrollPhysics(),
                            child: Row(
                              children: [
                                _VoicePromptChip(
                                  label: 'Which apps have notifications?',
                                  onTap: () => voice.submitTextCommand(
                                    'Which apps have notifications?',
                                    context: context,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                _VoicePromptChip(
                                  label: 'Flashlight on',
                                  onTap: () => voice.submitTextCommand(
                                    'Flashlight on',
                                    context: context,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                _VoicePromptChip(
                                  label: 'Weather',
                                  onTap: () => voice.submitTextCommand(
                                    'What is the weather?',
                                    context: context,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                _VoicePromptChip(
                                  label: 'Battery',
                                  onTap: () => voice.submitTextCommand(
                                    'Battery level',
                                    context: context,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],

                        // Type-to-Assistant Input Bar
                        if (_showKeyboardInput) ...[
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: CupertinoTextField(
                                  controller: _textCtrl,
                                  autofocus: true,
                                  placeholder: 'Type a command to $name...',
                                  placeholderStyle: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.4),
                                  ),
                                  style: const TextStyle(color: Colors.white),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.10),
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  onSubmitted: (_) => _submitTyped(voice),
                                ),
                              ),
                              const SizedBox(width: 8),
                              GestureDetector(
                                onTap: () => _submitTyped(voice),
                                child: Container(
                                  width: 38,
                                  height: 38,
                                  decoration: const BoxDecoration(
                                    color: IosColors.systemBlue,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    CupertinoIcons.arrow_up,
                                    color: Colors.white,
                                    size: 18,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],

                        const SizedBox(height: 14),

                        // Bottom Controls: Keyboard Toggle | Reactive Liquid Orb | Mute/Stop
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            IosSpringButton(
                              pressedScale: 0.88,
                              showGlassFlash: false,
                              onTap: () => setState(
                                () => _showKeyboardInput = !_showKeyboardInput,
                              ),
                              child: Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.10),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  _showKeyboardInput
                                      ? CupertinoIcons.mic_fill
                                      : CupertinoIcons.keyboard,
                                  color: Colors.white70,
                                  size: 19,
                                ),
                              ),
                            ),
                            GestureDetector(
                              onTap: () {
                                if (voice.status ==
                                    VoiceAssistantStatus.listening) {
                                  voice.dismissOverlay();
                                } else {
                                  voice.activateManually(context: context);
                                }
                              },
                              child: AnimatedBuilder(
                                animation: _glowCtrl,
                                builder: (ctx, _) => _SiriOrb(
                                  progress: _glowCtrl.value,
                                  audioLevel: voice.audioLevel,
                                  isListening: voice.status ==
                                      VoiceAssistantStatus.listening,
                                  isSpeaking: voice.status ==
                                      VoiceAssistantStatus.speaking,
                                ),
                              ),
                            ),
                            IosSpringButton(
                              pressedScale: 0.88,
                              showGlassFlash: false,
                              onTap: () => voice.dismissOverlay(),
                              child: Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.10),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  CupertinoIcons.stop_fill,
                                  color: Colors.white70,
                                  size: 17,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
  }
}

class _VoicePromptChip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _VoicePromptChip({
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.14),
            width: 0.7,
          ),
        ),
        child: Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

class _SiriOrb extends StatelessWidget {
  final double progress;
  final double audioLevel;
  final bool isListening;
  final bool isSpeaking;

  const _SiriOrb({
    required this.progress,
    required this.audioLevel,
    required this.isListening,
    required this.isSpeaking,
  });

  @override
  Widget build(BuildContext context) {
    final pulse = isListening
        ? (1.0 + audioLevel * 0.22)
        : (isSpeaking ? 1.0 + 0.08 * math.sin(progress * 6 * math.pi) : 1.0);

    return Transform.scale(
      scale: pulse,
      child: Container(
        width: 64,
        height: 64,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: SweepGradient(
            transform: GradientRotation(progress * 2 * math.pi),
            colors: const [
              Color(0xFF007AFF),
              Color(0xFF5AC8FA),
              Color(0xFFAF52DE),
              Color(0xFFFF2D55),
              Color(0xFFFF9500),
              Color(0xFF007AFF),
            ],
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFAF52DE)
                  .withValues(alpha: isListening ? 0.58 : 0.34),
              blurRadius: isListening ? 24 : 14,
              spreadRadius: isListening ? 2 : 0,
            ),
          ],
        ),
        padding: const EdgeInsets.all(3),
        child: Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              center: const Alignment(-0.3, -0.3),
              colors: [
                Colors.white.withValues(alpha: 0.45),
                const Color(0xFF1A1C2A).withValues(alpha: 0.85),
                Colors.black,
              ],
            ),
          ),
          child: Icon(
            isListening
                ? CupertinoIcons.waveform
                : (isSpeaking
                    ? CupertinoIcons.speaker_2_fill
                    : CupertinoIcons.mic_fill),
            color: Colors.white,
            size: 24,
          ),
        ),
      ),
    );
  }
}

class _SiriEdgeGlowPainter extends CustomPainter {
  final double progress;
  final double audioLevel;
  final bool active;

  const _SiriEdgeGlowPainter({
    required this.progress,
    required this.audioLevel,
    required this.active,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(
      rect.deflate(2),
      const Radius.circular(36),
    );

    final stroke = active ? (5.5 + audioLevel * 7.0) : 3.5;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..maskFilter = MaskFilter.blur(
        BlurStyle.normal,
        active ? (10 + audioLevel * 10) : 7,
      )
      ..shader = SweepGradient(
        center: Alignment.center,
        transform: GradientRotation(progress * 2 * math.pi),
        colors: const [
          Color(0xFF007AFF),
          Color(0xFF5AC8FA),
          Color(0xFFAF52DE),
          Color(0xFFFF2D55),
          Color(0xFFFF9500),
          Color(0xFF007AFF),
        ],
      ).createShader(rect);

    canvas.drawRRect(rrect, paint);
  }

  @override
  bool shouldRepaint(covariant _SiriEdgeGlowPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.audioLevel != audioLevel ||
      oldDelegate.active != active;
}
