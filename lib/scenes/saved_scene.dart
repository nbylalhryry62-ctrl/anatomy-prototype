import '../viewer/viewer_state.dart';

/// A saved viewer scene: camera pose, hidden parts and the selected part,
/// stored locally as JSON. Our own format, written for this app.
class SavedScene {
  const SavedScene({
    required this.id,
    required this.name,
    required this.createdAt,
    required this.camera,
    required this.hidden,
    this.selected,
  });

  final String id;
  final String name;

  /// Milliseconds since epoch.
  final int createdAt;
  final CameraPose camera;
  final List<int> hidden;
  final int? selected;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'createdAt': createdAt,
    'camera': camera.toJson(),
    'hidden': hidden,
    'selected': selected,
  };

  /// Parses one entry, or returns null when the entry is malformed so a
  /// single corrupt scene never loses the rest.
  static SavedScene? tryFromJson(Object? raw) {
    try {
      final json = raw as Map<String, dynamic>;
      return SavedScene(
        id: json['id'] as String,
        name: json['name'] as String,
        createdAt: json['createdAt'] as int,
        camera: CameraPose.fromJson(json['camera'] as Map<String, dynamic>),
        hidden: (json['hidden'] as List)
            .cast<num>()
            .map((e) => e.toInt())
            .toList(),
        selected: (json['selected'] as num?)?.toInt(),
      );
    } catch (_) {
      return null;
    }
  }
}
