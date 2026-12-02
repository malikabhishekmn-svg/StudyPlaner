import 'package:flutter/material.dart';

class AppRadius {
  static const double sm = 10;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double pill = 999;
}

class AppColors {
  final bool isDark;
  final Color bg;
  final Color bgCard;
  final Color bgCardAlt;
  final Color bgInput;
  final Color bgGlass;
  final Color bgGlassStrong;

  final Color border;
  final Color borderSubtle;
  final Color borderActive;

  final Color blue;
  final Color indigo;
  final Color blueLight;
  final Color blueSoft;
  final Color blueBg;
  final Color blueBorder;

  final Color gold;
  final Color goldLight;
  final Color goldDark;
  final Color goldBg;
  final Color goldBorder;

  final Color green;
  final Color greenSoft;
  final Color greenBg;
  final Color greenBorder;

  final Color red;
  final Color redSoft;
  final Color redBg;
  final Color redBorder;

  final Color orange;
  final Color orangeBg;
  final Color orangeBorder;

  final Color purple;
  final Color purpleSoft;
  final Color purpleBg;
  final Color purpleBorder;

  final Color pink;
  final Color pinkBg;
  final Color pinkBorder;

  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color textDim;

  const AppColors({
    required this.isDark,
    required this.bg,
    required this.bgCard,
    required this.bgCardAlt,
    required this.bgInput,
    required this.bgGlass,
    required this.bgGlassStrong,
    required this.border,
    required this.borderSubtle,
    required this.borderActive,
    required this.blue,
    required this.indigo,
    required this.blueLight,
    required this.blueSoft,
    required this.blueBg,
    required this.blueBorder,
    required this.gold,
    required this.goldLight,
    required this.goldDark,
    required this.goldBg,
    required this.goldBorder,
    required this.green,
    required this.greenSoft,
    required this.greenBg,
    required this.greenBorder,
    required this.red,
    required this.redSoft,
    required this.redBg,
    required this.redBorder,
    required this.orange,
    required this.orangeBg,
    required this.orangeBorder,
    required this.purple,
    required this.purpleSoft,
    required this.purpleBg,
    required this.purpleBorder,
    required this.pink,
    required this.pinkBg,
    required this.pinkBorder,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.textDim,
  });

  static const AppColors light = AppColors(
    isDark: false,
    bg: Color(0xFFF1F5F9),
    bgCard: Color(0xFFFFFFFF),
    bgCardAlt: Color(0xFFF8FAFC),
    bgInput: Color(0xFFF8FAFC),
    bgGlass: Color(0xFFF1F5F9),
    bgGlassStrong: Color(0xFFE2E8F0),
    border: Color(0xFFE2E8F0),
    borderSubtle: Color(0xFFE8EEF5),
    borderActive: Color(0xFF2563EB),
    blue: Color(0xFF2563EB),
    indigo: Color(0xFF4F46E5),
    blueLight: Color(0xFF3B82F6),
    blueSoft: Color(0xFF1D4ED8),
    blueBg: Color(0xFFEFF6FF),
    blueBorder: Color(0xFFBFDBFE),
    gold: Color(0xFFD97706),
    goldLight: Color(0xFFB45309),
    goldDark: Color(0xFFF59E0B),
    goldBg: Color(0xFFFEF3C7),
    goldBorder: Color(0xFFFCD34D),
    green: Color(0xFF059669),
    greenSoft: Color(0xFF047857),
    greenBg: Color(0xFFECFDF5),
    greenBorder: Color(0xFFA7F3D0),
    red: Color(0xFFDC2626),
    redSoft: Color(0xFFB91C1C),
    redBg: Color(0xFFFEF2F2),
    redBorder: Color(0xFFFECACA),
    orange: Color(0xFFEA580C),
    orangeBg: Color(0xFFFFF7ED),
    orangeBorder: Color(0xFFFED7AA),
    purple: Color(0xFF4F46E5),
    purpleSoft: Color(0xFF4338CA),
    purpleBg: Color(0xFFEEF2FF),
    purpleBorder: Color(0xFFC7D2FE),
    pink: Color(0xFFDB2777),
    pinkBg: Color(0xFFFDF2F8),
    pinkBorder: Color(0xFFFBCFE8),
    textPrimary: Color(0xFF0F172A),
    textSecondary: Color(0xFF334155),
    textMuted: Color(0xFF64748B),
    textDim: Color(0xFF94A3B8),
  );

  static const AppColors dark = AppColors(
    isDark: true,
    bg: Color(0xFF000000),
    bgCard: Color(0xFF111114),
    bgCardAlt: Color(0xFF18181B),
    bgInput: Color(0xFF0A0A0D),
    bgGlass: Color(0xFF111114),
    bgGlassStrong: Color(0xFF18181B),
    border: Color(0xFF26262A),
    borderSubtle: Color(0xFF1C1C20),
    borderActive: Color(0xFF3B82F6),
    blue: Color(0xFF3B82F6),
    indigo: Color(0xFF6366F1),
    blueLight: Color(0xFF60A5FA),
    blueSoft: Color(0xFF93C5FD),
    blueBg: Color.fromRGBO(59, 130, 246, 0.16),
    blueBorder: Color.fromRGBO(59, 130, 246, 0.38),
    gold: Color(0xFFFBBF24),
    goldLight: Color(0xFFFDE68A),
    goldDark: Color(0xFFF59E0B),
    goldBg: Color.fromRGBO(251, 191, 36, 0.14),
    goldBorder: Color.fromRGBO(251, 191, 36, 0.36),
    green: Color(0xFF34D399),
    greenSoft: Color(0xFF6EE7B7),
    greenBg: Color.fromRGBO(16, 185, 129, 0.14),
    greenBorder: Color.fromRGBO(52, 211, 153, 0.36),
    red: Color(0xFFF87171),
    redSoft: Color(0xFFFCA5A5),
    redBg: Color.fromRGBO(239, 68, 68, 0.14),
    redBorder: Color.fromRGBO(248, 113, 113, 0.36),
    orange: Color(0xFFFB923C),
    orangeBg: Color.fromRGBO(249, 115, 22, 0.14),
    orangeBorder: Color.fromRGBO(251, 146, 60, 0.36),
    purple: Color(0xFF818CF8),
    purpleSoft: Color(0xFFC7D2FE),
    purpleBg: Color.fromRGBO(99, 102, 241, 0.16),
    purpleBorder: Color.fromRGBO(129, 140, 248, 0.38),
    pink: Color(0xFFF472B6),
    pinkBg: Color.fromRGBO(236, 72, 153, 0.14),
    pinkBorder: Color.fromRGBO(244, 114, 182, 0.36),
    textPrimary: Color(0xFFFAFAFA),
    textSecondary: Color(0xFFD4D4D8),
    textMuted: Color(0xFF9CA3AF),
    textDim: Color(0xFF6B7280),
  );

  static AppColors fromMode(String mode) => mode == 'dark' ? dark : light;
}
