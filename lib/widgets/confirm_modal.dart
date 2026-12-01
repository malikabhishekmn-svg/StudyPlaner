import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../constants/game_config.dart';
import '../constants/theme.dart';
import '../providers/app_provider.dart';

class ConfirmModalOverlay extends StatelessWidget {
  const ConfirmModalOverlay({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final state = app.confirmState;
    if (state == null) return const SizedBox.shrink();
    final colors = app.colors;

    return Positioned.fill(
      child: Material(
        color: const Color.fromRGBO(15, 23, 42, 0.6),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: colors.bgCard,
                  borderRadius: BorderRadius.circular(AppRadius.xl),
                  border: Border.all(color: colors.border),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 58,
                      height: 58,
                      margin: const EdgeInsets.only(bottom: 14),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: state.danger ? colors.redBg : colors.blueBg,
                        border: Border.all(
                          color: state.danger ? colors.redBorder : colors.blueBorder,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        resolveMdiIcon(state.icon),
                        size: 28,
                        color: state.danger ? colors.red : colors.blue,
                      ),
                    ),
                    Text(
                      state.title,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: colors.textPrimary,
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      state.message,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: colors.textMuted,
                        fontSize: 14,
                        height: 1.43,
                      ),
                    ),
                    const SizedBox(height: 22),
                    Row(
                      children: [
                        if (state.cancelText.isNotEmpty) ...[
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: app.closeConfirm,
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size.fromHeight(46),
                                backgroundColor: colors.bgInput,
                                side: BorderSide(color: colors.border),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(AppRadius.md),
                                ),
                              ),
                              icon: Icon(LucideIcons.x, size: 15, color: colors.textSecondary),
                              label: Text(
                                state.cancelText,
                                style: TextStyle(
                                  color: colors.textSecondary,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                        ],
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () {
                              final cb = state.onConfirm;
                              app.closeConfirm();
                              if (cb != null) cb();
                            },
                            style: ElevatedButton.styleFrom(
                              minimumSize: const Size.fromHeight(46),
                              backgroundColor: state.danger ? colors.red : colors.blue,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(AppRadius.md),
                              ),
                            ),
                            icon: const Icon(LucideIcons.check, size: 15, color: Colors.white),
                            label: Text(
                              state.confirmText,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                              ),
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
      ),
    );
  }
}
