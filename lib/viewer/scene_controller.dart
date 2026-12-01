import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_scene/scene.dart' as fs;
import 'package:vector_math/vector_math.dart' as vm;

import '../part.dart';
import 'framing.dart';
import 'viewer_state.dart';

/// Owns the 3D scene, camera, selection and visibility state so the widget
/// layer only renders and forwards intents.
class SceneController extends ChangeNotifier {
  final fs.Scene scene = fs.Scene();
  final fs.CameraComponent camera = fs.CameraComponent(activateOnMount: true);
  late fs.OrbitCameraController orbit;
  fs.Node? cameraNode;

  final Map<int, fs.Node> nodes = {};
  List<BonePart> parts = [];
  final Set<int> hidden = {};
  Set<int>? _isolateBackup;
  BonePart? selected;
  String? error;
  bool ready = false;

  final Map<fs.MeshPrimitive, fs.Material> originals = {};
  late fs.PhysicallyBasedMaterial highlight;

  Timer? _smoothingReset;

  static const _inputSmoothing = 0.12;
  static const _moveSmoothing = 0.45;
  static const _frameMargin = 1.35;

  bool get isolated => _isolateBackup != null;

  Future<void> load() async {
    try {
      await fs.Scene.initializeStaticResources();
      final raw =
          jsonDecode(await rootBundle.loadString('assets/data/parts.json'))
              as List;
      parts = raw
          .map((e) => BonePart.fromJson(e as Map<String, dynamic>))
          .toList();
      final model = await fs.Node.fromGlbAsset('assets/models/skeleton.glb');
      for (var i = 0; i < raw.length; i++) {
        final node = model.getChildByName(raw[i]['file'] as String);
        if (node == null || node.mesh == null) {
          throw StateError('Missing mesh ${parts[i].fma}');
        }
        nodes[parts[i].index] = node;
        final boneMaterial = fs.PhysicallyBasedMaterial()
          ..baseColorFactor = vm.Vector4(.68, .61, .48, 1)
          ..roughnessFactor = .72
          ..metallicFactor = 0;
        for (final primitive in node.mesh!.primitives) {
          primitive.material = boneMaterial;
        }
      }
      highlight = fs.PhysicallyBasedMaterial()
        ..baseColorFactor = vm.Vector4(.22, .90, .73, 1)
        ..roughnessFactor = .55
        ..metallicFactor = 0;
      scene.add(model);
      resetCamera();
      ready = true;
      notifyListeners();
    } catch (e) {
      error = e.toString();
      notifyListeners();
    }
  }

  void resetCamera() {
    if (cameraNode != null) scene.remove(cameraNode!);
    final home = CameraPose.home;
    orbit = fs.OrbitCameraController(
      target: home.target,
      distance: home.distance,
      azimuth: home.azimuth,
      polar: home.polar,
      minDistance: .25,
      maxDistance: 5,
    );
    cameraNode = fs.Node()
      ..addComponent(camera)
      ..addComponent(orbit);
    scene.add(cameraNode!);
    notifyListeners();
  }

  /// The pose of what is on screen right now, derived from the actual
  /// camera transform and orbit target.
  CameraPose currentPose() {
    final eye = cameraNode!.globalTransform.getTranslation();
    return poseFromEyeTarget(eye, orbit.target);
  }

  /// Eases the camera to [pose], keeping the controller's own input
  /// smoothing for gestures afterwards.
  void moveCameraTo(CameraPose pose) {
    if (cameraNode == null) return;
    final current = currentPose();
    orbit.smoothing = _moveSmoothing;
    // frame() eases target and distance toward goals; a synthetic box of the
    // right size makes the eased distance land exactly on pose.distance.
    final half = pose.distance / (2 * _frameMargin * math.sqrt(3));
    orbit.frame(
      vm.Aabb3.minMax(
        pose.target - vm.Vector3.all(half),
        pose.target + vm.Vector3.all(half),
      ),
      margin: _frameMargin,
    );
    orbit.orbitBy(pose.azimuth - current.azimuth, pose.polar - current.polar);
    _smoothingReset?.cancel();
    _smoothingReset = Timer(const Duration(seconds: 1), () {
      orbit.smoothing = _inputSmoothing;
    });
  }

  /// World-space bounds of one catalogue part, from the position-accessor
  /// extents recorded in the catalogue, transformed by the node's current
  /// world transform.
  vm.Aabb3? worldBounds(int index) {
    final node = nodes[index];
    if (node == null) return null;
    final part = parts.firstWhere((p) => p.index == index);
    return transformAabb(node.globalTransform, part.bounds);
  }

  /// Frames the selected part: centres it and fits it in view, keeping the
  /// user's current orbit angles.
  void frameSelected() {
    final part = selected;
    if (part == null || cameraNode == null) return;
    final bounds = worldBounds(part.index);
    if (bounds == null) return;
    moveCameraTo(
      framePoseFromBounds(
        bounds,
        currentPose(),
        margin: _frameMargin,
        minDistance: orbit.minDistance,
        maxDistance: orbit.maxDistance,
      ),
    );
  }

  void select(BonePart? part) {
    for (final entry in originals.entries) {
      entry.key.material = entry.value;
    }
    originals.clear();
    if (part != null) {
      for (final primitive in nodes[part.index]!.mesh!.primitives) {
        originals[primitive] = primitive.material;
        primitive.material = highlight;
      }
      // While isolated, selecting another part re-isolates to it.
      if (_isolateBackup != null) {
        hidden
          ..clear()
          ..addAll(nodes.keys.where((k) => k != part.index));
        _applyVisibility();
      }
    }
    selected = part;
    notifyListeners();
  }

  /// Tap picking: a tap on the already-selected part frames it; any other
  /// hit selects; a miss clears the selection.
  void pick(Offset point, Size size) {
    final hit = scene.raycast(camera.toCamera().screenPointToRay(point, size));
    if (hit == null) {
      select(null);
      return;
    }
    final entries = nodes.entries.where((e) => identical(e.value, hit.node));
    if (entries.isEmpty) return;
    final part = parts.firstWhere((p) => p.index == entries.first.key);
    if (selected != null && part.index == selected!.index) {
      frameSelected();
    } else {
      select(part);
    }
  }

  void hideSelected() {
    final part = selected;
    if (part == null) return;
    // Hiding the only visible part of an isolation first restores the rest.
    if (isolated) exitIsolate();
    hidden.add(part.index);
    nodes[part.index]!.visible = false;
    select(null);
  }

  void hidePart(BonePart part) {
    hidden.add(part.index);
    nodes[part.index]!.visible = false;
    notifyListeners();
  }

  void showPart(BonePart part) {
    hidden.remove(part.index);
    nodes[part.index]!.visible = true;
    notifyListeners();
  }

  void isolateSelected() {
    final part = selected;
    if (part == null) return;
    _isolateBackup ??= Set.of(hidden);
    hidden
      ..clear()
      ..addAll(nodes.keys.where((k) => k != part.index));
    _applyVisibility();
    notifyListeners();
  }

  void exitIsolate() {
    if (_isolateBackup == null) return;
    hidden
      ..clear()
      ..addAll(_isolateBackup!);
    _isolateBackup = null;
    _applyVisibility();
    notifyListeners();
  }

  void restoreAll() {
    hidden.clear();
    _isolateBackup = null;
    _applyVisibility();
    notifyListeners();
  }

  void _applyVisibility() {
    for (final entry in nodes.entries) {
      entry.value.visible = !hidden.contains(entry.key);
    }
  }

  /// Applies a saved scene: visibility, selection and an eased camera move.
  void applySaved(CameraPose camera, List<int> hiddenIds, int? selectedIndex) {
    _isolateBackup = null;
    hidden
      ..clear()
      ..addAll(hiddenIds.where(nodes.containsKey));
    _applyVisibility();
    if (selectedIndex != null && nodes.containsKey(selectedIndex)) {
      select(parts.firstWhere((p) => p.index == selectedIndex));
    } else {
      select(null);
    }
    moveCameraTo(camera);
  }

  @override
  void dispose() {
    _smoothingReset?.cancel();
    super.dispose();
  }
}
