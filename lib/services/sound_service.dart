import 'dart:convert';
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';

import '../models/models.dart';

/// Звуки напоминаний: встроенные ассеты и пользовательский файл.
class SoundService {
  SoundService._();

  static final SoundService instance = SoundService._();

  final AudioPlayer _player = AudioPlayer();
  String? _current;

  Future<void> stop() async {
    _current = null;
    try {
      await _player.stop();
    } catch (_) {}
  }

  Future<void> playReminder(Reminder reminder) async {
    final loop = reminder.mode == ReminderMode.alarm;
    final volume = loop ? 1.0 : 0.72;
    await _play(
      id: '${reminder.id}:${reminder.soundId}',
      asset: reminder.isCustomSound
          ? null
          : (reminder.sound ?? ReminderSound.all.first).asset,
      customData: reminder.customSoundData,
      loop: loop,
      volume: volume,
    );
  }

  Future<void> preview({
    required String soundId,
    String? customData,
    double volume = 0.8,
  }) async {
    final sound = ReminderSound.byId(soundId);
    await _play(
      id: 'preview:$soundId',
      asset: sound?.asset,
      customData: customData,
      loop: false,
      volume: volume,
    );
  }

  Future<void> _play({
    required String id,
    String? asset,
    String? customData,
    required bool loop,
    required double volume,
  }) async {
    _current = id;
    try {
      await _player.stop();
      await _player.setReleaseMode(
        loop ? ReleaseMode.loop : ReleaseMode.release,
      );
      await _player.setVolume(volume);
      if (customData != null && customData.isNotEmpty) {
        final Uint8List bytes = base64Decode(customData);
        await _player.play(BytesSource(bytes));
        return;
      }
      if (asset != null) {
        await _player.play(AssetSource(asset), volume: volume);
      }
    } catch (_) {
      // Если звук недоступен (например, браузер заблокировал autoplay),
      // напоминание всё равно останется на экране.
    }
  }

  bool get isPlaying => _current != null;
}
