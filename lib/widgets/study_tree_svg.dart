import 'dart:math' as math;
import 'package:flutter/material.dart';

class StudyTreeSvg extends StatefulWidget {
  final int stage;
  final double size;
  final int pulseKey;

  const StudyTreeSvg({
    super.key,
    this.stage = 3,
    this.size = 86,
    this.pulseKey = 0,
  });

  @override
  State<StudyTreeSvg> createState() => _StudyTreeSvgState();
}

class _StudyTreeSvgState extends State<StudyTreeSvg>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scaleAnim;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );
    _scaleAnim = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(begin: 0.86, end: 1.09)
            .chain(CurveTween(curve: Curves.easeOutBack)),
        weight: 50,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.09, end: 1.0)
            .chain(CurveTween(curve: Curves.easeInOut)),
        weight: 50,
      ),
    ]).animate(_controller);
  }

  @override
  void didUpdateWidget(covariant StudyTreeSvg oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.pulseKey != oldWidget.pulseKey && widget.pulseKey > 0) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final scale = _controller.isAnimating ? _scaleAnim.value : 1.0;
        return Transform.scale(scale: scale, child: child);
      },
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: CustomPaint(
          painter: _StudyTreePainter(stage: widget.stage),
        ),
      ),
    );
  }
}

class _StudyTreePainter extends CustomPainter {
  final int stage;

  _StudyTreePainter({required this.stage});

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 100.0;
    final sy = size.height / 100.0;
    canvas.save();
    canvas.scale(sx, sy);

    // Ground Mound
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(50, 88), width: 68, height: 12),
      Paint()..color = const Color(0xFF1E293B),
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(50, 86), width: 56, height: 9),
      Paint()..color = const Color(0xFF334155),
    );

    if (stage == 5) {
      // Stage 5: Thriving Blooming Tree
      final trunk = Path()
        ..moveTo(45, 86)
        ..lineTo(46, 56)
        ..lineTo(36, 44)
        ..lineTo(40, 41)
        ..lineTo(47, 50)
        ..lineTo(47, 40)
        ..lineTo(53, 40)
        ..lineTo(53, 50)
        ..lineTo(60, 41)
        ..lineTo(64, 44)
        ..lineTo(54, 56)
        ..lineTo(55, 86)
        ..close();
      canvas.drawPath(trunk, Paint()..color = const Color(0xFF78350F));

      canvas.drawCircle(const Offset(50, 36), 24, Paint()..color = const Color(0xFF059669));
      canvas.drawCircle(const Offset(33, 44), 15, Paint()..color = const Color(0xFF10B981));
      canvas.drawCircle(const Offset(67, 44), 15, Paint()..color = const Color(0xFF10B981));
      canvas.drawCircle(const Offset(50, 26), 17, Paint()..color = const Color(0xFF34D399));
      canvas.drawCircle(const Offset(39, 34), 11, Paint()..color = const Color(0xFF34D399));
      canvas.drawCircle(const Offset(61, 34), 11, Paint()..color = const Color(0xFF34D399));

      canvas.drawCircle(const Offset(38, 29), 3.2, Paint()..color = const Color(0xFFF472B6));
      canvas.drawCircle(const Offset(60, 26), 3.0, Paint()..color = const Color(0xFFFBBF24));
      canvas.drawCircle(const Offset(50, 18), 3.2, Paint()..color = const Color(0xFFF472B6));
      canvas.drawCircle(const Offset(69, 42), 2.8, Paint()..color = const Color(0xFFF472B6));
      canvas.drawCircle(const Offset(30, 43), 2.8, Paint()..color = const Color(0xFFFBBF24));
      canvas.drawCircle(const Offset(50, 38), 2.6, Paint()..color = const Color(0xFFFDE68A));
    } else if (stage == 4) {
      // Stage 4: Healthy Growing Tree
      final trunk = Path()
        ..moveTo(46, 86)
        ..lineTo(47, 54)
        ..lineTo(38, 44)
        ..lineTo(41, 42)
        ..lineTo(48, 49)
        ..lineTo(48, 40)
        ..lineTo(52, 40)
        ..lineTo(52, 49)
        ..lineTo(59, 42)
        ..lineTo(62, 44)
        ..lineTo(53, 54)
        ..lineTo(54, 86)
        ..close();
      canvas.drawPath(trunk, Paint()..color = const Color(0xFF78350F));

      canvas.drawCircle(const Offset(50, 40), 21, Paint()..color = const Color(0xFF16A34A));
      canvas.drawCircle(const Offset(35, 46), 13, Paint()..color = const Color(0xFF22C55E));
      canvas.drawCircle(const Offset(65, 46), 13, Paint()..color = const Color(0xFF22C55E));
      canvas.drawCircle(const Offset(50, 28), 15, Paint()..color = const Color(0xFF4ADE80));
      canvas.drawCircle(const Offset(43, 35), 9, Paint()..color = const Color(0xFF4ADE80));
    } else if (stage == 2) {
      // Stage 2: Wilting Tree
      final p1 = Path()
        ..moveTo(47, 86)
        ..quadraticBezierTo(48, 64, 51, 50)
        ..quadraticBezierTo(44, 46, 35, 50);
      canvas.drawPath(
        p1,
        Paint()
          ..color = const Color(0xFF78350F)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5
          ..strokeCap = StrokeCap.round,
      );
      final p2 = Path()
        ..moveTo(51, 54)
        ..quadraticBezierTo(60, 50, 67, 56);
      canvas.drawPath(
        p2,
        Paint()
          ..color = const Color(0xFF78350F)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.5
          ..strokeCap = StrokeCap.round,
      );

      _drawRotatedOval(canvas, const Offset(34, 54), 20, 14, -24, const Color(0xFFD97706));
      _drawRotatedOval(canvas, const Offset(50, 44), 24, 16, 14, const Color(0xFFF59E0B));
      _drawRotatedOval(canvas, const Offset(66, 59), 18, 13, 28, const Color(0xFFFB923C));

      canvas.drawOval(
        Rect.fromCenter(center: const Offset(38, 84), width: 8, height: 4),
        Paint()..color = const Color(0xFFD97706),
      );
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(62, 85), width: 7, height: 3.6),
        Paint()..color = const Color(0xFFB45309),
      );
    } else if (stage == 1) {
      // Stage 1: Withered Tree
      final b1 = Path()
        ..moveTo(48, 86)
        ..lineTo(49, 52)
        ..lineTo(37, 38)
        ..moveTo(49, 56)
        ..lineTo(62, 41)
        ..moveTo(49, 46)
        ..lineTo(44, 31)
        ..moveTo(56, 48)
        ..lineTo(67, 45);
      canvas.drawPath(
        b1,
        Paint()
          ..color = const Color(0xFF573B26)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..strokeCap = StrokeCap.round,
      );

      final b2 = Path()
        ..moveTo(37, 38)
        ..lineTo(31, 35)
        ..moveTo(62, 41)
        ..lineTo(68, 36);
      canvas.drawPath(
        b2,
        Paint()
          ..color = const Color(0xFF573B26)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..strokeCap = StrokeCap.round,
      );

      _drawRotatedOval(canvas, const Offset(34, 84), 9, 4, -10, const Color(0xFF92400E));
      _drawRotatedOval(canvas, const Offset(63, 84), 8, 4, 15, const Color(0xFF78350F));
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(55, 86), width: 7, height: 3.2),
        Paint()..color = const Color(0xFFB45309),
      );
    } else {
      // Stage 3: Growing Sapling (default)
      canvas.drawLine(
        const Offset(50, 86),
        const Offset(50, 50),
        Paint()
          ..color = const Color(0xFF78350F)
          ..strokeWidth = 4.5
          ..strokeCap = StrokeCap.round,
      );
      final leftLeaf = Path()
        ..moveTo(50, 64)
        ..quadraticBezierTo(36, 58, 34, 47)
        ..quadraticBezierTo(46, 47, 50, 60)
        ..close();
      canvas.drawPath(leftLeaf, Paint()..color = const Color(0xFF22C55E));

      final rightLeaf = Path()
        ..moveTo(50, 56)
        ..quadraticBezierTo(64, 50, 66, 39)
        ..quadraticBezierTo(54, 39, 50, 52)
        ..close();
      canvas.drawPath(rightLeaf, Paint()..color = const Color(0xFF4ADE80));

      final topLeaf = Path()
        ..moveTo(50, 50)
        ..quadraticBezierTo(42, 36, 50, 26)
        ..quadraticBezierTo(58, 36, 50, 50)
        ..close();
      canvas.drawPath(topLeaf, Paint()..color = const Color(0xFF10B981));

      canvas.drawCircle(const Offset(50, 36), 2.2, Paint()..color = const Color(0xFF60A5FA));
    }

    canvas.restore();
  }

  void _drawRotatedOval(
    Canvas canvas,
    Offset center,
    double width,
    double height,
    double degrees,
    Color color,
  ) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(degrees * math.pi / 180.0);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: width, height: height),
      Paint()..color = color,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _StudyTreePainter oldDelegate) => oldDelegate.stage != stage;
}
