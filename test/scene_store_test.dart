import 'package:anatomy_prototype/scenes/scene_store.dart';
import 'package:anatomy_prototype/viewer/viewer_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vector_math/vector_math.dart' as vm;

CameraPose pose(double d) =>
    CameraPose(target: vm.Vector3.zero(), distance: d, azimuth: 0, polar: 0);

void main() {
  test('add then list returns newest first', () async {
    final store = SceneStore(MemorySceneKv());
    await store.add(name: 'أول', camera: pose(1), hidden: {});
    await Future<void>.delayed(const Duration(milliseconds: 2));
    await store.add(name: 'ثاني', camera: pose(2), hidden: {5, 9}, selected: 5);
    final scenes = await store.list();
    expect(scenes.length, 2);
    expect(scenes.first.name, 'ثاني');
    expect(scenes.first.hidden, [5, 9]);
    expect(scenes.first.selected, 5);
    expect(scenes.first.camera.distance, 2);
  });

  test('delete removes only the named scene', () async {
    final store = SceneStore(MemorySceneKv());
    final a = await store.add(name: 'أ', camera: pose(1), hidden: {});
    final b = await store.add(name: 'ب', camera: pose(1), hidden: {});
    await store.delete(a.id);
    final scenes = await store.list();
    expect(scenes.map((s) => s.id), [b.id]);
  });

  test('corrupt stored JSON reads as empty and recovers on next add', () async {
    final kv = MemorySceneKv()..value = '{not json';
    final store = SceneStore(kv);
    expect(await store.list(), isEmpty);
    await store.add(name: 'جديد', camera: pose(1), hidden: {});
    expect((await store.list()).single.name, 'جديد');
  });

  test('entries with one corrupt sibling still load', () async {
    final kv = MemorySceneKv();
    final store = SceneStore(kv);
    await store.add(name: 'سليم', camera: pose(1), hidden: {});
    kv.value = '[{"id": 9}, ${kv.value!.substring(1)}';
    expect((await store.list()).single.name, 'سليم');
  });

  test('store caps the list at maxScenes', () async {
    final store = SceneStore(MemorySceneKv(), maxScenes: 3);
    for (var i = 0; i < 5; i++) {
      await store.add(name: 'م$i', camera: pose(i.toDouble()), hidden: {});
      await Future<void>.delayed(const Duration(milliseconds: 1));
    }
    final scenes = await store.list();
    expect(scenes.length, 3);
    expect(scenes.first.name, 'م4');
  });
}
