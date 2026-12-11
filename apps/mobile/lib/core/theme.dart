import 'package:flutter/material.dart';

/// DonburiX look: soy-ink text on rice-paper background, chili for the one
/// primary action per screen, nori green for success, yolk for waiting.
abstract final class Palette {
  static const ink = Color(0xFF1F1A17);
  static const inkSoft = Color(0xFF5C534C);
  static const paper = Color(0xFFFAF6EE);
  static const paperDeep = Color(0xFFF0E7D8);
  static const line = Color(0xFFE2D6C3);
  static const chili = Color(0xFFB8361E);
  static const nori = Color(0xFF2F5D3A);
  static const noriWash = Color(0xFFE3EDDF);
  static const yolk = Color(0xFFE0A526);
  static const yolkWash = Color(0xFFFBF0D3);
  static const chiliWash = Color(0xFFF8E1DA);
}

abstract final class Space {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 16.0;
  static const lg = 24.0;
  static const xl = 32.0;
  static const radius = 14.0;
}

/// Order number as a stamped ticket: monospace, tracked, boxed in ink.
const ticketStyle = TextStyle(
  fontFamily: 'monospace',
  fontWeight: FontWeight.w700,
  letterSpacing: 1.5,
  color: Palette.ink,
);

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: Palette.chili,
    primary: Palette.chili,
    onPrimary: Colors.white,
    surface: Palette.paper,
    onSurface: Palette.ink,
    error: const Color(0xFF9F1D12),
  );
  final shape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(Space.radius),
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: Palette.paper,
    textTheme: Typography.blackMountainView.apply(
      bodyColor: Palette.ink,
      displayColor: Palette.ink,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Palette.paper,
      foregroundColor: Palette.ink,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        color: Palette.ink,
        fontSize: 18,
        fontWeight: FontWeight.w900,
        letterSpacing: 1.5,
      ),
    ),
    dividerTheme: const DividerThemeData(color: Palette.line, space: 1),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Space.radius),
        borderSide: const BorderSide(color: Palette.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Space.radius),
        borderSide: const BorderSide(color: Palette.line),
      ),
      contentPadding: const EdgeInsets.all(Space.md),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(54),
        shape: shape,
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 48),
        foregroundColor: Palette.ink,
        side: const BorderSide(color: Palette.ink),
        shape: shape,
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: Colors.white,
      selectedColor: Palette.ink,
      secondarySelectedColor: Palette.ink,
      checkmarkColor: Colors.white,
      side: const BorderSide(color: Palette.line),
      labelStyle: const TextStyle(color: Palette.ink),
      secondaryLabelStyle: const TextStyle(color: Colors.white),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Space.radius),
        side: const BorderSide(color: Palette.line),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: Palette.paperDeep,
      surfaceTintColor: Colors.transparent,
      labelTextStyle: WidgetStateProperty.all(
        const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
      ),
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: Palette.ink,
      behavior: SnackBarBehavior.floating,
    ),
  );
}

/// Inline status note (error / success / info) used across screens.
class Notice extends StatelessWidget {
  const Notice({
    super.key,
    required this.message,
    this.tone = NoticeTone.info,
    this.icon,
  });

  final String message;
  final NoticeTone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final (bg, fg, fallback) = switch (tone) {
      NoticeTone.error => (
        Palette.chiliWash,
        Palette.chili,
        Icons.error_outline,
      ),
      NoticeTone.success => (
        Palette.noriWash,
        Palette.nori,
        Icons.check_circle_outline,
      ),
      NoticeTone.waiting => (Palette.yolkWash, Palette.ink, Icons.schedule),
      NoticeTone.info => (Palette.paperDeep, Palette.ink, Icons.info_outline),
    };
    return Semantics(
      liveRegion: tone != NoticeTone.info,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(Space.md - 2),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(Space.radius),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon ?? fallback, size: 20, color: fg),
            const SizedBox(width: Space.sm + 2),
            Expanded(
              child: Text(message, style: const TextStyle(height: 1.35)),
            ),
          ],
        ),
      ),
    );
  }
}

enum NoticeTone { info, success, error, waiting }
