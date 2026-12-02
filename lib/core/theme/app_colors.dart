import 'package:flutter/material.dart';

/// Uygulamanın renk paleti. Ağır gri/koyu bir arayüz yerine
/// açık yüzeyler, yumuşak indigo ve dengeleyici turkuaz tonları kullanılır.
abstract final class AppColors {
  static const Color background = Color(0xFFF6F7FB);
  static const Color backgroundAccent = Color(0xFFF0F2FA);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceMuted = Color(0xFFF9FAFD);

  static const Color border = Color(0xFFE6E8F0);
  static const Color borderStrong = Color(0xFFD6DAE6);

  static const Color primary = Color(0xFF4F46E5);
  static const Color primaryDark = Color(0xFF3730A3);
  static const Color primarySoft = Color(0xFFEEF2FF);

  static const Color accent = Color(0xFF0E9384);
  static const Color accentSoft = Color(0xFFE6F7F4);

  static const Color info = Color(0xFF175CD3);
  static const Color infoSoft = Color(0xFFEFF8FF);

  static const Color success = Color(0xFF079455);
  static const Color successSoft = Color(0xFFECFDF3);

  static const Color warning = Color(0xFFDC6803);
  static const Color warningSoft = Color(0xFFFFFAEB);

  static const Color danger = Color(0xFFD92D20);
  static const Color dangerSoft = Color(0xFFFEF3F2);

  static const Color textPrimary = Color(0xFF1B1F2A);
  static const Color textSecondary = Color(0xFF667085);
  static const Color textMuted = Color(0xFF98A2B3);

  static const Color sidebar = Color(0xFFFFFFFF);
  static const Color sidebarHover = Color(0xFFF7F8FC);

  static const LinearGradient brandGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: <Color>[Color(0xFF6366F1), Color(0xFF4338CA)],
  );

  static const LinearGradient welcomeGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: <Color>[Color(0xFF312E81), Color(0xFF4F46E5)],
  );
}
