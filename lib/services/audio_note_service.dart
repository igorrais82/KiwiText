import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:record/record.dart';

import 'audio_note_web.dart'
    if (dart.library.io) 'audio_note_io.dart'
    as platform;

class AudioRecording {
  const AudioRecording(this.bytes, this.durationMs);

  final Uint8List bytes;
  final int durationMs;

  int get size => bytes.length;
}

/// Запись голосовых заметок. Работает на Android, в браузере и в Windows-обёртке.
class AudioNoteService {
  AudioNoteService._();

  static final AudioNoteService instance = AudioNoteService._();

  final AudioRecorder _recorder = AudioRecorder();
  bool _recording = false;
  DateTime? _startedAt;

  bool get isRecording => _recording;

  Duration get elapsed => _startedAt == null
      ? Duration.zero
      : DateTime.now().difference(_startedAt!);

  Future<String?> start() async {
    if (_recording) return null;
    try {
      final allowed = await _recorder.hasPermission();
      if (!allowed) {
        return 'Нужен доступ к микрофону. Разреши его в настройках устройства.';
      }
      final path = await platform.newRecordingPath();
      final config = kIsWeb
          ? const RecordConfig(
              encoder: AudioEncoder.opus,
              bitRate: 64000,
              sampleRate: 44100,
              numChannels: 1,
            )
          : const RecordConfig(
              encoder: AudioEncoder.aacLc,
              bitRate: 64000,
              sampleRate: 44100,
              numChannels: 1,
            );
      await _recorder.start(config, path: path);
      _recording = true;
      _startedAt = DateTime.now();
      return null;
    } catch (_) {
      _recording = false;
      _startedAt = null;
      return 'Не удалось начать запись. Проверь микрофон и разрешения.';
    }
  }

  Future<AudioRecording?> stop() async {
    if (!_recording) return null;
    final duration = elapsed.inMilliseconds;
    _recording = false;
    try {
      final path = await _recorder.stop();
      _startedAt = null;
      if (path == null || path.isEmpty) return null;
      final bytes = await platform.readRecording(path);
      await platform.cleanupRecording(path);
      if (bytes.isEmpty) return null;
      return AudioRecording(bytes, duration);
    } catch (_) {
      _startedAt = null;
      return null;
    }
  }

  Future<void> cancel() async {
    if (!_recording) return;
    _recording = false;
    _startedAt = null;
    try {
      final path = await _recorder.stop();
      if (path != null && path.isNotEmpty) {
        await platform.cleanupRecording(path);
      }
    } catch (_) {
      // Ничего страшного: запись просто не сохранится.
    }
  }

  Future<void> dispose() async {
    await cancel();
    await _recorder.dispose();
  }
}
