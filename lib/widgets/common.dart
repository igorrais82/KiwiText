import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter, MaskFilter, BlurStyle;

import 'package:material_ui/material_ui.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/kiwi_theme.dart';
import 'kiwi_logo.dart';

bool isDesktopWidth(BuildContext context) =>
    MediaQuery.sizeOf(context).width >= 900;

class KiwiBackground extends StatelessWidget {
  const KiwiBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final settings = AppScope.of(context).settings;
    final p = KiwiPalette.of(settings);
    final tokens = UiTokens(settings.style, p);
    return CustomPaint(
      painter: tokens.glass
          ? _LiquidBackgroundPainter(
              dark: p.dark,
              accent: p.accent,
              cream: const Color(0xFFF6F2D8),
              skin: const Color(0xFFB58A5B),
            )
          : _FoliagePainter(
              background: p.background,
              soft: p.accentSoft,
              line: p.outline,
              dark: p.dark,
            ),
      child: child,
    );
  }
}

class _LiquidBackgroundPainter extends CustomPainter {
  _LiquidBackgroundPainter({
    required this.dark,
    required this.accent,
    required this.cream,
    required this.skin,
  });

  final bool dark;
  final Color accent;
  final Color cream;
  final Color skin;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: dark
              ? [
                  const Color(0xFF070D05),
                  const Color(0xFF111F0B),
                  const Color(0xFF0A1507),
                ]
              : [
                  const Color(0xFFE2F0C6),
                  const Color(0xFFBFDC91),
                  const Color(0xFFF4F9EB),
                ],
        ).createShader(rect),
    );

    void blob(Offset center, double radius, Color color, double blur) {
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..color = color
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, blur),
      );
    }

    final a = dark ? 0.28 : 0.68;
    blob(
      Offset(size.width * 0.16, size.height * 0.16),
      size.width * 0.42,
      accent.withValues(alpha: a * 0.68),
      size.width * 0.12,
    );
    blob(
      Offset(size.width * 0.92, size.height * 0.27),
      size.width * 0.38,
      const Color(0xFFA9CE63).withValues(alpha: a * 0.55),
      size.width * 0.14,
    );
    blob(
      Offset(size.width * 0.74, size.height * 0.88),
      size.width * 0.48,
      const Color(0xFF7FB03E).withValues(alpha: a * 0.45),
      size.width * 0.16,
    );
    blob(
      Offset(size.width * 0.18, size.height * 0.92),
      size.width * 0.34,
      skin.withValues(alpha: a * 0.22),
      size.width * 0.14,
    );
    blob(
      Offset(size.width * 0.58, size.height * 0.48),
      size.width * 0.30,
      cream.withValues(alpha: dark ? 0.055 : 0.30),
      size.width * 0.18,
    );
    if (!dark) {
      blob(
        Offset(size.width * 0.06, size.height * 0.56),
        size.width * 0.24,
        const Color(0xFF5D8E35).withValues(alpha: 0.20),
        size.width * 0.18,
      );
    }

    // Верхний световой блик.
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          stops: const [0, 0.45, 1],
          colors: [
            Colors.white.withValues(alpha: dark ? 0.06 : 0.28),
            Colors.transparent,
            Colors.black.withValues(alpha: dark ? 0.18 : 0.03),
          ],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(covariant _LiquidBackgroundPainter old) =>
      old.dark != dark || old.accent != accent;
}

class _FoliagePainter extends CustomPainter {
  _FoliagePainter({
    required this.background,
    required this.soft,
    required this.line,
    required this.dark,
  });

  final Color background;
  final Color soft;
  final Color line;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = background);
    final paint = Paint()..style = PaintingStyle.fill;
    final opacity = dark ? 0.16 : 0.35;

    paint.color = soft.withValues(alpha: opacity * 0.8);
    canvas.drawCircle(
      Offset(size.width * 0.92, size.height * 0.05),
      size.width * 0.22,
      paint,
    );
    canvas.drawCircle(
      Offset(size.width * 0.03, size.height * 0.78),
      size.width * 0.2,
      paint,
    );

    paint.color = line.withValues(alpha: dark ? 0.20 : 0.30);
    final leaf = Path()
      ..moveTo(size.width * 0.85, size.height * 0.74)
      ..cubicTo(
        size.width * 0.92,
        size.height * 0.62,
        size.width * 0.99,
        size.height * 0.64,
        size.width * 0.99,
        size.height * 0.64,
      )
      ..cubicTo(
        size.width * 0.94,
        size.height * 0.75,
        size.width * 0.88,
        size.height * 0.78,
        size.width * 0.85,
        size.height * 0.74,
      )
      ..close();
    canvas.drawPath(leaf, paint);
    canvas.save();
    canvas.translate(size.width * 0.08, size.height * 0.18);
    canvas.rotate(-0.8);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: 150, height: 46),
      paint,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _FoliagePainter old) =>
      old.background != background || old.soft != soft || old.dark != dark;
}

/// РџСЂРѕР±РєРѕРІР°СЏ РґРѕСЃРєР° РґР»СЏ В«СЂРµР°Р»РёСЃС‚РёС‡РЅРѕРіРѕВ» СЃС‚РёР»СЏ.
class CorkBoard extends StatelessWidget {
  const CorkBoard({
    super.key,
    required this.child,
    this.padding = 18,
    this.radius = 10,
  });

  final Widget child;
  final double padding;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final p = KiwiPalette.of(AppScope.of(context).settings);
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: CustomPaint(
        painter: _CorkPainter(p.cork, p.corkDark, p.dark),
        child: Container(
          decoration: BoxDecoration(
            border: Border.all(
              color: p.corkDark.withValues(alpha: 0.8),
              width: 6,
            ),
            borderRadius: BorderRadius.circular(radius),
          ),
          padding: EdgeInsets.all(padding),
          child: child,
        ),
      ),
    );
  }
}

class _CorkPainter extends CustomPainter {
  _CorkPainter(this.base, this.dark, this.isDark);

  final Color base;
  final Color dark;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(base, Colors.white, isDark ? 0.02 : 0.10)!,
            base,
            Color.lerp(base, dark, 0.32)!,
          ],
        ).createShader(rect),
    );

    final rnd = math.Random(77);
    final paint = Paint();
    for (
      var i = 0;
      i < (size.width * size.height / 240).clamp(400, 2400);
      i++
    ) {
      final x = rnd.nextDouble() * size.width;
      final y = rnd.nextDouble() * size.height;
      final r = 0.6 + rnd.nextDouble() * 2.6;
      final shade = rnd.nextDouble();
      paint.color = shade > 0.55
          ? Color.lerp(
              base,
              dark,
              0.25 + rnd.nextDouble() * 0.35,
            )!.withValues(alpha: 0.38)
          : Color.lerp(
              base,
              Colors.white,
              0.25 + rnd.nextDouble() * 0.3,
            )!.withValues(alpha: 0.28);
      canvas.drawOval(
        Rect.fromCenter(center: Offset(x, y), width: r * 2.4, height: r),
        paint,
      );
    }

    // Р’РёРЅСЊРµС‚РєР° РїРѕ РєСЂР°СЏРј.
    canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          center: Alignment.center,
          radius: 0.9,
          colors: [
            Colors.transparent,
            Colors.black.withValues(alpha: isDark ? 0.30 : 0.16),
          ],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(covariant _CorkPainter old) =>
      old.base != base || old.isDark != isDark;
}

/// Панель «жидкого стекла»: матовое размытие, блик и тонкая грань.
class LiquidGlass extends StatelessWidget {
  const LiquidGlass({
    super.key,
    required this.child,
    this.borderRadius = 28,
    this.blur = 24,
    this.tint,
    this.padding = EdgeInsets.zero,
    this.margin,
    this.opacity = 1,
  });

  final Widget child;
  final double borderRadius;
  final double blur;
  final Color? tint;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    final p = KiwiPalette.of(AppScope.of(context).settings);
    final dark = p.dark;
    final accent = tint ?? p.accent;
    final base = dark ? const Color(0xFF10170C) : const Color(0xFFFFFFFF);
    final fill = Color.lerp(base, accent, dark ? 0.10 : 0.14)!;
    final fillColor = fill.withValues(
      alpha: (dark ? 0.50 : 0.68) * opacity.clamp(0, 1),
    );
    final border = dark
        ? Colors.white.withValues(alpha: 0.17 * opacity)
        : Color.lerp(
            Colors.white,
            accent,
            0.22,
          )!.withValues(alpha: 0.88 * opacity);

    return Container(
      margin: margin,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: dark ? 0.34 : 0.18),
            blurRadius: 28,
            offset: const Offset(0, 14),
          ),
          if (!dark)
            BoxShadow(
              color: accent.withValues(alpha: 0.12),
              blurRadius: 20,
              offset: const Offset(0, 6),
            ),
          BoxShadow(
            color: Colors.white.withValues(alpha: dark ? 0.055 : 0.42),
            blurRadius: 1,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(borderRadius),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  fillColor.withValues(alpha: (fillColor.a * 1.22).clamp(0, 1)),
                  fillColor.withValues(alpha: (fillColor.a * 0.72).clamp(0, 1)),
                ],
              ),
              border: Border.all(color: border, width: 1),
            ),
            child: Stack(
              children: [
                Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: GlassSheenPainter(
                        tint: accent,
                        dark: dark,
                        opacity: opacity,
                      ),
                    ),
                  ),
                ),
                Padding(padding: padding, child: child),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class GlassSheenPainter extends CustomPainter {
  GlassSheenPainter({
    required this.tint,
    required this.dark,
    required this.opacity,
  });

  final Color tint;
  final bool dark;
  final double opacity;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          stops: const [0, 0.36, 1],
          colors: [
            Colors.white.withValues(alpha: (dark ? 0.13 : 0.55) * opacity),
            Colors.white.withValues(alpha: (dark ? 0.025 : 0.12) * opacity),
            Colors.transparent,
          ],
        ).createShader(rect),
    );
    if (!dark) {
      canvas.drawRect(
        rect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: const [0, 0.55, 1],
            colors: [
              Colors.transparent,
              Colors.transparent,
              Colors.black.withValues(alpha: 0.055 * opacity),
            ],
          ).createShader(rect),
      );
    }
    canvas.drawCircle(
      Offset(size.width * 0.88, size.height * 1.12),
      size.width * 0.62,
      Paint()
        ..shader = RadialGradient(
          colors: [
            tint.withValues(alpha: (dark ? 0.20 : 0.24) * opacity),
            Colors.transparent,
          ],
        ).createShader(rect),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect.deflate(1), const Radius.circular(27)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = Colors.white.withValues(
          alpha: (dark ? 0.075 : 0.30) * opacity,
        ),
    );
  }

  @override
  bool shouldRepaint(covariant GlassSheenPainter old) =>
      old.tint != tint || old.dark != dark || old.opacity != opacity;
}

class KiwiPageHeader extends StatelessWidget {
  const KiwiPageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.actions = const [],
    this.eyebrow,
    this.showLogo = false,
  });

  final String title;
  final String? subtitle;
  final List<Widget> actions;
  final String? eyebrow;
  final bool showLogo;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context).settings;
    final tokens = UiTokens(app.style, KiwiPalette.of(app));
    return Padding(
      padding: EdgeInsets.only(bottom: tokens.gap),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: tokens
                  .titleStyle(context)
                  .copyWith(
                    fontSize: tokens.serifTitles ? 30 : 27,
                    letterSpacing: tokens.serifTitles ? -0.2 : -0.7,
                  ),
            ),
          ),
          if (actions.isNotEmpty) ...[
            const SizedBox(width: 10),
            Wrap(
              spacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: actions,
            ),
          ],
        ],
      ),
    );
  }
}

class KiwiIconButton extends StatelessWidget {
  const KiwiIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.tooltip,
    this.active = false,
    this.danger = false,
    this.filled = false,
    this.size = 46,
  });

  final Widget icon;
  final VoidCallback? onPressed;
  final String? tooltip;
  final bool active;
  final bool danger;
  final bool filled;
  final double size;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bg = danger
        ? const Color(0xFFB4544A)
        : active
        ? theme.colorScheme.primary
        : filled
        ? theme.colorScheme.surface
        : Colors.transparent;
    final fg = (active || danger)
        ? const Color(0xFFFFFBF5)
        : theme.colorScheme.onSurface;
    final button = Material(
      color: bg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(
          theme.cardTheme.shape is RoundedRectangleBorder
              ? ((theme.cardTheme.shape as RoundedRectangleBorder).borderRadius
                            as BorderRadius)
                        .topLeft
                        .x *
                    0.7
              : 12,
        ),
        side: filled || active || danger
            ? BorderSide.none
            : BorderSide(
                color: theme.colorScheme.outline.withValues(alpha: 0.55),
              ),
      ),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(14),
        child: SizedBox(
          width: size,
          height: size,
          child: Center(
            child: IconTheme(
              data: IconThemeData(color: fg, size: 21),
              child: icon,
            ),
          ),
        ),
      ),
    );
    if (tooltip == null) return button;
    return Tooltip(message: tooltip!, child: button);
  }
}

/// Кнопка «плюс»: с подписью на широком экране и ровно по центру на телефоне.
class KiwiAddButton extends StatelessWidget {
  const KiwiAddButton({
    super.key,
    required this.onPressed,
    required this.label,
    this.icon = Icons.add_rounded,
    this.showLabel = true,
  });

  final VoidCallback? onPressed;
  final String label;
  final IconData icon;
  final bool showLabel;

  @override
  Widget build(BuildContext context) {
    if (!showLabel) {
      return SizedBox(
        width: 46,
        height: 46,
        child: FilledButton(
          onPressed: onPressed,
          style: FilledButton.styleFrom(
            minimumSize: const Size(46, 46),
            padding: EdgeInsets.zero,
          ),
          child: Icon(icon, size: 22),
        ),
      );
    }
    return FilledButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 20),
      label: Text(label),
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 46),
        padding: const EdgeInsets.symmetric(horizontal: 18),
      ),
    );
  }
}

class KiwiSearchField extends StatelessWidget {
  const KiwiSearchField({
    super.key,
    required this.controller,
    this.hint = 'Поиск…',
    this.onChanged,
    this.width,
  });

  final TextEditingController controller;
  final String hint;
  final ValueChanged<String>? onChanged;
  final double? width;

  @override
  Widget build(BuildContext context) {
    final settings = AppScope.of(context).settings;
    final p = KiwiPalette.of(settings);
    final tokens = UiTokens(settings.style, p);
    final field = TextField(
      controller: controller,
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      style: Theme.of(context).textTheme.bodyMedium,
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: const Icon(Icons.search_rounded, size: 20),
        suffixIcon: controller.text.isEmpty
            ? null
            : IconButton(
                icon: const Icon(Icons.close_rounded, size: 18),
                onPressed: () {
                  controller.clear();
                  onChanged?.call('');
                },
              ),
        isDense: true,
        filled: !tokens.glass,
        contentPadding: const EdgeInsets.symmetric(vertical: 13),
        border: tokens.glass ? InputBorder.none : null,
        enabledBorder: tokens.glass ? InputBorder.none : null,
        focusedBorder: tokens.glass ? InputBorder.none : null,
      ),
    );
    if (tokens.glass) {
      return SizedBox(
        width: width,
        child: LiquidGlass(
          borderRadius: 999,
          blur: 18,
          tint: p.accent,
          child: field,
        ),
      );
    }
    return SizedBox(width: width, child: field);
  }
}

class KiwiEmptyState extends StatelessWidget {
  const KiwiEmptyState({
    super.key,
    required this.title,
    required this.message,
    this.action,
    this.icon,
  });

  final String title;
  final String message;
  final Widget? action;
  final Widget? icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              icon ?? const KiwiBirdIcon(size: 108),
              const SizedBox(height: 22),
              Text(
                title,
                style: theme.textTheme.headlineSmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              if (action != null) ...[const SizedBox(height: 22), action!],
            ],
          ),
        ),
      ),
    );
  }
}

class KiwiConfirmDialog extends StatelessWidget {
  const KiwiConfirmDialog({
    super.key,
    required this.title,
    required this.message,
    this.confirmLabel = 'Да',
    this.cancelLabel = 'Нет',
    this.danger = true,
    this.icon,
  });

  final String title;
  final String message;
  final String confirmLabel;
  final String cancelLabel;
  final bool danger;
  final Widget? icon;

  static Future<bool> show(
    BuildContext context, {
    required String title,
    required String message,
    String confirmLabel = 'Да',
    String cancelLabel = 'Нет',
    bool danger = true,
    Widget? icon,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (_) => KiwiConfirmDialog(
        title: title,
        message: message,
        confirmLabel: confirmLabel,
        cancelLabel: cancelLabel,
        danger: danger,
        icon: icon,
      ),
    );
    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AlertDialog(
      icon:
          icon ??
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: danger
                  ? const Color(0xFFB4544A).withValues(alpha: 0.12)
                  : theme.colorScheme.primaryContainer,
              shape: BoxShape.circle,
            ),
            child: Icon(
              danger
                  ? Icons.delete_outline_rounded
                  : Icons.help_outline_rounded,
              color: danger
                  ? const Color(0xFFB4544A)
                  : theme.colorScheme.primary,
            ),
          ),
      title: Text(title),
      content: Text(message),
      actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(cancelLabel),
        ),
        FilledButton(
          style: danger
              ? FilledButton.styleFrom(backgroundColor: const Color(0xFFB4544A))
              : null,
          onPressed: () => Navigator.pop(context, true),
          child: Text(confirmLabel),
        ),
      ],
    );
  }
}

class KiwiColorPicker extends StatelessWidget {
  const KiwiColorPicker({
    super.key,
    required this.selected,
    required this.onSelected,
    this.compact = false,
  });

  final int selected;
  final ValueChanged<int> onSelected;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Wrap(
      spacing: 9,
      runSpacing: 9,
      children: [
        for (final c in kNoteColors)
          Builder(
            builder: (context) {
              final meaning = app.colorMeaning(c);
              final label = meaning.isEmpty
                  ? noteColorName(c)
                  : '${noteColorName(c)} · $meaning';
              return Tooltip(
                message: label,
                child: GestureDetector(
                  onTap: () => onSelected(c),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    width: compact ? 30 : 38,
                    height: compact ? 30 : 38,
                    decoration: BoxDecoration(
                      color: Color(c),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: selected == c
                            ? Theme.of(context).colorScheme.onSurface
                            : Colors.black.withValues(alpha: 0.08),
                        width: selected == c ? 2.4 : 1,
                      ),
                      boxShadow: [
                        if (selected == c)
                          BoxShadow(
                            color: Color(c).withValues(alpha: 0.5),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                      ],
                    ),
                    child: selected == c
                        ? Icon(
                            Icons.check_rounded,
                            size: compact ? 16 : 20,
                            color: KiwiPalette.of(app.settings).onNote(c),
                          )
                        : null,
                  ),
                ),
              );
            },
          ),
      ],
    );
  }
}

/// Поле «что означает этот цвет» для заметок и напоминаний.
class KiwiColorMeaningField extends StatefulWidget {
  const KiwiColorMeaningField({
    super.key,
    required this.color,
    this.compact = false,
  });

  final int color;
  final bool compact;

  @override
  State<KiwiColorMeaningField> createState() => _KiwiColorMeaningFieldState();
}

class _KiwiColorMeaningFieldState extends State<KiwiColorMeaningField> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focus = FocusNode();
  Timer? _timer;
  AppState? _app;
  int? _loadedColor;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _app = AppScope.of(context);
    if (_loadedColor != widget.color) {
      _loadedColor = widget.color;
      _controller.text = _app?.colorMeaning(widget.color) ?? '';
    }
  }

  @override
  void didUpdateWidget(KiwiColorMeaningField old) {
    super.didUpdateWidget(old);
    if (old.color != widget.color) {
      _timer?.cancel();
      _loadedColor = widget.color;
      _controller.text = _app?.colorMeaning(widget.color) ?? '';
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    final text = _controller.text;
    if (text.trim().isNotEmpty ||
        _app?.colorMeaning(widget.color).isNotEmpty == true) {
      _app?.setColorMeaning(widget.color, text);
    }
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 320), () {
      _app?.setColorMeaning(widget.color, value);
    });
  }

  void _clear() {
    _controller.clear();
    _timer?.cancel();
    _app?.setColorMeaning(widget.color, '');
    _focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = KiwiPalette.of(AppScope.of(context).settings);
    return Row(
      children: [
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: Color(widget.color),
            shape: BoxShape.circle,
            border: Border.all(color: p.ink.withValues(alpha: 0.16)),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: TextField(
            controller: _controller,
            focusNode: _focus,
            onChanged: _onChanged,
            textInputAction: TextInputAction.done,
            style: theme.textTheme.bodyMedium,
            decoration: InputDecoration(
              isDense: true,
              hintText: 'Значение цвета, например «работа»',
              hintStyle: theme.textTheme.bodySmall?.copyWith(
                color: p.muted.withValues(alpha: 0.8),
              ),
              contentPadding: EdgeInsets.symmetric(
                horizontal: 12,
                vertical: widget.compact ? 9 : 12,
              ),
              suffixIcon: _controller.text.trim().isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Очистить',
                      onPressed: _clear,
                      icon: const Icon(Icons.close_rounded, size: 17),
                    ),
            ),
          ),
        ),
      ],
    );
  }
}

class KiwiTag extends StatelessWidget {
  const KiwiTag({super.key, required this.label, this.icon, this.color});

  final String label;
  final Widget? icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = color ?? theme.colorScheme.primary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: c.withValues(alpha: 0.22)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            IconTheme(
              data: IconThemeData(color: c, size: 12),
              child: icon!,
            ),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: c,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}

/// РђРґР°РїС‚РёРІРЅР°СЏ В«РєР»Р°РґРєР°В» РёР· РєР°СЂС‚РѕС‡РµРє СЂР°Р·РЅРѕР№ РІС‹СЃРѕС‚С‹.
/// Мозаика с карточками разной ширины: 3, 2 или 1 в ряд.
class KiwiMosaic extends StatelessWidget {
  const KiwiMosaic({
    super.key,
    required this.children,
    required this.spans,
    this.units = 6,
    this.spacing = 14,
  });

  final List<Widget> children;
  final List<int> spans;
  final int units;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return const SizedBox.shrink();
    final rows = <List<int>>[];
    var row = <int>[];
    var used = 0;
    for (var i = 0; i < children.length; i++) {
      final span = (i < spans.length ? spans[i] : units).clamp(1, units);
      if (row.isNotEmpty && used + span > units) {
        rows.add(row);
        row = [];
        used = 0;
      }
      row.add(i);
      used += span;
      if (used >= units) {
        rows.add(row);
        row = [];
        used = 0;
      }
    }
    if (row.isNotEmpty) rows.add(row);

    return Column(
      children: [
        for (var r = 0; r < rows.length; r++) ...[
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var j = 0; j < rows[r].length; j++) ...[
                  if (j > 0) SizedBox(width: spacing),
                  Expanded(
                    flex: spans[rows[r][j]].clamp(1, units),
                    child: children[rows[r][j]],
                  ),
                ],
              ],
            ),
          ),
          if (r != rows.length - 1) SizedBox(height: spacing),
        ],
      ],
    );
  }
}

class KiwiMasonry extends StatelessWidget {
  const KiwiMasonry({
    super.key,
    required this.children,
    required this.estimatedHeights,
    this.minColumnWidth = 240,
    this.maxColumns = 3,
    this.spacing = 14,
  });

  final List<Widget> children;
  final List<double> estimatedHeights;
  final double minColumnWidth;
  final int maxColumns;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        var columns = (width / minColumnWidth).floor().clamp(1, maxColumns);
        if (width < 520) columns = 1;
        final buckets = List.generate(columns, (_) => <int>[]);
        final heights = List.filled(columns, 0.0);
        for (var i = 0; i < children.length; i++) {
          var target = 0;
          for (var c = 1; c < columns; c++) {
            if (heights[c] < heights[target]) target = c;
          }
          buckets[target].add(i);
          heights[target] +=
              (i < estimatedHeights.length ? estimatedHeights[i] : 180) +
              spacing;
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var c = 0; c < columns; c++) ...[
              if (c > 0) SizedBox(width: spacing),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final i in buckets[c]) ...[
                      children[i],
                      SizedBox(height: spacing),
                    ],
                  ],
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

class KiwiSwitchRow extends StatelessWidget {
  const KiwiSwitchRow({
    super.key,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
    this.icon,
  });

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  final Widget? icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        if (icon != null)
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(child: icon),
          ),
        if (icon != null) const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: theme.textTheme.titleSmall),
              const SizedBox(height: 2),
              Text(subtitle, style: theme.textTheme.bodySmall),
            ],
          ),
        ),
        Switch(value: value, onChanged: onChanged),
      ],
    );
  }
}
