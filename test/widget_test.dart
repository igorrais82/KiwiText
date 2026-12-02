import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:kiwitext/models/models.dart';
import 'package:kiwitext/widgets/kiwi_logo.dart';

void main() {
  test('Note serializes and restores', () {
    final note = Note(
      id: '1',
      title: 'Тест',
      content: 'Привет, киви',
      color: 0xFFF4B9A7,
      createdAt: DateTime(2026, 1, 2),
      updatedAt: DateTime(2026, 1, 3),
    );
    final restored = Note.fromJson(note.toJson());
    expect(restored.title, 'Тест');
    expect(restored.content, 'Привет, киви');
    expect(restored.color, note.color);
  });

  testWidgets('Kiwi logo renders', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(child: KiwiLogo(height: 80)),
        ),
      ),
    );
    expect(find.byType(CustomPaint), findsWidgets);
  });
}
