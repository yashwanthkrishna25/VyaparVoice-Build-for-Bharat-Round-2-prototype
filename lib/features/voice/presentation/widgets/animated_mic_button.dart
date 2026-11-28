import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/models/voice_status.dart';

/// Hero animated microphone control with pulsing concentric rings and live
/// equalizer wave bars when listening or processing.
class AnimatedMicButton extends StatefulWidget {
  const AnimatedMicButton({
    super.key,
    required this.status,
    required this.onPressed,
    this.onLongPressCancel,
  });

  final VoiceStatus status;
  final VoidCallback onPressed;
  final VoidCallback? onLongPressCancel;

  @override
  State<AnimatedMicButton> createState() => _AnimatedMicButtonState();
}

class _AnimatedMicButtonState extends State<AnimatedMicButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    );
    _syncAnimation();
  }

  @override
  void didUpdateWidget(covariant AnimatedMicButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.status != widget.status) {
      _syncAnimation();
    }
  }

  void _syncAnimation() {
    if (widget.status == VoiceStatus.listening ||
        widget.status == VoiceStatus.processing ||
        widget.status == VoiceStatus.saving) {
      _controller.repeat();
    } else {
      _controller.stop();
      _controller.value = 0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Color _orbColor() {
    switch (widget.status) {
      case VoiceStatus.listening:
        return VyaparColors.forestEmerald;
      case VoiceStatus.processing:
      case VoiceStatus.saving:
        return VyaparColors.harvestAmber;
      case VoiceStatus.error:
      case VoiceStatus.offline:
        return VyaparColors.errorRed;
      case VoiceStatus.success:
        return VyaparColors.successGreen;
      default:
        return VyaparColors.forestEmerald;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isListening = widget.status == VoiceStatus.listening;
    final isBusy = widget.status.isBusy;
    final orbColor = _orbColor();

    return SizedBox(
      width: 112,
      height: 112,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (isListening || isBusy)
            AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                return Stack(
                  alignment: Alignment.center,
                  children: [
                    _PulseRing(
                      progress: _controller.value,
                      color: orbColor,
                      maxSize: 112,
                    ),
                    _PulseRing(
                      progress: (_controller.value + 0.5) % 1.0,
                      color: orbColor,
                      maxSize: 112,
                    ),
                  ],
                );
              },
            ),
          Semantics(
            button: true,
            label: isListening ? 'Stop listening' : 'Tap microphone to speak',
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                key: const ValueKey('hero_mic_button'),
                customBorder: const CircleBorder(),
                onTap: widget.onPressed,
                onLongPress: widget.onLongPressCancel,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 240),
                  curve: Curves.easeOutCubic,
                  width: isListening ? 78 : 72,
                  height: isListening ? 78 : 72,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        orbColor,
                        Color.lerp(orbColor, Colors.black, 0.16)!,
                      ],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: orbColor.withValues(alpha: 0.35),
                        blurRadius: isListening ? 22 : 14,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Center(
                    child: isListening
                        ? _EqualizerBars(animation: _controller)
                        : isBusy
                            ? const SizedBox(
                                width: 28,
                                height: 28,
                                child: CircularProgressIndicator(
                                  strokeWidth: 3,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(
                                Icons.mic_rounded,
                                size: 34,
                                color: Colors.white,
                              ),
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

class _PulseRing extends StatelessWidget {
  const _PulseRing({
    required this.progress,
    required this.color,
    required this.maxSize,
  });

  final double progress;
  final Color color;
  final double maxSize;

  @override
  Widget build(BuildContext context) {
    final size = 72 + (maxSize - 72) * progress;
    final opacity = (1.0 - progress).clamp(0.0, 1.0) * 0.32;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: color.withValues(alpha: opacity),
          width: 2.5,
        ),
        color: color.withValues(alpha: opacity * 0.35),
      ),
    );
  }
}

class _EqualizerBars extends StatelessWidget {
  const _EqualizerBars({required this.animation});

  final Animation<double> animation;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(5, (index) {
            final phase = (animation.value * 2 * math.pi) + (index * 0.85);
            final height = 10 + (math.sin(phase).abs() * 18);
            return Container(
              width: 4,
              height: height,
              margin: const EdgeInsets.symmetric(horizontal: 2),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(4),
              ),
            );
          }),
        );
      },
    );
  }
}

