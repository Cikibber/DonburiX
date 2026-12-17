import 'package:flutter/material.dart';

import 'focus_ring.dart';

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
  static const onYolk = Color(0xFF422D00);
}

abstract final class Space {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 16.0;
  static const lg = 24.0;
  static const xl = 32.0;
  static const page = 20.0;
  static const radius = 14.0;
  static const radiusSm = 8.0;
}

const _sans = 'PlusJakartaSans';

/// Order number, logo and step numbers, like a stamped kitchen ticket.
const ticketStyle = TextStyle(
  fontFamily: 'JetBrainsMono',
  fontWeight: FontWeight.w700,
  fontSize: 14,
  letterSpacing: 0.8,
  color: Palette.ink,
);

const _textTheme = TextTheme(
  headlineMedium: TextStyle(
    fontSize: 26,
    height: 32 / 26,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.4,
  ),
  headlineSmall: TextStyle(
    fontSize: 24,
    height: 30 / 24,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.3,
  ),
  titleLarge: TextStyle(
    fontSize: 20,
    height: 26 / 20,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.2,
  ),
  titleMedium: TextStyle(
    fontSize: 16,
    height: 22 / 16,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.1,
  ),
  bodyLarge: TextStyle(fontSize: 14, height: 20 / 14, letterSpacing: 0),
  bodyMedium: TextStyle(fontSize: 14, height: 20 / 14, letterSpacing: 0),
  bodySmall: TextStyle(
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w500,
    letterSpacing: 0,
  ),
  labelLarge: TextStyle(
    fontSize: 15,
    height: 20 / 15,
    fontWeight: FontWeight.w700,
    letterSpacing: 0,
  ),
  labelMedium: TextStyle(
    fontSize: 13,
    height: 18 / 13,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
  ),
);

/// White 48px square icon button with a hairline border.
final squareIconStyle = IconButton.styleFrom(
  fixedSize: const Size.square(48),
  backgroundColor: Colors.white,
  foregroundColor: Palette.ink,
  disabledBackgroundColor: Palette.paper,
  side: const BorderSide(color: Palette.line),
  shape: RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(Space.radius),
  ),
).copyWith(backgroundBuilder: focusRingBuilder);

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
    // Desktop browsers default to compact, which shrinks 48px targets to 40.
    visualDensity: VisualDensity.standard,
    colorScheme: scheme,
    scaffoldBackgroundColor: Palette.paper,
    fontFamily: _sans,
    textTheme: _textTheme.apply(
      fontFamily: _sans,
      bodyColor: Palette.ink,
      displayColor: Palette.ink,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: Palette.paper,
      foregroundColor: Palette.ink,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      toolbarHeight: 72,
      titleSpacing: Space.page,
      shape: const Border(bottom: BorderSide(color: Palette.line)),
      titleTextStyle: _textTheme.titleLarge!.copyWith(
        fontFamily: _sans,
        color: Palette.ink,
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
        backgroundBuilder: focusRingBuilder,
        minimumSize: const Size.fromHeight(48),
        disabledBackgroundColor: Palette.paperDeep,
        disabledForegroundColor: Palette.inkSoft,
        shape: shape,
        textStyle: _textTheme.labelLarge!.copyWith(fontFamily: _sans),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        backgroundBuilder: focusRingBuilder,
        minimumSize: const Size(48, 48),
        backgroundColor: Colors.white,
        foregroundColor: Palette.ink,
        side: const BorderSide(color: Palette.line),
        shape: shape,
        textStyle: _textTheme.labelLarge!.copyWith(fontFamily: _sans),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(backgroundBuilder: focusRingBuilder),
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
      height: 64,
      indicatorColor: Colors.transparent,
      overlayColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.focused) ? Palette.yolk : null,
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected)
              ? Palette.ink
              : Palette.inkSoft,
        ),
      ),
      surfaceTintColor: Colors.transparent,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontFamily: _sans,
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: states.contains(WidgetState.selected)
              ? Palette.ink
              : Palette.inkSoft,
        ),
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
