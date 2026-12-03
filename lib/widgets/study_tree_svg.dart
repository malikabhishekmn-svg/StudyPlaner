import 'package:flutter/material.dart';

class StudyTreeSvg extends StatefulWidget {
  final int stage;
  final bool isWilted;
  final double size;
  final int pulseKey;

  const StudyTreeSvg({
    super.key,
    this.stage = 3,
    this.isWilted = false,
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
    final safeStage = widget.stage.clamp(1, 5);
    final assetPath = (safeStage == 4 && widget.isWilted)
        ? 'assets/widget_trees/tree_stage_4_wilted.png'
        : 'assets/widget_trees/tree_stage_$safeStage.png';
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final scale = _controller.isAnimating ? _scaleAnim.value : 1.0;
        return Transform.scale(scale: scale, child: child);
      },
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: Image.asset(
          assetPath,
          fit: BoxFit.contain,
          filterQuality: FilterQuality.high,
        ),
      ),
    );
  }
}
