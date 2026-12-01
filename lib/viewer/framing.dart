import 'dart:math' as math;

import 'package:vector_math/vector_math.dart' as vm;

import 'viewer_state.dart';

/// Pure camera-framing math for the viewer, kept free of Flutter and
/// flutter_scene types so it is fully unit-testable.

/// Derives the orbit pose (target, distance, azimuth, polar) from a camera
/// eye position and its orbit target. Mirrors the eye construction of the
/// orbit controller: eye - target = (-sin(azimuth) * cos(polar) * d,
/// sin(polar) * d, -cos(azimuth) * cos(polar) * d).
CameraPose poseFromEyeTarget(vm.Vector3 eye, vm.Vector3 target) {
  final delta = eye - target;
  final distance = math.max(delta.length, 1e-6);
  final polar = math.asin((delta.y / distance).clamp(-1.0, 1.0));
  final azimuth = math.atan2(-delta.x, -delta.z);
  return CameraPose(
    target: target.clone(),
    distance: distance,
    azimuth: azimuth,
    polar: polar,
  );
}

/// The distance that fits a bounding sphere of [halfDiagonal] with [margin]
/// padding, clamped to the controller limits.
double fitDistance(
  double halfDiagonal,
  double margin,
  double minDistance,
  double maxDistance,
) {
  final raw = math.max(halfDiagonal, 1e-4) * 2 * margin;
  return raw.clamp(minDistance, maxDistance);
}

/// The pose that frames [bounds]: target moves to the bounds centre and the
/// distance fits its bounding sphere, while azimuth and polar stay as the
/// user left them so the view never jumps to a new angle.
CameraPose framePoseFromBounds(
  vm.Aabb3 bounds,
  CameraPose current, {
  double margin = 1.35,
  double minDistance = 0.25,
  double maxDistance = 5.0,
}) {
  final halfDiagonal = (bounds.max - bounds.min).length * 0.5;
  return CameraPose(
    target: bounds.center,
    distance: fitDistance(halfDiagonal, margin, minDistance, maxDistance),
    azimuth: current.azimuth,
    polar: current.polar,
  );
}

/// Transforms an axis-aligned box by [matrix] into a new tight axis-aligned
/// box, via its eight corners.
vm.Aabb3 transformAabb(vm.Matrix4 matrix, vm.Aabb3 box) {
  final min = box.min;
  final max = box.max;
  vm.Aabb3? result;
  for (final x in [min.x, max.x]) {
    for (final y in [min.y, max.y]) {
      for (final z in [min.z, max.z]) {
        final corner = matrix.transform3(vm.Vector3(x, y, z));
        if (result == null) {
          result = vm.Aabb3.minMax(corner.clone(), corner.clone());
        } else {
          result.hullPoint(corner);
        }
      }
    }
  }
  return result!;
}
