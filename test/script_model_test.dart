import 'package:flutter_test/flutter_test.dart';
import 'package:teleprompt/features/script/data/models/script_model.dart';

void main() {
  group('ScriptModel Tests', () {
    test('Should initialize with default values', () {
      final script = ScriptModel();
      
      expect(script.title, '');
      expect(script.content, '');
      expect(script.fontSize, 24.0);
      expect(script.scrollSpeed, 50.0);
      expect(script.isMirrored, false);
    });

    test('Should update properties correctly', () {
      final script = ScriptModel()
        ..title = 'Test Title'
        ..content = 'Test Content'
        ..fontSize = 40.0;

      expect(script.title, 'Test Title');
      expect(script.content, 'Test Content');
      expect(script.fontSize, 40.0);
    });

    test('Should handle complex content', () {
      const longText = 'Line 1\nLine 2\nLine 3';
      final script = ScriptModel()..content = longText;
      expect(script.content.split('\n').length, 3);
    });
  });
}
