import 'package:vector_math/vector_math.dart' as vm;

/// A plain-data snapshot of the orbit camera: everything needed to
/// reproduce the current view or to save it in a scene.
class CameraPose {
  const CameraPose({
    required this.target,
    required this.distance,
    required this.azimuth,
    required this.polar,
  });

  final vm.Vector3 target;
  final double distance;
  final double azimuth;
  final double polar;

  /// The home view used on load and by the reset control.
  static CameraPose get home => CameraPose(
    target: vm.Vector3(0, .78, .10),
    distance: 2.8,
    azimuth: 0,
    polar: 0,
  );

  Map<String, dynamic> toJson() => {
    't': [target.x, target.y, target.z],
    'd': distance,
    'a': azimuth,
    'p': polar,
  };

  factory CameraPose.fromJson(Map<String, dynamic> json) {
    final t = (json['t'] as List).cast<num>();
    return CameraPose(
      target: vm.Vector3(t[0].toDouble(), t[1].toDouble(), t[2].toDouble()),
      distance: (json['d'] as num).toDouble(),
      azimuth: (json['a'] as num).toDouble(),
      polar: (json['p'] as num).toDouble(),
    );
  }
}
