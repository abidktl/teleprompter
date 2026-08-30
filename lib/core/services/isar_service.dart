import 'package:isar/isar.dart';
import 'package:path_provider/path_provider.dart';
import '../../features/script/data/models/script_model.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

class IsarService {
  late Isar isar;

  Future<void> init() async {
    String directory = '';
    if (!kIsWeb) {
      final dir = await getApplicationDocumentsDirectory();
      directory = dir.path;
    }
    
    isar = await Isar.open(
      [ScriptModelSchema],
      directory: directory,
      name: 'teleprompt_db',
    );
  }

  // Generic CRUD helpers if needed
}
