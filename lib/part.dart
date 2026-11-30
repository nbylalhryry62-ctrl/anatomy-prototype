class BonePart {
  const BonePart(this.index, this.name, this.fma);
  final int index;
  final String name;
  final String fma;
  factory BonePart.fromJson(Map<String, dynamic> json) => BonePart(
    json['node'] as int,
    json['name'] as String,
    json['fma'] as String,
  );
  bool matches(String query) =>
      '$name $fma'.toLowerCase().contains(query.trim().toLowerCase());
}
