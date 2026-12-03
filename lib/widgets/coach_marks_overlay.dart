import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../constants/theme.dart';

class CoachMarkStep {
  final GlobalKey targetKey;
  final String title;
  final String description;
  final IconData icon;

  const CoachMarkStep({
    required this.targetKey,
    required this.title,
    required this.description,
    required this.icon,
  });
}

class CoachMarksOverlay extends StatefulWidget {
  final List<CoachMarkStep> steps;
  final AppColors colors;
  final VoidCallback onFinish;

  const CoachMarksOverlay({
    super.key,
    required this.steps,
    required this.colors,
    required this.onFinish,
  });

  @override
  State<CoachMarksOverlay> createState() => _CoachMarksOverlayState();
}

class _CoachMarksOverlayState extends State<CoachMarksOverlay> {
  int _stepIndex = 0;

  Rect? _resolveTargetRect(GlobalKey key) {
    final ctx = key.currentContext;
    if (ctx == null) return null;
    final renderObj = ctx.findRenderObject();
    if (renderObj is! RenderBox || !renderObj.hasSize) return null;
    final topLeft = renderObj.localToGlobal(Offset.zero);
    return (topLeft & renderObj.size).inflate(6);
  }

  void _next() {
    if (_stepIndex < widget.steps.length - 1) {
      setState(() => _stepIndex += 1);
    } else {
      widget.onFinish();
    }
  }

  @override
  Widget build(BuildContext context) {
    final step = widget.steps[_stepIndex];
    final colors = widget.colors;
    final size = MediaQuery.of(context).size;
    final targetRect = _resolveTargetRect(step.targetKey);

    final bool placeBelow =
        targetRect == null || targetRect.center.dy < size.height * 0.48;
    const double cardHorizontalMargin = 20;
    final double cardWidth = math.min(380, size.width - cardHorizontalMargin * 2);

    final double? topPos =
        placeBelow && targetRect != null ? targetRect.bottom + 42 : null;
    final double? bottomPos =
        !placeBelow ? (size.height - targetRect.top) + 42 : null;

    double cardLeft = targetRect != null
        ? (targetRect.center.dx - cardWidth / 2)
            .clamp(cardHorizontalMargin, size.width - cardWidth - cardHorizontalMargin)
        : (size.width - cardWidth) / 2;

    // Estimate anchor point on the card edge facing the spotlight for arrow drawing
    final double cardAnchorY = topPos ??
        (bottomPos != null ? size.height - bottomPos : size.height * 0.5);
    final double cardAnchorX = targetRect != null
        ? targetRect.center.dx.clamp(cardLeft + 28, cardLeft + cardWidth - 28)
        : size.width / 2;

    return Material(
      type: MaterialType.transparency,
      child: Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _next,
              child: CustomPaint(
                painter: _CoachMarkPainter(
                  targetRect: targetRect,
                  highlightColor: colors.blue,
                  arrowStart: Offset(cardAnchorX, cardAnchorY),
                ),
              ),
            ),
          ),
          Positioned(
            left: cardLeft,
            top: topPos ?? (bottomPos == null ? size.height * 0.34 : null),
            bottom: bottomPos,
            width: cardWidth,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: colors.bgCard,
                borderRadius: BorderRadius.circular(AppRadius.xl),
                border: Border.all(color: colors.blueBorder, width: 1.5),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.45),
                    blurRadius: 24,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: colors.blueBg,
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                          border: Border.all(color: colors.blueBorder),
                        ),
                        child: Icon(
                          step.icon,
                          size: 17,
                          color: colors.blueSoft,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          step.title,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: colors.textPrimary,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: colors.bgInput,
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                          border: Border.all(color: colors.border),
                        ),
                        child: Text(
                          '${_stepIndex + 1} / ${widget.steps.length}',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: colors.textMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    step.description,
                    style: TextStyle(
                      fontSize: 13.5,
                      height: 1.4,
                      color: colors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      TextButton(
                        onPressed: widget.onFinish,
                        child: Text(
                          'Skip',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: colors.textMuted,
                          ),
                        ),
                      ),
                      const Spacer(),
                      ElevatedButton.icon(
                        onPressed: _next,
                        icon: Icon(
                          _stepIndex == widget.steps.length - 1
                              ? LucideIcons.check
                              : LucideIcons.arrowRight,
                          size: 15,
                        ),
                        label: Text(
                          _stepIndex == widget.steps.length - 1
                              ? 'Finish'
                              : 'Next',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: colors.blue,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadius.md),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CoachMarkPainter extends CustomPainter {
  final Rect? targetRect;
  final Color highlightColor;
  final Offset arrowStart;

  const _CoachMarkPainter({
    required this.targetRect,
    required this.highlightColor,
    required this.arrowStart,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final fullPath = Path()..addRect(Offset.zero & size);
    final overlayPaint = Paint()..color = Colors.black.withOpacity(0.76);

    if (targetRect == null) {
      canvas.drawPath(fullPath, overlayPaint);
      return;
    }

    final cutoutRRect =
        RRect.fromRectAndRadius(targetRect!, const Radius.circular(14));
    final cutoutPath = Path()..addRRect(cutoutRRect);
    final dimmed =
        Path.combine(PathOperation.difference, fullPath, cutoutPath);
    canvas.drawPath(dimmed, overlayPaint);

    // Highlight border ring
    final ringPaint = Paint()
      ..color = highlightColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;
    canvas.drawRRect(cutoutRRect, ringPaint);

    // Draw arrow from callout card towards spotlight target
    final bool targetAbove = targetRect!.center.dy < arrowStart.dy;
    final Offset tip = Offset(
      targetRect!.center.dx,
      targetAbove ? targetRect!.bottom + 8 : targetRect!.top - 8,
    );
    final Offset tail = Offset(
      arrowStart.dx,
      targetAbove ? arrowStart.dy - 6 : arrowStart.dy + 6,
    );

    final controlOffsetX = (tip.dx - tail.dx) * 0.25;
    final Offset ctrl = Offset(
      (tail.dx + tip.dx) / 2 + controlOffsetX,
      (tail.dy + tip.dy) / 2,
    );

    final arrowPaint = Paint()
      ..color = highlightColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;

    final curve = Path()
      ..moveTo(tail.dx, tail.dy)
      ..quadraticBezierTo(ctrl.dx, ctrl.dy, tip.dx, tip.dy);
    canvas.drawPath(curve, arrowPaint);

    // Arrowhead
    final angle = math.atan2(tip.dy - ctrl.dy, tip.dx - ctrl.dx);
    const double headLen = 10;
    const double headAngle = 0.55;
    final headPath = Path()
      ..moveTo(
        tip.dx - headLen * math.cos(angle - headAngle),
        tip.dy - headLen * math.sin(angle - headAngle),
      )
      ..lineTo(tip.dx, tip.dy)
      ..lineTo(
        tip.dx - headLen * math.cos(angle + headAngle),
        tip.dy - headLen * math.sin(angle + headAngle),
      );
    canvas.drawPath(headPath, arrowPaint);
  }

  @override
  bool shouldRepaint(covariant _CoachMarkPainter oldDelegate) {
    return oldDelegate.targetRect != targetRect ||
        oldDelegate.highlightColor != highlightColor ||
        oldDelegate.arrowStart != arrowStart;
  }
}
