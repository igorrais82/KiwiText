import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

import '../models/models.dart';

class KiwiPalette {
  const KiwiPalette({
    required this.background,
    required this.surface,
    required this.surfaceAlt,
    required this.ink,
    required this.muted,
    required this.accent,
    required this.accentSoft,
    required this.outline,
    required this.cork,
    required this.corkDark,
    required this.shadow,
    required this.dark,
  });

  final Color background;
  final Color surface;
  final Color surfaceAlt;
  final Color ink;
  final Color muted;
  final Color accent;
  final Color accentSoft;
  final Color outline;
  final Color cork;
  final Color corkDark;
  final Color shadow;
  final bool dark;

  static KiwiPalette of(AppSettings settings) {
    final base = Color(
      kAccentColors[settings.accentIndex % kAccentColors.length],
    );
    if (settings.dark) {
      final bg = Color.lerp(const Color(0xFF090E07), base, 0.04)!;
      final surface = Color.lerp(const Color(0xFF12180D), base, 0.06)!;
      return KiwiPalette(
        background: bg,
        surface: surface,
        surfaceAlt: Color.lerp(surface, base, 0.15)!,
        ink: const Color(0xFFF1F5E7),
        muted: const Color(0xFF9CAA88),
        accent: Color.lerp(base, const Color(0xFFD9E8B4), 0.55)!,
        accentSoft: Color.lerp(surface, base, 0.30)!,
        outline: Color.lerp(surface, const Color(0xFFD6E2C2), 0.16)!,
        cork: const Color(0xFF6A5337),
        corkDark: const Color(0xFF433321),
        shadow: const Color(0xCC000000),
        dark: true,
      );
    }
    final bg = Color.lerp(base, const Color(0xFFE9F3D0), 0.84)!;
    final surface = Color.lerp(base, const Color(0xFFFDFDF6), 0.955)!;
    return KiwiPalette(
      background: bg,
      surface: surface,
      surfaceAlt: Color.lerp(base, const Color(0xFFE3EFC8), 0.78)!,
      ink: const Color(0xFF1B1F14),
      muted: Color.lerp(base, const Color(0xFF46503A), 0.60)!,
      accent: base,
      accentSoft: Color.lerp(base, const Color(0xFFE6F2CA), 0.76)!,
      outline: Color.lerp(base, const Color(0xFFE9F3D0), 0.60)!,
      cork: const Color(0xFFB58A5B),
      corkDark: const Color(0xFF7A5735),
      shadow: const Color(0x33000000),
      dark: false,
    );
  }

  Color get onAccent => accent.computeLuminance() > 0.48
      ? const Color(0xFF171A12)
      : const Color(0xFFF8FAF1);

  Color onNote(int argb) {
    final c = Color(argb);
    return c.computeLuminance() > 0.40
        ? const Color(0xFF202416)
        : const Color(0xFFF7F8F0);
  }
}

/// Параметры плотности/декора, зависящие от выбранного стиля.
class UiTokens {
  const UiTokens(this.style, this.palette);

  final UiStyle style;
  final KiwiPalette palette;

  bool get minimal => style == UiStyle.minimal;
  bool get detailed => style == UiStyle.detailed;
  bool get realistic => style == UiStyle.realistic;
  bool get liquid => style == UiStyle.liquid;

  double get radius => switch (style) {
    UiStyle.standard => 22,
    UiStyle.minimal => 10,
    UiStyle.detailed => 18,
    UiStyle.realistic => 5,
    UiStyle.liquid => 28,
  };

  double get gap => switch (style) {
    UiStyle.standard => 16,
    UiStyle.minimal => 10,
    UiStyle.detailed => 20,
    UiStyle.realistic => 18,
    UiStyle.liquid => 18,
  };

  double get pagePadding => minimal ? 16 : 24;
  bool get showMeta => detailed || realistic || liquid;
  bool get showPreview => !minimal;
  bool get showNavLabels => !minimal;
  bool get serifTitles => detailed || realistic;
  bool get showShadows => style != UiStyle.minimal;
  bool get useCork => realistic;
  bool get glass => liquid;
  bool get showPins => realistic;
  bool get showWordCount => detailed || liquid;
  bool get showTooltips => detailed || liquid;
  bool get showHeaderSubtitle => !minimal;

  EdgeInsets get pageInsets =>
      EdgeInsets.fromLTRB(pagePadding, minimal ? 16 : 22, pagePadding, 28);

  TextStyle titleStyle(BuildContext context) {
    final base =
        Theme.of(context).textTheme.headlineMedium ??
        const TextStyle(fontSize: 22);
    return base.copyWith(
      fontFamily: serifTitles ? 'PlayfairDisplay' : 'Nunito',
      fontWeight: serifTitles ? FontWeight.w700 : FontWeight.w800,
      letterSpacing: serifTitles ? 0 : -0.4,
    );
  }
}

class KiwiTheme {
  static KiwiPalette palette(AppSettings settings) => KiwiPalette.of(settings);

  static UiTokens tokens(AppSettings settings) =>
      UiTokens(settings.style, palette(settings));

  static ThemeData build(AppSettings settings) {
    final p = palette(settings);
    final tokens = UiTokens(settings.style, p);
    final scale = settings.textScale;
    final scheme = ColorScheme(
      brightness: p.dark ? Brightness.dark : Brightness.light,
      primary: p.accent,
      onPrimary: p.onAccent,
      primaryContainer: p.accentSoft,
      onPrimaryContainer: p.ink,
      secondary: p.muted,
      onSecondary: p.surface,
      secondaryContainer: p.surfaceAlt,
      onSecondaryContainer: p.ink,
      tertiary: const Color(0xFF9A8756),
      onTertiary: p.surface,
      error: const Color(0xFFB4544A),
      onError: const Color(0xFFFFF8F6),
      surface: p.surface,
      onSurface: p.ink,
      surfaceContainerHighest: p.surfaceAlt,
      onSurfaceVariant: p.muted,
      outline: p.outline,
      outlineVariant: p.outline.withValues(alpha: 0.55),
      shadow: p.shadow,
      scrim: Colors.black54,
      inverseSurface: p.ink,
      onInverseSurface: p.surface,
      inversePrimary: p.accentSoft,
    );

    final body = 'Nunito';
    final display = tokens.serifTitles ? 'PlayfairDisplay' : 'Nunito';

    final textTheme = TextTheme(
      displayLarge: TextStyle(
        fontFamily: display,
        fontSize: 46 * scale,
        height: 1.08,
        fontWeight: FontWeight.w700,
        letterSpacing: tokens.serifTitles ? -0.5 : -1.2,
        color: p.ink,
      ),
      displayMedium: TextStyle(
        fontFamily: display,
        fontSize: 34 * scale,
        height: 1.12,
        fontWeight: FontWeight.w700,
        letterSpacing: tokens.serifTitles ? -0.2 : -0.8,
        color: p.ink,
      ),
      headlineLarge: TextStyle(
        fontFamily: display,
        fontSize: 28 * scale,
        height: 1.18,
        fontWeight: FontWeight.w700,
        color: p.ink,
      ),
      headlineMedium: TextStyle(
        fontFamily: display,
        fontSize: 23 * scale,
        height: 1.2,
        fontWeight: FontWeight.w700,
        color: p.ink,
      ),
      headlineSmall: TextStyle(
        fontFamily: body,
        fontSize: 19 * scale,
        height: 1.25,
        fontWeight: FontWeight.w800,
        color: p.ink,
      ),
      titleLarge: TextStyle(
        fontFamily: body,
        fontSize: 18 * scale,
        height: 1.3,
        fontWeight: FontWeight.w800,
        color: p.ink,
      ),
      titleMedium: TextStyle(
        fontFamily: body,
        fontSize: 15.5 * scale,
        height: 1.35,
        fontWeight: FontWeight.w700,
        color: p.ink,
      ),
      titleSmall: TextStyle(
        fontFamily: body,
        fontSize: 13.5 * scale,
        height: 1.35,
        fontWeight: FontWeight.w700,
        color: p.ink,
      ),
      bodyLarge: TextStyle(
        fontFamily: body,
        fontSize: 16 * scale,
        height: 1.5,
        fontWeight: FontWeight.w500,
        color: p.ink,
      ),
      bodyMedium: TextStyle(
        fontFamily: body,
        fontSize: 14 * scale,
        height: 1.48,
        fontWeight: FontWeight.w500,
        color: p.ink,
      ),
      bodySmall: TextStyle(
        fontFamily: body,
        fontSize: 12 * scale,
        height: 1.4,
        fontWeight: FontWeight.w500,
        color: p.muted,
      ),
      labelLarge: TextStyle(
        fontFamily: body,
        fontSize: 13.5 * scale,
        height: 1.2,
        fontWeight: FontWeight.w700,
        color: p.ink,
      ),
      labelMedium: TextStyle(
        fontFamily: body,
        fontSize: 11.5 * scale,
        height: 1.2,
        fontWeight: FontWeight.w700,
        color: p.muted,
        letterSpacing: 0.3,
      ),
      labelSmall: TextStyle(
        fontFamily: body,
        fontSize: 10.5 * scale,
        height: 1.2,
        fontWeight: FontWeight.w600,
        color: p.muted,
        letterSpacing: 0.4,
      ),
    );

    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(tokens.radius),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      brightness: p.dark ? Brightness.dark : Brightness.light,
      scaffoldBackgroundColor: p.background,
      canvasColor: p.background,
      textTheme: textTheme,
      fontFamily: body,
      splashFactory: tokens.minimal
          ? NoSplash.splashFactory
          : InkSparkle.splashFactory,
      dividerColor: p.outline.withValues(alpha: 0.7),
      dividerTheme: DividerThemeData(
        color: p.outline.withValues(alpha: 0.6),
        thickness: 1,
        space: 1,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        foregroundColor: p.ink,
        titleTextStyle: textTheme.headlineSmall,
      ),
      cardTheme: CardThemeData(
        color: p.surface,
        surfaceTintColor: Colors.transparent,
        elevation: tokens.showShadows ? 1.5 : 0,
        margin: EdgeInsets.zero,
        shape: shape,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.surface,
        hintStyle: textTheme.bodyMedium?.copyWith(
          color: p.muted.withValues(alpha: 0.75),
        ),
        contentPadding: EdgeInsets.symmetric(horizontal: 18, vertical: 15),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(tokens.radius * 0.8),
          borderSide: BorderSide(
            color: p.outline,
            width: tokens.minimal ? 1 : 1.2,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(tokens.radius * 0.8),
          borderSide: BorderSide(
            color: p.outline,
            width: tokens.minimal ? 1 : 1.2,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(tokens.radius * 0.8),
          borderSide: BorderSide(color: p.accent, width: 1.8),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: p.accent,
          foregroundColor: p.onAccent,
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
          textStyle: textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w800,
            color: p.onAccent,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(tokens.radius * 0.7),
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: p.surface,
          foregroundColor: p.ink,
          elevation: tokens.showShadows ? 2 : 0,
          minimumSize: const Size(0, 46),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          textStyle: textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w800,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(tokens.radius * 0.7),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: p.accent,
          textStyle: textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w800,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(tokens.radius * 0.6),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: p.ink,
          side: BorderSide(color: p.outline, width: 1.2),
          minimumSize: const Size(0, 46),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          textStyle: textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w800,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(tokens.radius * 0.7),
          ),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: p.ink,
          highlightColor: p.accentSoft,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(tokens.radius * 0.6),
          ),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: p.accent,
        foregroundColor: p.onAccent,
        elevation: tokens.showShadows ? 5 : 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(tokens.radius * 0.9),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(tokens.radius + 6),
        ),
        titleTextStyle: textTheme.headlineSmall,
        contentTextStyle: textTheme.bodyMedium,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: p.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(tokens.radius + 8),
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: p.ink,
        contentTextStyle: textTheme.bodyMedium?.copyWith(color: p.surface),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(tokens.radius * 0.7),
        ),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: p.accent,
        inactiveTrackColor: p.outline,
        thumbColor: p.accent,
        overlayColor: p.accent.withValues(alpha: 0.12),
        trackHeight: 4,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? p.onAccent : p.muted,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? p.accent : p.outline,
        ),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: p.surface,
        selectedColor: p.accentSoft,
        side: BorderSide(color: p.outline),
        labelStyle: textTheme.labelLarge!,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: p.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(tokens.radius * 0.8),
        ),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: p.ink,
          borderRadius: BorderRadius.circular(8),
        ),
        textStyle: textTheme.bodySmall?.copyWith(color: p.surface),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: p.accent,
        selectionColor: p.accent.withValues(alpha: 0.25),
        selectionHandleColor: p.accent,
      ),
      scrollbarTheme: ScrollbarThemeData(
        thumbColor: WidgetStateProperty.all(p.muted.withValues(alpha: 0.35)),
        radius: const Radius.circular(12),
        thickness: WidgetStateProperty.all(6),
      ),
    );
  }
}

double noteRotation(String id) {
  final seed = id.codeUnits.fold<int>(0, (a, b) => a + b);
  return ((seed % 11) - 5) * 0.009;
}

Color alpha(Color c, double a) => c.withValues(alpha: a);

TextStyle withSize(TextStyle? s, double size) =>
    (s ?? const TextStyle()).copyWith(fontSize: size);

double scaled(double v, AppSettings s) => lerpDouble(v, v * s.textScale, 1)!;
