import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../providers/app_provider.dart';

/// Dark-glass tactile Focus Completion Alarm card with glowing pulsing badge,
/// session summary, interactive Slide-to-Stop Alarm track, and one-tap
/// secondary action to start a break or next sprint.
class FocusAlarmOverlay extends StatefulWidget {
  final FocusCompletionAlert alert;
  final int shortBreakMinutes;
  final VoidCallback onStopAlarm;
  final VoidCallback onStartBreak;

  const FocusAlarmOverlay({
    super.key,
    required this.alert,
    required this.shortBreakMinutes,
    required this.onStopAlarm,
    required this.onStartBreak,
  });

  @override
  State<FocusAlarmOverlay> createState() => _FocusAlarmOverlayState();
}

class _FocusAlarmOverlayState extends State<FocusAlarmOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseCtrl;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final alert = widget.alert;
    final isFocusDone = alert.completedMode == 'focus';
    final accent = isFocusDone ? const Color(0xFF10B981) : const Color(0xFF3B82F6);
    final accentSoft =
        isFocusDone ? const Color(0xFF6EE7B7) : const Color(0xFF93C5FD);

    return Material(
      color: const Color.fromRGBO(2, 6, 23, 0.84),
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Container(
                padding: const EdgeInsets.fromLTRB(22, 26, 22, 22),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFF0F172A),
                      Color(0xFF1E293B),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                    color: accent.withOpacity(0.35),
                    width: 1.2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: accent.withOpacity(0.18),
                      blurRadius: 34,
                      spreadRadius: 2,
                    ),
                    const BoxShadow(
                      color: Color.fromRGBO(0, 0, 0, 0.55),
                      blurRadius: 28,
                      offset: Offset(0, 14),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Glowing pulsing timer / bell badge
                    AnimatedBuilder(
                      animation: _pulseCtrl,
                      builder: (context, child) {
                        final t = _pulseCtrl.value;
                        return Container(
                          width: 82,
                          height: 82,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: accent.withOpacity(0.10 + t * 0.10),
                            border: Border.all(
                              color: accent.withOpacity(0.28 + t * 0.30),
                              width: 1.5,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: accent.withOpacity(0.25 + t * 0.20),
                                blurRadius: 22 + t * 10,
                                spreadRadius: 1 + t * 3,
                              ),
                            ],
                          ),
                          child: Center(
                            child: Transform.scale(
                              scale: 0.96 + t * 0.08,
                              child: Container(
                                width: 58,
                                height: 58,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      accent.withOpacity(0.30),
                                      const Color(0xFF0F172A),
                                    ],
                                  ),
                                  border: Border.all(
                                    color: accent.withOpacity(0.65),
                                    width: 1.3,
                                  ),
                                ),
                                child: Icon(
                                  isFocusDone
                                      ? LucideIcons.bellRing
                                      : LucideIcons.alarmClock,
                                  color: accentSoft,
                                  size: 27,
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 16),

                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: accent.withOpacity(0.14),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: accent.withOpacity(0.45)),
                      ),
                      child: Text(
                        isFocusDone ? 'FOCUS COMPLETE' : 'BREAK FINISHED',
                        style: TextStyle(
                          color: accentSoft,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.1,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    Text(
                      alert.title,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Color(0xFFF8FAFC),
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 6),

                    Text(
                      alert.message,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Color(0xFF94A3B8),
                        fontSize: 13,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Session summary chips
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _SummaryChip(
                          icon: LucideIcons.clock,
                          label: '${alert.completedMinutes} min completed',
                          accent: accentSoft,
                        ),
                        if (isFocusDone)
                          _SummaryChip(
                            icon: LucideIcons.flame,
                            label: 'Session #${alert.todaySessions} today',
                            accent: accentSoft,
                          ),
                        if (alert.taskTitle != null &&
                            alert.taskTitle!.trim().isNotEmpty)
                          _SummaryChip(
                            icon: LucideIcons.bookOpen,
                            label: alert.taskTitle!.trim(),
                            accent: const Color(0xFF93C5FD),
                          ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // Slide to Stop Alarm track
                    _SlideToStopAlarmBar(
                      accent: accent,
                      accentSoft: accentSoft,
                      onConfirmed: widget.onStopAlarm,
                    ),
                    const SizedBox(height: 12),

                    // Secondary pill button
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: OutlinedButton.icon(
                        onPressed: widget.onStartBreak,
                        icon: Icon(
                          LucideIcons.coffee,
                          size: 16,
                          color: accentSoft,
                        ),
                        label: Text(
                          isFocusDone
                              ? 'Start Short Break (${widget.shortBreakMinutes}m)'
                              : 'Start Focus Session',
                          style: TextStyle(
                            color: accentSoft,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          backgroundColor: const Color.fromRGBO(15, 23, 42, 0.72),
                          side: BorderSide(
                            color: accent.withOpacity(0.45),
                            width: 1.1,
                          ),
                          shape: const StadiumBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SummaryChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color accent;

  const _SummaryChip({
    required this.icon,
    required this.label,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: const Color.fromRGBO(15, 23, 42, 0.78),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: const Color(0xFF334155)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: accent),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xFFE2E8F0),
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SlideToStopAlarmBar extends StatefulWidget {
  final Color accent;
  final Color accentSoft;
  final VoidCallback onConfirmed;

  const _SlideToStopAlarmBar({
    required this.accent,
    required this.accentSoft,
    required this.onConfirmed,
  });

  @override
  State<_SlideToStopAlarmBar> createState() => _SlideToStopAlarmBarState();
}

class _SlideToStopAlarmBarState extends State<_SlideToStopAlarmBar>
    with TickerProviderStateMixin {
  static const double _trackHeight = 58;
  static const double _thumbSize = 50;
  static const double _pad = 4;
  static const double _confirmThreshold = 0.85;

  late final AnimationController _snapCtrl;
  late final AnimationController _chevronCtrl;
  Animation<double>? _snapAnim;

  double _progress = 0.0;
  bool _crossedThreshold = false;
  bool _confirmed = false;

  @override
  void initState() {
    super.initState();
    _snapCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 240),
    )..addListener(() {
        if (!mounted || _snapAnim == null) return;
        setState(() {
          _progress = _snapAnim!.value;
        });
      });

    _chevronCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
  }

  @override
  void dispose() {
    _snapCtrl.dispose();
    _chevronCtrl.dispose();
    super.dispose();
  }

  void _animateBack() {
    _snapAnim = Tween<double>(begin: _progress, end: 0.0).animate(
      CurvedAnimation(parent: _snapCtrl, curve: Curves.easeOutCubic),
    );
    _snapCtrl.forward(from: 0.0);
  }

  void _completeSlide() {
    if (_confirmed) return;
    _confirmed = true;
    setState(() => _progress = 1.0);
    unawaited(HapticFeedback.mediumImpact());
    widget.onConfirmed();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxTravel =
            (constraints.maxWidth - _thumbSize - _pad * 2).clamp(1.0, 999.0);
        final thumbLeft = _pad + (_progress * maxTravel);
        final labelOpacity = (1.0 - (_progress * 1.45)).clamp(0.0, 1.0);

        return Container(
          height: _trackHeight,
          decoration: BoxDecoration(
            color: const Color(0xFF090F1E),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: _crossedThreshold
                  ? widget.accent
                  : const Color(0xFF334155),
              width: 1.2,
            ),
          ),
          child: Stack(
            alignment: Alignment.centerLeft,
            children: [
              // Dynamic gradient fill behind thumb
              Positioned.fill(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor:
                          ((thumbLeft + _thumbSize * 0.55) / constraints.maxWidth)
                              .clamp(0.0, 1.0),
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              widget.accent.withOpacity(0.16),
                              widget.accent.withOpacity(0.36),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              // Centered label + animated chevrons
              Positioned.fill(
                child: IgnorePointer(
                  child: Opacity(
                    opacity: labelOpacity,
                    child: Padding(
                      padding: const EdgeInsets.only(left: 52, right: 16),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text(
                            'Slide to Stop Alarm',
                            style: TextStyle(
                              color: Color(0xFFE2E8F0),
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.2,
                            ),
                          ),
                          const SizedBox(width: 8),
                          AnimatedBuilder(
                            animation: _chevronCtrl,
                            builder: (context, _) {
                              final phase = _chevronCtrl.value;
                              return Row(
                                mainAxisSize: MainAxisSize.min,
                                children: List.generate(3, (i) {
                                  final v = ((phase * 3 - i) % 3 + 3) % 3;
                                  final op = v < 1 ? (0.35 + 0.65 * v) : 0.35;
                                  return Icon(
                                    LucideIcons.chevronRight,
                                    size: 14,
                                    color: widget.accentSoft.withOpacity(op),
                                  );
                                }),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              // Draggable glowing thumb
              Positioned(
                left: thumbLeft,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onHorizontalDragStart: (_) {
                    _snapCtrl.stop();
                    unawaited(HapticFeedback.selectionClick());
                  },
                  onHorizontalDragUpdate: (details) {
                    if (_confirmed) return;
                    final next =
                        (_progress + (details.delta.dx / maxTravel)).clamp(0.0, 1.0);
                    final nowCrossed = next >= _confirmThreshold;
                    if (nowCrossed && !_crossedThreshold) {
                      unawaited(HapticFeedback.heavyImpact());
                    }
                    setState(() {
                      _progress = next;
                      _crossedThreshold = nowCrossed;
                    });
                  },
                  onHorizontalDragEnd: (_) {
                    if (_confirmed) return;
                    if (_progress >= _confirmThreshold) {
                      _completeSlide();
                    } else {
                      _crossedThreshold = false;
                      _animateBack();
                    }
                  },
                  onHorizontalDragCancel: () {
                    if (_confirmed) return;
                    _crossedThreshold = false;
                    _animateBack();
                  },
                  child: Container(
                    width: _thumbSize,
                    height: _thumbSize,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          widget.accent,
                          widget.accent.withOpacity(0.82),
                        ],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: widget.accent.withOpacity(0.50),
                          blurRadius: 16,
                          spreadRadius: 1,
                        ),
                      ],
                    ),
                    child: Icon(
                      _crossedThreshold
                          ? LucideIcons.check
                          : LucideIcons.bellOff,
                      color: Colors.white,
                      size: 21,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
