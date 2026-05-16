import 'package:isar/isar.dart';

part 'script_model.g.dart';

@collection
class ScriptModel {
  Id id = Isar.autoIncrement;

  @Index(type: IndexType.value)
  String title = '';

  String content = '';

  DateTime createdAt = DateTime.now();

  DateTime updatedAt = DateTime.now();

  // Settings
  double fontSize = 24.0;
  double scrollSpeed = 50.0; // px/sec or index based
  bool isMirrored = false;
  
  // Customization
  String? fontColor;
  String? backgroundColor;
  double overlayOpacity = 0.85;
}
