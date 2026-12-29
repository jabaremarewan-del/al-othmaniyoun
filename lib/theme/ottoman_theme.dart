import 'package:flutter/material.dart';

class OttomanColors {
  static const Color emerald = Color(0xFF0B4635);
  static const Color emeraldMid = Color(0xFF0F5C46);
  static const Color emeraldLight = Color(0xFF177A5D);
  static const Color emeraldDark = Color(0xFF072E23);
  static const Color gold = Color(0xFFD4AF37);
  static const Color goldSoft = Color(0xFFF3E5B5);
  static const Color cream = Color(0xFFF4EFE6);
  static const Color outgoingBubble = Color(0xFFDCF3E8);
  static const Color incomingBubble = Color(0xFFFFFFFF);
  static const Color darkSurface = Color(0xFF0D1B17);
  static const Color darkCard = Color(0xFF142822);
  static const Color darkOutgoing = Color(0xFF154E3B);
  static const Color danger = Color(0xFFC0392B);
  static const Color warning = Color(0xFFD68910);
  static const Color mutedText = Color(0xFF5D6D67);
}

class OttomanTheme {
  static ThemeData light() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: OttomanColors.emerald,
      primary: OttomanColors.emerald,
      secondary: OttomanColors.gold,
      surface: Colors.white,
      brightness: Brightness.light,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: const Color(0xFFF7F5F0),
      appBarTheme: const AppBarTheme(
        backgroundColor: OttomanColors.emerald,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: Colors.white,
          fontSize: 20,
          fontWeight: FontWeight.w700,
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: OttomanColors.emeraldMid,
        foregroundColor: Colors.white,
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: Colors.black.withValues(alpha: 0.06)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.black.withValues(alpha: 0.12)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.black.withValues(alpha: 0.10)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: OttomanColors.emerald, width: 1.6),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: OttomanColors.emerald,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: OttomanColors.emeraldDark,
        contentTextStyle: const TextStyle(color: Colors.white),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  static ThemeData dark() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: OttomanColors.emerald,
      primary: const Color(0xFF28A47B),
      secondary: OttomanColors.gold,
      surface: OttomanColors.darkCard,
      brightness: Brightness.dark,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: OttomanColors.darkSurface,
      appBarTheme: const AppBarTheme(
        backgroundColor: OttomanColors.emeraldDark,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: Colors.white,
          fontSize: 20,
          fontWeight: FontWeight.w700,
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: OttomanColors.gold,
        foregroundColor: OttomanColors.emeraldDark,
      ),
      cardTheme: CardThemeData(
        color: OttomanColors.darkCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: Colors.white.withValues(alpha: 0.08)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: OttomanColors.darkCard,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.14)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.12)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: OttomanColors.gold, width: 1.6),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: OttomanColors.emeraldLight,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: OttomanColors.emeraldLight,
        contentTextStyle: const TextStyle(color: Colors.white),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}

/// خلفية زخرفية خفيفة مستوحاة من النقوش العثمانية للدردشات
class OttomanPatternPainter extends CustomPainter {
  final bool isDark;

  const OttomanPatternPainter({required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = isDark
          ? Colors.white.withValues(alpha: 0.025)
          : OttomanColors.emerald.withValues(alpha: 0.038)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    const step = 44.0;
    for (double y = -step; y < size.height + step; y += step) {
      for (double x = -step; x < size.width + step; x += step) {
        final cx = x + (((y ~/ step).isOdd) ? step / 2 : 0);
        final path = Path()
          ..moveTo(cx, y - 12)
          ..lineTo(cx + 12, y)
          ..lineTo(cx, y + 12)
          ..lineTo(cx - 12, y)
          ..close();
        canvas.drawPath(path, paint);
        canvas.drawCircle(Offset(cx, y), 2.2, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant OttomanPatternPainter oldDelegate) =>
      oldDelegate.isDark != isDark;
}
