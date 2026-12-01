import 'package:vector_math/vector_math.dart' as vm;

class BonePart {
  const BonePart(this.index, this.name, this.fma, this.min, this.max);
  final int index;
  final String name;
  final String fma;

  /// Local-space bounding box from the model's position accessors, used to
  /// frame the part without reading GPU geometry.
  final List<double> min;
  final List<double> max;

  vm.Aabb3 get bounds => vm.Aabb3.minMax(
    vm.Vector3(min[0], min[1], min[2]),
    vm.Vector3(max[0], max[1], max[2]),
  );

  factory BonePart.fromJson(Map<String, dynamic> json) => BonePart(
    json['node'] as int,
    json['name'] as String,
    json['fma'] as String,
    (json['min'] as List).cast<num>().map((e) => e.toDouble()).toList(),
    (json['max'] as List).cast<num>().map((e) => e.toDouble()).toList(),
  );
  bool matches(String query) =>
      '$name $fma'.toLowerCase().contains(query.trim().toLowerCase());
}
