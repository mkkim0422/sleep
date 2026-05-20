import 'package:flutter/material.dart';

/// 2026 dark-first 디자인 토큰 — 색·그라디언트·타이포·컴포넌트 테마.
/// 단일 진실원: 화면/위젯은 이 클래스만 참조.
class BlackoutTheme {
  BlackoutTheme._();

  // 핵심 색상
  static const Color bgTop = Color(0xFF06051A);
  static const Color bgMid = Color(0xFF120A2E);
  static const Color bgBottom = Color(0xFF1A1142);

  static const Color primary = Color(0xFF8B5CF6); // 라벤더 바이올렛
  static const Color secondary = Color(0xFF38BDF8); // 스카이 블루
  static const Color accent = Color(0xFFFBBF24); // 골드

  // 글라스 표면
  static const Color surfaceGlass = Color(0x14FFFFFF); // 8% 화이트
  static const Color borderGlass = Color(0x33FFFFFF); // 20% 화이트

  // 텍스트 위계
  static const Color textPrimary = Color(0xFFE9E5FF);
  static const Color textSecondary = Color(0x99E9E5FF);
  static const Color textTertiary = Color(0x55E9E5FF);

  static const LinearGradient backgroundGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [bgTop, bgMid, bgBottom],
    stops: [0.0, 0.55, 1.0],
  );

  static const LinearGradient primaryGradient = LinearGradient(
    colors: [primary, secondary],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  static const LinearGradient blackoutButtonGradient = LinearGradient(
    colors: [Color(0xFFA78BFA), Color(0xFF38BDF8)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static ThemeData dark() {
    final base = ThemeData.dark(useMaterial3: true);
    return base.copyWith(
      scaffoldBackgroundColor: Colors.transparent,
      colorScheme: const ColorScheme.dark(
        primary: primary,
        secondary: secondary,
        tertiary: accent,
        surface: Color(0xFF0F0823),
        surfaceContainerHighest: surfaceGlass,
        onSurface: textPrimary,
        onPrimary: Colors.white,
        onSecondary: Colors.black,
      ),
      textTheme: base.textTheme
          .apply(bodyColor: textPrimary, displayColor: textPrimary)
          .copyWith(
            displayLarge: const TextStyle(
              fontSize: 40,
              fontWeight: FontWeight.w800,
              letterSpacing: -1.0,
              color: textPrimary,
            ),
            headlineMedium: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.5,
              color: textPrimary,
            ),
            titleLarge: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: textPrimary,
            ),
            bodyMedium: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: textSecondary,
            ),
            labelLarge: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.5,
            ),
          ),
      iconTheme: const IconThemeData(color: textPrimary, size: 22),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: textPrimary,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
        ),
      ),
      sliderTheme: const SliderThemeData(
        trackHeight: 4,
        activeTrackColor: primary,
        inactiveTrackColor: Color(0x22FFFFFF),
        thumbColor: primary,
        overlayColor: Color(0x338B5CF6),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? primary
              : Colors.white.withValues(alpha: 0.5),
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? primary.withValues(alpha: 0.4)
              : Colors.white.withValues(alpha: 0.12),
        ),
        trackOutlineColor:
            WidgetStateProperty.all(Colors.white.withValues(alpha: 0.18)),
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: primary,
        contentTextStyle: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
      ),
    );
  }
}
