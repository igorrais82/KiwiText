import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/kiwi_theme.dart';
import 'common.dart';

class NoteCard extends StatefulWidget {
  const NoteCard({
    super.key,
    required this.note,
    required this.onOpen,
    required this.onDelete,
    required this.trashMode,
    required this.tokens,
    this.onPin,
    this.selected = false,
    this.index = 0,
    this.compact = false,
  });

  final Note note;
  final VoidCallback onOpen;
  final VoidCallback onDelete;
  final bool trashMode;
  final UiTokens tokens;
  final VoidCallback? onPin;
  final bool selected;
  final int index;
  final bool compact;

  @override
  State<NoteCard> createState() => _NoteCardState();
}

class _NoteCardState extends State<NoteCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _wobble = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );
  bool _hover = false;

  @override
  void initState() {
    super.initState();
    _syncWobble();
  }

  @override
  void didUpdateWidget(NoteCard old) {
    super.didUpdateWidget(old);
    if (old.trashMode != widget.trashMode) _syncWobble();
  }

  void _syncWobble() {
    if (!widget.trashMode) {
      _wobble.stop();
      _wobble.value = 0;
    } else {
      _wobble.repeat();
    }
  }

  @override
  void dispose() {
    _wobble.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final note = widget.note;
    final tokens = widget.tokens;
    final app = AppScope.of(context);
    final p = KiwiPalette.of(app.settings);
    final theme = Theme.of(context);
    final meaning = app.colorMeaning(note.color);
    final noteColor = Color(note.color);
    final base = tokens.glass
        ? Color.lerp(
            p.dark ? p.surface : Colors.white,
            noteColor,
            p.dark ? 0.26 : 0.30,
          )!
        : noteColor;
    final ink = tokens.glass
        ? (p.dark ? const Color(0xFFF4F8EC) : const Color(0xFF1B1F14))
        : p.onNote(note.color);
    final radius = tokens.radius;
    final minHeight = widget.compact
        ? 108.0
        : (tokens.minimal
              ? 88.0 + math.min(60, note.preview.length * 0.25)
              : (tokens.realistic ? note.baseHeight + 6 : note.baseHeight));

    final card = AnimatedBuilder(
      animation: _wobble,
      builder: (context, child) {
        final phase = widget.index * 0.7;
        final wobble = widget.trashMode
            ? math.sin(_wobble.value * math.pi * 2 + phase) * 0.011
            : 0.0;
        final lift = widget.trashMode
            ? math.sin(_wobble.value * math.pi * 2 + phase).abs() * 1.4
            : 0.0;
        final rotation = tokens.realistic ? noteRotation(note.id) : 0.0;
        return Transform.translate(
          offset: Offset(0, -lift),
          child: Transform.rotate(
            angle: rotation + wobble,
            alignment: Alignment.center,
            child: child,
          ),
        );
      },
      child: MouseRegion(
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 170),
          constraints: BoxConstraints(minHeight: minHeight),
          transform: Matrix4.translationValues(
            0,
            _hover && !widget.trashMode ? -2 : 0,
            0,
          ),
          decoration: BoxDecoration(
            color: tokens.glass
                ? base.withValues(alpha: p.dark ? 0.58 : 0.74)
                : base,
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(
              color: tokens.glass
                  ? (p.dark
                        ? Colors.white.withValues(alpha: 0.22)
                        : Color.lerp(
                            Colors.white,
                            noteColor,
                            0.25,
                          )!.withValues(alpha: 0.90))
                  : (widget.selected
                        ? p.ink.withValues(alpha: 0.85)
                        : Colors.black.withValues(
                            alpha: tokens.minimal ? 0.10 : 0.06,
                          )),
              width: widget.selected
                  ? 2.2
                  : (tokens.glass ? 1 : (tokens.minimal ? 1 : 0.8)),
            ),
            boxShadow: tokens.showShadows
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(
                        alpha: tokens.glass
                            ? (_hover ? 0.36 : 0.28)
                            : (tokens.realistic
                                  ? (_hover ? 0.30 : 0.22)
                                  : (_hover ? 0.14 : 0.08)),
                      ),
                      blurRadius: tokens.glass
                          ? (_hover ? 30 : 22)
                          : (tokens.realistic ? (_hover ? 24 : 16) : 12),
                      offset: Offset(
                        0,
                        tokens.glass
                            ? (_hover ? 14 : 9)
                            : (tokens.realistic ? (_hover ? 10 : 7) : 4),
                      ),
                    ),
                    if (tokens.realistic)
                      BoxShadow(
                        color: Colors.white.withValues(alpha: 0.35),
                        blurRadius: 0,
                        offset: const Offset(1, 1),
                        spreadRadius: 0,
                      ),
                  ]
                : null,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(radius),
            child: CustomPaint(
              painter: tokens.glass
                  ? GlassSheenPainter(tint: noteColor, dark: p.dark, opacity: 1)
                  : (tokens.realistic
                        ? _PaperGrainPainter(base)
                        : (tokens.minimal ? null : _SoftTexturePainter(base))),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: widget.trashMode ? null : widget.onOpen,
                  onLongPress: widget.trashMode ? null : widget.onPin,
                  child: Stack(
                    children: [
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          widget.compact ? 11 : (tokens.minimal ? 14 : 18),
                          widget.compact
                              ? 13
                              : (tokens.realistic
                                    ? 26
                                    : (tokens.minimal ? 13 : 17)),
                          widget.compact ? 10 : (tokens.minimal ? 12 : 16),
                          widget.compact ? 10 : (tokens.minimal ? 12 : 15),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Text(
                                    note.title.trim().isEmpty
                                        ? 'Без названия'
                                        : note.title,
                                    maxLines: widget.compact
                                        ? 2
                                        : (tokens.minimal ? 1 : 2),
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(
                                          color: ink,
                                          fontFamily: tokens.realistic
                                              ? 'PlayfairDisplay'
                                              : null,
                                          fontWeight: FontWeight.w800,
                                          height: 1.2,
                                          fontSize: widget.compact
                                              ? 13.5
                                              : (tokens.realistic ? 18 : null),
                                        ),
                                  ),
                                ),
                                if (note.pinned &&
                                    !tokens.minimal &&
                                    !tokens.showPins) ...[
                                  const SizedBox(width: 6),
                                  Icon(
                                    Icons.push_pin_rounded,
                                    size: 15,
                                    color: ink.withValues(alpha: 0.55),
                                  ),
                                ],
                              ],
                            ),
                            if (meaning.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              _MeaningTag(
                                label: meaning,
                                ink: ink,
                                compact: widget.compact,
                              ),
                            ],
                            if (tokens.showPreview) ...[
                              const SizedBox(height: 8),
                              if (note.isAudio)
                                _AudioPreview(
                                  note: note,
                                  ink: ink,
                                  compact: widget.compact,
                                )
                              else
                                Text(
                                  note.preview,
                                  maxLines: widget.compact
                                      ? 3
                                      : (tokens.minimal
                                            ? 2
                                            : (tokens.detailed ? 7 : 4)),
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontFamily: note.font.family,
                                    fontSize: widget.compact
                                        ? (note.fontSize * 0.82).clamp(10.5, 13)
                                        : (note.fontSize * 0.92).clamp(
                                            12,
                                            tokens.detailed ? 22 : 18,
                                          ),
                                    height: 1.42,
                                    fontWeight: note.bold
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    fontStyle: note.italic
                                        ? FontStyle.italic
                                        : FontStyle.normal,
                                    color: ink.withValues(
                                      alpha: tokens.realistic ? 0.88 : 0.78,
                                    ),
                                  ),
                                ),
                            ],
                            if (tokens.detailed) ...[
                              const SizedBox(height: 12),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: [
                                  _MiniTag(
                                    label: '${note.wordCount} слов',
                                    ink: ink,
                                  ),
                                  _MiniTag(
                                    label: _shortDate(note.updatedAt),
                                    ink: ink,
                                  ),
                                  if (note.pinned)
                                    _MiniTag(label: 'закреплено', ink: ink),
                                ],
                              ),
                            ],
                            if (!tokens.minimal && !widget.compact)
                              const SizedBox(height: 8),
                            if (!tokens.minimal && !widget.compact)
                              Row(
                                children: [
                                  Container(
                                    width: 7,
                                    height: 7,
                                    decoration: BoxDecoration(
                                      color: ink.withValues(alpha: 0.45),
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    _shortDate(note.updatedAt),
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: ink.withValues(alpha: 0.55),
                                      fontSize: 10,
                                    ),
                                  ),
                                  const Spacer(),
                                ],
                              ),
                          ],
                        ),
                      ),
                      if (tokens.showPins)
                        Positioned(
                          top: 5,
                          left: 0,
                          right: 0,
                          child: Center(child: _PushPin(color: base)),
                        ),
                      if (tokens.realistic)
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: _FoldCorner(color: base, ink: ink),
                        ),
                      if (widget.trashMode)
                        Positioned(
                          right: 10,
                          top: 10,
                          child: _DeleteBubble(onTap: widget.onDelete),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    if (tokens.realistic) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
        child: card,
      );
    }
    if (tokens.glass) {
      return Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: p.dark ? 0.34 : 0.18),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(radius),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
            child: card,
          ),
        ),
      );
    }
    return card;
  }

  static String _shortDate(DateTime d) {
    final now = DateTime.now();
    if (now.year == d.year && now.month == d.month && now.day == d.day) {
      return 'сегодня';
    }
    if (now.subtract(Duration(days: 1)).year == d.year &&
        now.subtract(const Duration(days: 1)).month == d.month &&
        now.subtract(const Duration(days: 1)).day == d.day) {
      return 'вчера';
    }
    return '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}';
  }
}

class _MeaningTag extends StatelessWidget {
  const _MeaningTag({
    required this.label,
    required this.ink,
    required this.compact,
  });

  final String label;
  final Color ink;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 7 : 8,
        vertical: compact ? 2 : 3,
      ),
      decoration: BoxDecoration(
        color: ink.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: ink.withValues(alpha: 0.10)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: ink.withValues(alpha: 0.55),
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: ink.withValues(alpha: 0.78),
                fontSize: compact ? 9 : 9.8,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AudioPreview extends StatelessWidget {
  const _AudioPreview({
    required this.note,
    required this.ink,
    required this.compact,
  });

  final Note note;
  final Color ink;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Container(
          width: compact ? 28 : 34,
          height: compact ? 28 : 34,
          decoration: BoxDecoration(
            color: ink.withValues(alpha: 0.12),
            shape: BoxShape.circle,
          ),
          child: Icon(
            note.hasAudio ? Icons.graphic_eq_rounded : Icons.mic_none_rounded,
            size: compact ? 16 : 19,
            color: ink.withValues(alpha: 0.75),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            note.hasAudio
                ? 'Голосовая заметка · ${note.durationLabel}'
                : 'Нажми, чтобы записать голос',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              color: ink.withValues(alpha: 0.72),
              fontSize: compact ? 10 : 11.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _MiniTag extends StatelessWidget {
  const _MiniTag({required this.label, required this.ink});

  final String label;
  final Color ink;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: ink.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: ink.withValues(alpha: 0.7),
          fontSize: 9.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _DeleteBubble extends StatelessWidget {
  const _DeleteBubble({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFB4544A),
      shape: const CircleBorder(),
      elevation: 4,
      shadowColor: Colors.black45,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: const SizedBox(
          width: 38,
          height: 38,
          child: Icon(
            Icons.delete_outline_rounded,
            size: 20,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}

class _PushPin extends StatelessWidget {
  const _PushPin({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    final pin = Color.lerp(color, const Color(0xFF5B2C2C), 0.45)!;
    return SizedBox(
      width: 22,
      height: 22,
      child: CustomPaint(painter: _PinPainter(pin)),
    );
  }
}

class _PinPainter extends CustomPainter {
  _PinPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2 - 1);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(c.dx + 1.5, c.dy + 5),
        width: 11,
        height: 4,
      ),
      Paint()..color = Colors.black.withValues(alpha: 0.22),
    );
    canvas.drawCircle(c, 7.2, Paint()..color = color);
    canvas.drawCircle(
      Offset(c.dx - 2, c.dy - 2.2),
      2.6,
      Paint()..color = Colors.white.withValues(alpha: 0.55),
    );
    canvas.drawCircle(
      c,
      7.2,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = Colors.black.withValues(alpha: 0.12),
    );
  }

  @override
  bool shouldRepaint(covariant _PinPainter old) => old.color != color;
}

class _FoldCorner extends StatelessWidget {
  const _FoldCorner({required this.color, required this.ink});

  final Color color;
  final Color ink;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 28,
      height: 28,
      child: CustomPaint(painter: _FoldPainter(color, ink)),
    );
  }
}

class _FoldPainter extends CustomPainter {
  _FoldPainter(this.color, this.ink);

  final Color color;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width, 0)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      path,
      Paint()..color = Colors.black.withValues(alpha: 0.10),
    );
    final fold = Path()
      ..moveTo(size.width, 0)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      fold,
      Paint()..color = Color.lerp(color, Colors.white, 0.28)!,
    );
  }

  @override
  bool shouldRepaint(covariant _FoldPainter old) => old.color != color;
}

class _SoftTexturePainter extends CustomPainter {
  _SoftTexturePainter(this.base);

  final Color base;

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
            Colors.white.withValues(alpha: 0.16),
            Colors.transparent,
            Colors.black.withValues(alpha: 0.035),
          ],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(covariant _SoftTexturePainter old) => false;
}

class _PaperGrainPainter extends CustomPainter {
  _PaperGrainPainter(this.base);

  final Color base;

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
            Colors.white.withValues(alpha: 0.20),
            Colors.transparent,
            Colors.black.withValues(alpha: 0.06),
          ],
        ).createShader(rect),
    );
    final rnd = math.Random(base.toARGB32());
    final paint = Paint();
    for (var i = 0; i < 140; i++) {
      paint.color = (i.isEven ? Colors.white : Colors.black).withValues(
        alpha: 0.02 + rnd.nextDouble() * 0.025,
      );
      canvas.drawCircle(
        Offset(rnd.nextDouble() * size.width, rnd.nextDouble() * size.height),
        0.6 + rnd.nextDouble() * 1.2,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _PaperGrainPainter old) => old.base != base;
}
