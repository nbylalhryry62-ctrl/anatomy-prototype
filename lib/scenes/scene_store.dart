import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../viewer/viewer_state.dart';
import 'saved_scene.dart';

/// Minimal key-value backend so the store is testable without plugins.
abstract class SceneKv {
  Future<String?> read();
  Future<void> write(String value);
}

/// shared_preferences-backed storage: on-device only, no account, no sync.
class SharedPrefsSceneKv implements SceneKv {
  static const key = 'anatomy.saved_scenes.v1';

  @override
  Future<String?> read() async =>
      (await SharedPreferences.getInstance()).getString(key);

  @override
  Future<void> write(String value) async =>
      (await SharedPreferences.getInstance()).setString(key, value);
}

/// In-memory backend for tests.
class MemorySceneKv implements SceneKv {
  String? value;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> write(String v) async => value = v;
}

/// Loads and saves the user's named scenes locally.
class SceneStore {
  SceneStore(this._kv, {this.maxScenes = 50});

  final SceneKv _kv;
  final int maxScenes;
  var _counter = 0;

  /// All saved scenes, newest first. Malformed entries are skipped.
  Future<List<SavedScene>> list() async {
    final raw = await _kv.read();
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw) as List;
      final scenes = decoded
          .map(SavedScene.tryFromJson)
          .whereType<SavedScene>()
          .toList();
      scenes.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return scenes;
    } catch (_) {
      return [];
    }
  }

  Future<SavedScene> add({
    required String name,
    required CameraPose camera,
    required Set<int> hidden,
    int? selected,
  }) async {
    final scenes = await list();
    final now = DateTime.now().millisecondsSinceEpoch;
    final scene = SavedScene(
      id: '$now-${_counter++}',
      name: name.trim().isEmpty ? 'مشهد' : name.trim(),
      createdAt: now,
      camera: camera,
      hidden: hidden.toList()..sort(),
      selected: selected,
    );
    scenes.insert(0, scene);
    if (scenes.length > maxScenes) scenes.removeRange(maxScenes, scenes.length);
    await _kv.write(jsonEncode(scenes.map((s) => s.toJson()).toList()));
    return scene;
  }

  Future<void> delete(String id) async {
    final scenes = await list();
    scenes.removeWhere((s) => s.id == id);
    await _kv.write(jsonEncode(scenes.map((s) => s.toJson()).toList()));
  }
}
