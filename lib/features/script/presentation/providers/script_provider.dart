import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:teleprompt/main.dart';
import 'package:teleprompt/features/script/data/models/script_model.dart';
import 'package:isar/isar.dart';

final scriptListProvider = StateNotifierProvider<ScriptListNotifier, List<ScriptModel>>((ref) {
  final isar = ref.watch(isarServiceProvider).isar;
  return ScriptListNotifier(isar);
});

class ScriptListNotifier extends StateNotifier<List<ScriptModel>> {
  final Isar _isar;

  ScriptListNotifier(this._isar) : super([]) {
    _loadScripts();
  }

  Future<void> _loadScripts() async {
    final scripts = await _isar.scriptModels.where().findAll();
    state = scripts;
  }

  Future<int> addScript(ScriptModel script) async {
    int id = 0;
    await _isar.writeTxn(() async {
      id = await _isar.scriptModels.put(script);
    });
    await _loadScripts();
    return id;
  }

  Future<void> updateScript(ScriptModel script) async {
    await _isar.writeTxn(() async {
      await _isar.scriptModels.put(script);
    });
    await _loadScripts();
  }

  Future<void> deleteScript(int id) async {
    await _isar.writeTxn(() async {
      await _isar.scriptModels.delete(id);
    });
    await _loadScripts();
  }
}
