import 'dart:math' as math;

import 'package:anatomy_prototype/viewer/framing.dart';
import 'package:anatomy_prototype/viewer/viewer_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vector_math/vector_math.dart' as vm;

void main() {
  test('poseFromEyeTarget recovers the orbit pose of the home view', () {
    // Home pose: azimuth 0, polar 0 => eye sits at target + (0, 0, -d).
    final pose = poseFromEyeTarget(
      vm.Vector3(0, .78, .10 - 2.8),
      CameraPose.home.target,
    );
    expect(pose.distance, closeTo(2.8, 1e-6));
    expect(pose.azimuth, closeTo(0, 1e-6));
    expect(pose.polar, closeTo(0, 1e-6));
    expect(pose.target.x, closeTo(0, 1e-6));
  });

  test('poseFromEyeTarget recovers azimuth and polar of a rotated view', () {
    const az = .7, polar = .4, d = 2.0;
    final target = vm.Vector3(1, 2, 3);
    final horizontal = math.cos(polar) * d;
    final eye =
        target +
        vm.Vector3(-math.sin(az), 0, -math.cos(az)) * horizontal +
        vm.Vector3(0, math.sin(polar) * d, 0);
    final pose = poseFromEyeTarget(eye, target);
    expect(pose.distance, closeTo(d, 1e-6));
    expect(pose.azimuth, closeTo(az, 1e-6));
    expect(pose.polar, closeTo(polar, 1e-6));
  });

  test('framePoseFromBounds centres the target and keeps the orbit angles', () {
    final bounds = vm.Aabb3.minMax(vm.Vector3(0, 0, 0), vm.Vector3(.2, .4, .1));
    final current = CameraPose(
      target: vm.Vector3(9, 9, 9),
      distance: 3,
      azimuth: .5,
      polar: -.2,
    );
    final pose = framePoseFromBounds(bounds, current);
    expect(pose.target.x, closeTo(.1, 1e-6));
    expect(pose.target.y, closeTo(.2, 1e-6));
    expect(pose.target.z, closeTo(.05, 1e-6));
    expect(pose.azimuth, closeTo(.5, 1e-6));
    expect(pose.polar, closeTo(-.2, 1e-6));
    // Half diagonal of the box times 2 * margin(1.35).
    final halfDiagonal = vm.Vector3(.2, .4, .1).length / 2;
    expect(pose.distance, closeTo(halfDiagonal * 2 * 1.35, 1e-6));
  });

  test('fitDistance clamps to the camera limits', () {
    expect(fitDistance(.00001, 1.35, .25, 5), .25);
    expect(fitDistance(100, 1.35, .25, 5), 5);
    expect(fitDistance(.5, 1.35, .25, 5), closeTo(1.35, 1e-6));
  });

  test('transformAabb maps corners through a translation', () {
    final box = vm.Aabb3.minMax(vm.Vector3.zero(), vm.Vector3(1, 2, 3));
    final moved = transformAabb(
      vm.Matrix4.translation(vm.Vector3(10, 0, -5)),
      box,
    );
    expect(moved.min.x, closeTo(10, 1e-6));
    expect(moved.min.z, closeTo(-5, 1e-6));
    expect(moved.max.x, closeTo(11, 1e-6));
    expect(moved.max.y, closeTo(2, 1e-6));
    expect(moved.max.z, closeTo(-2, 1e-6));
  });
}
