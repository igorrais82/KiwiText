import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:audioplayers/audioplayers.dart';
import 'package:material_ui/material_ui.dart';

class AudioNotePlayer extends StatefulWidget {
  const AudioNotePlayer({
    super.key,
    required this.data,
    required this.durationMs,
    required this.accent,
    required this.ink,
  });

  final String data;
  final int durationMs;
  final Color accent;
  final Color ink;

  @override
  State<AudioNotePlayer> createState() => _AudioNotePlayerState();
}

class _AudioNotePlayerState extends State<AudioNotePlayer> {
  final AudioPlayer _player = AudioPlayer();
  StreamSubscription<Duration>? _positionSub;
  StreamSubscription<Duration>? _durationSub;
  StreamSubscription<void>? _completeSub;
  Duration _position = Duration.zero;
  late Duration _duration = Duration(milliseconds: widget.durationMs);
  bool _playing = false;

  @override
  void initState() {
    super.initState();
    _positionSub = _player.onPositionChanged.listen((value) {
      if (mounted) setState(() => _position = value);
    });
    _durationSub = _player.onDurationChanged.listen((value) {
      if (mounted && value.inMilliseconds > 0) {
        setState(() => _duration = value);
      }
    });
    _completeSub = _player.onPlayerComplete.listen((_) {
      if (!mounted) return;
      setState(() {
        _playing = false;
        _position = Duration.zero;
      });
    });
  }

  @override
  void dispose() {
    _positionSub?.cancel();
    _durationSub?.cancel();
    _completeSub?.cancel();
    _player.dispose();
    super.dispose();
  }

  Future<void> _toggle() async {
    try {
      if (_playing) {
        await _player.pause();
        if (mounted) setState(() => _playing = false);
        return;
      }
      if (_position >= _duration && _duration > Duration.zero) {
        _position = Duration.zero;
      }
      await _player.play(BytesSource(base64Decode(widget.data)));
      if (mounted) setState(() => _playing = true);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Не удалось воспроизвести запись')),
      );
    }
  }

  String _time(Duration value) {
    final total = value.inSeconds;
    final m = total ~/ 60;
    final s = total % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final max = math.max(1, _duration.inMilliseconds);
    final value = _position.inMilliseconds.clamp(0, max).toDouble();
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 14, 10),
      decoration: BoxDecoration(
        color: widget.ink.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: widget.ink.withValues(alpha: 0.10)),
      ),
      child: Row(
        children: [
          Material(
            color: widget.accent,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: _toggle,
              child: SizedBox(
                width: 42,
                height: 42,
                child: Icon(
                  _playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  color: const Color(0xFF17200F),
                  size: 26,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 3,
                    thumbShape: const RoundSliderThumbShape(
                      enabledThumbRadius: 6,
                    ),
                    overlayShape: const RoundSliderOverlayShape(
                      overlayRadius: 13,
                    ),
                  ),
                  child: Slider(
                    value: value,
                    max: max.toDouble(),
                    activeColor: widget.accent,
                    inactiveColor: widget.ink.withValues(alpha: 0.16),
                    onChanged: (next) {
                      setState(
                        () => _position = Duration(milliseconds: next.round()),
                      );
                    },
                    onChangeEnd: (next) {
                      _player.seek(Duration(milliseconds: next.round()));
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Row(
                    children: [
                      Text(
                        _time(_position),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: widget.ink.withValues(alpha: 0.62),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        _time(_duration),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: widget.ink.withValues(alpha: 0.62),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
