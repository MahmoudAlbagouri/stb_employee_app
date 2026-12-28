import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:stb_core/motion/pressable.dart';
import 'package:stb_core/theme/stb_colors.dart';
import 'package:stb_core/theme/stb_tokens.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../../domain/today_attendance.dart';
import '../bloc/punch_bloc.dart';
import 'selfie_capture.dart';

/// زر البصمة: ينبض وهو جاهز وحوله مدار يدور، يهتز عند الرفض، ويعرض علامة صح
/// عند النجاح.
class PunchButton extends StatefulWidget {
  const PunchButton({required this.today, super.key});

  final TodayAttendance today;

  @override
  State<PunchButton> createState() => _PunchButtonState();
}

class _PunchButtonState extends State<PunchButton>
    with TickerProviderStateMixin {
  static const _size = 148.0;
  static const _ringArea = 228.0;
  static const _successHold = Duration(milliseconds: 1500);

  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );
  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );

  bool _showSuccess = false;

  /// نبض مرة واحدة لكل فتح للصفحة
  bool _pulsed = false;
  Timer? _successTimer;

  bool get _canAnimate => !MediaQuery.disableAnimationsOf(context);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncPulse();
  }

  @override
  void didUpdateWidget(PunchButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncPulse();
  }

  void _syncPulse() {
    final shouldPulse = widget.today.mobilePunch.allowed && _canAnimate;
    if (shouldPulse && !_pulse.isAnimating && !_pulsed) {
      // ثلاث نبضات تلفت النظر ثم سكون: لا إطارات بلا توقف على صفحة الحضور
      _pulsed = true;
      _pulse.repeat(count: 3);
    } else if (!shouldPulse) {
      _pulse.stop();
    }
  }

  void _onPunchChanged(BuildContext context, PunchState state) {
    switch (state) {
      case PunchSucceeded():
        unawaited(HapticFeedback.mediumImpact());
        _successTimer?.cancel();
        setState(() => _showSuccess = true);
        _successTimer = Timer(_successHold, () {
          if (mounted) setState(() => _showSuccess = false);
        });
      case PunchFailed():
        unawaited(HapticFeedback.heavyImpact());
        if (_canAnimate) _shake.forward(from: 0);
      default:
        break;
    }
  }

  @override
  void dispose() {
    _successTimer?.cancel();
    _pulse.dispose();
    _shake.dispose();
    super.dispose();
  }

  /// الصورة أولاً إن طلبتها الشركة: إلزامية بلا صورة لا تُرسل البصمة.
  Future<void> _punch(BuildContext context) async {
    unawaited(HapticFeedback.selectionClick());
    final bloc = context.read<PunchBloc>();
    final mode = widget.today.mobilePunch.selfie;
    List<int>? selfie;
    if (mode != SelfieMode.off) {
      selfie = await captureSelfie();
      if (selfie == null && mode == SelfieMode.required) {
        if (context.mounted) context.showError('التقط صورتك مع البصمة');
        return;
      }
    }
    bloc.add(PunchRequested(selfie: selfie));
  }

  Widget _icon(PunchState state) {
    if (_showSuccess) {
      return const Icon(
        LucideIcons.check,
        key: ValueKey('success'),
        size: 76,
        color: Colors.white,
      );
    }
    if (state.isBusy) {
      return const SizedBox.square(
        key: ValueKey('busy'),
        dimension: 48,
        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3),
      );
    }
    return const Icon(
      LucideIcons.fingerprint,
      key: ValueKey('ready'),
      size: 72,
      color: Colors.white,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final policy = widget.today.mobilePunch;

    return BlocConsumer<PunchBloc, PunchState>(
      listener: _onPunchChanged,
      builder: (context, state) {
        final enabled = policy.allowed && !state.isBusy;
        return AnimatedBuilder(
          animation: _shake,
          builder: (_, child) => Transform.translate(
            offset: Offset(_shakeOffset(_shake.value), 0),
            child: child,
          ),
          child: SizedBox.square(
            dimension: _ringArea,
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (policy.allowed)
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _PulseRings(
                        animation: _pulse,
                        color: _showSuccess ? colors.success : colors.accent,
                        innerRadius: _size / 2,
                      ),
                    ),
                  ),
                if (policy.allowed)
                  IgnorePointer(
                    child: OrbitRing(
                      size: _size + 36,
                      color: _showSuccess ? colors.success : colors.accentGlow,
                      period: const Duration(seconds: 9),
                      dotSize: 7,
                    ),
                  ),
                Pressable(
                  enabled: enabled,
                  child: GestureDetector(
                    onTap: enabled ? () => unawaited(_punch(context)) : null,
                    child: AnimatedOpacity(
                      duration: StbMotion.base,
                      opacity: policy.allowed ? 1 : 0.4,
                      child: AnimatedContainer(
                        duration: StbMotion.base,
                        width: _size,
                        height: _size,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: _showSuccess
                              ? LinearGradient(
                                  colors: [
                                    colors.success,
                                    colors.success.withValues(alpha: 0.75),
                                  ],
                                )
                              : colors.gradientPrimary,
                          border: Border.all(
                            color:
                                (_showSuccess ? colors.success : colors.accent)
                                    .withValues(alpha: 0.5),
                            width: 3,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color:
                                  (_showSuccess
                                          ? colors.success
                                          : colors.accent)
                                      .withValues(alpha: 0.3),
                              blurRadius: 32,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                        child: Center(
                          child: AnimatedSwitcher(
                            duration: StbMotion.base,
                            switchInCurve: StbMotion.overshoot,
                            transitionBuilder: (child, animation) =>
                                ScaleTransition(
                                  scale: animation,
                                  child: FadeTransition(
                                    opacity: animation,
                                    child: child,
                                  ),
                                ),
                            child: _icon(state),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// اهتزاز يخفت: ثلاث هزات قصيرة.
double _shakeOffset(double progress) {
  const amplitude = 9.0;
  const shakes = 3;
  return math.sin(progress * math.pi * 2 * shakes) * amplitude * (1 - progress);
}

/// حلقتان تتسعان وتتلاشيان حول الزر.
class _PulseRings extends CustomPainter {
  _PulseRings({
    required this.animation,
    required this.color,
    required this.innerRadius,
  }) : super(repaint: animation);

  final Animation<double> animation;
  final Color color;
  final double innerRadius;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final outerRadius = size.width / 2;
    for (final phase in const [0.0, 0.5]) {
      final progress = (animation.value + phase) % 1;
      final radius = innerRadius + (outerRadius - innerRadius) * progress;
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = color.withValues(alpha: 0.4 * (1 - progress)),
      );
    }
  }

  @override
  bool shouldRepaint(_PulseRings oldDelegate) => oldDelegate.color != color;
}
