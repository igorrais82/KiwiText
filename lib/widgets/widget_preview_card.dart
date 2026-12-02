import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import '../models/models.dart';

/// Мини-карточка, которую видно в редакторе и на домашнем экране Android.
class WidgetPreviewCard extends StatelessWidget {
  const WidgetPreviewCard({
    super.key,
    required this.config,
    required this.lines,
    required this.count,
  });

  final WidgetConfig config;
  final List<WidgetLine> lines;
  final int count;

  @override
  Widget build(BuildContext context) {
    final accent = Color(config.color);
    final style = config.style;
    final dark = style != WidgetStyle.paper;
    final text = dark ? const Color(0xFFF4F8EC) : const Color(0xFF1B1F14);
    final muted = dark ? const Color(0xFFB7C5A3) : const Color(0xFF5E6B4F);
    final onAccent = accent.computeLuminance() > 0.48
        ? const Color(0xFF1B1F14)
        : const Color(0xFFF7FAF1);

    final gradient = switch (style) {
      WidgetStyle.glass => LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color.lerp(accent, Colors.black, 0.48)!,
          const Color(0xFF0C1409),
        ],
      ),
      WidgetStyle.paper => LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color.lerp(accent, const Color(0xFFFFFDF4), 0.82)!,
          const Color(0xFFFFFDF4),
        ],
      ),
      WidgetStyle.minimal => LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [accent, Color.lerp(accent, Colors.black, 0.28)!],
      ),
    };

    final image = _image();
    final visibleLines = lines.take(image == null ? 3 : 2).toList();
    final countLabel = switch (config.kind) {
      WidgetKind.notes => 'заметок',
      WidgetKind.texts => 'текстов',
      WidgetKind.reminders => 'напоминаний',
    };
    final foreground = style == WidgetStyle.minimal ? onAccent : text;

    return SizedBox(
      width: 300,
      height: 180,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: gradient,
            border: Border.all(
              color: style == WidgetStyle.glass
                  ? Colors.white.withValues(alpha: 0.26)
                  : Colors.black.withValues(alpha: 0.08),
            ),
          ),
          child: Stack(
            children: [
              Positioned(
                right: -40,
                top: -50,
                child: Container(
                  width: 170,
                  height: 170,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(
                      alpha: style == WidgetStyle.paper ? 0.28 : 0.08,
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 14, 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 18,
                                height: 18,
                                decoration: BoxDecoration(
                                  color: style == WidgetStyle.glass
                                      ? Colors.white.withValues(alpha: 0.16)
                                      : foreground.withValues(alpha: 0.10),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Icon(
                                  Icons.eco_rounded,
                                  size: 12,
                                  color: style == WidgetStyle.glass
                                      ? Colors.white.withValues(alpha: 0.86)
                                      : foreground.withValues(alpha: 0.75),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  config.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontFamily: 'Nunito',
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w800,
                                    color: foreground,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 7),
                          if (config.showCount)
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  '$count',
                                  style: TextStyle(
                                    fontFamily: 'Nunito',
                                    fontSize: 29,
                                    height: 1,
                                    fontWeight: FontWeight.w900,
                                    color: style == WidgetStyle.minimal
                                        ? onAccent
                                        : accent,
                                  ),
                                ),
                                const SizedBox(width: 5),
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 2),
                                  child: Text(
                                    countLabel,
                                    style: TextStyle(
                                      fontFamily: 'Nunito',
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w700,
                                      color: muted,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          const SizedBox(height: 6),
                          for (final line in visibleLines)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 3),
                              child: Row(
                                children: [
                                  Container(
                                    width: 5,
                                    height: 5,
                                    decoration: BoxDecoration(
                                      color: Color(line.color),
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      line.title.trim().isEmpty
                                          ? 'Без названия'
                                          : line.title.trim(),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontFamily: 'Nunito',
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w600,
                                        color: foreground.withValues(
                                          alpha: 0.86,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          const Spacer(),
                          Text(
                            'KiwiText',
                            style: TextStyle(
                              fontFamily: 'PlayfairDisplay',
                              fontStyle: FontStyle.italic,
                              fontSize: 10,
                              color: muted.withValues(alpha: 0.8),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (image != null) ...[
                      const SizedBox(width: 10),
                      Container(
                        width: 60,
                        height: 60,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.13),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.24),
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: image,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget? _image() {
    if (config.imageId == 'none') return null;
    if (config.imageId == 'custom' && config.imageData != null) {
      try {
        return Image.memory(
          base64Decode(config.imageData!),
          fit: BoxFit.cover,
          gaplessPlayback: true,
        );
      } catch (_) {
        return null;
      }
    }
    if (config.imageId == 'icon') {
      return Image.asset('assets/images/kiwi_icon.png', fit: BoxFit.cover);
    }
    return Image.asset('assets/images/kiwi_badge.png', fit: BoxFit.cover);
  }
}
