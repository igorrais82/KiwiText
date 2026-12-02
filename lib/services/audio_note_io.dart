import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

Future<String> newRecordingPath() async {
  final dir = await getTemporaryDirectory();
  return '${dir.path}${Platform.pathSeparator}kiwi_note_'
      '${DateTime.now().microsecondsSinceEpoch}.m4a';
}

Future<Uint8List> readRecording(String path) => File(path).readAsBytes();

Future<void> cleanupRecording(String path) async {
  try {
    final file = File(path);
    if (await file.exists()) await file.delete();
  } catch (_) {
    // Временный файл уберёт система.
  }
}
