import 'dart:typed_data';

import 'package:http/http.dart' as http;

Future<String> newRecordingPath() async =>
    'kiwi_note_${DateTime.now().microsecondsSinceEpoch}.webm';

Future<Uint8List> readRecording(String path) async {
  final response = await http.get(Uri.parse(path));
  return response.bodyBytes;
}

Future<void> cleanupRecording(String path) async {
  // Blob-URL освобождает браузер после закрытия страницы.
}
