import 'package:anatomy_prototype/scenes/saved_scene.dart';
import 'package:anatomy_prototype/viewer/viewer_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vector_math/vector_math.dart' as vm;

void main() {
  test('saved scene JSON round-trips every field', () {
    final scene = SavedScene(
      id: '1-0',
      name: 'مشهد الكتف',
      createdAt: 1733000000000,
      camera: CameraPose(
        target: vm.Vector3(.1, .8, -.05),
        distance: 1.9,
        azimuth: .3,
        polar: -.1,
      ),
      hidden: const [3, 17, 40],
      selected: 12,
    );
    final restored = SavedScene.tryFromJson(scene.toJson())!;
    expect(restored.id, scene.id);
    expect(restored.name, scene.name);
    expect(restored.createdAt, scene.createdAt);
    expect(restored.hidden, [3, 17, 40]);
    expect(restored.selected, 12);
    expect(restored.camera.distance, closeTo(1.9, 1e-6));
    expect(restored.camera.azimuth, closeTo(.3, 1e-6));
    expect(restored.camera.target.y, closeTo(.8, 1e-6));
  });

  test('null selection round-trips as null', () {
    final scene = SavedScene(
      id: '2-0',
      name: 'عام',
      createdAt: 1,
      camera: CameraPose.home,
      hidden: const [],
    );
    expect(SavedScene.tryFromJson(scene.toJson())!.selected, isNull);
  });

  test('malformed entries return null instead of throwing', () {
    expect(SavedScene.tryFromJson(null), isNull);
    expect(SavedScene.tryFromJson('junk'), isNull);
    expect(SavedScene.tryFromJson({'id': 4}), isNull);
    expect(SavedScene.tryFromJson({'id': 'x'}), isNull);
  });
}
