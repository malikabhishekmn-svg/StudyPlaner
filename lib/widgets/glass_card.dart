import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../constants/theme.dart';
import '../providers/app_provider.dart';

class GlassCard extends StatelessWidget {
  final Widget child;
  final String variant;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;

  const GlassCard({
    super.key,
    required this.child,
    this.variant = 'default',
    this.padding,
    this.margin,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.watch<AppProvider>().colors;

    Color bg;
    Color border;
    switch (variant) {
      case 'gold':
        bg = colors.isDark ? const Color(0xFF1F2433) : const Color(0xFFFFFBEB);
        border = colors.goldBorder;
        break;
      case 'danger':
        bg = colors.isDark ? const Color(0xFF271A21) : const Color(0xFFFFF5F5);
        border = colors.redBorder;
        break;
      case 'streak':
        bg = colors.isDark ? const Color(0xFF261E1D) : const Color(0xFFFFF7ED);
        border = colors.orangeBorder;
        break;
      default:
        bg = colors.bgCard;
        border = colors.border;
    }

    return Container(
      margin: margin,
      padding: padding ?? const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: border, width: 1),
        boxShadow: !colors.isDark
            ? const [
                BoxShadow(
                  color: Color.fromRGBO(15, 23, 42, 0.06),
                  offset: Offset(0, 2),
                  blurRadius: 8,
                ),
              ]
            : null,
      ),
      child: child,
    );
  }
}
