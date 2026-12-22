import 'dart:convert';

import 'entity.dart';

/// A portfolio project of a professional.
class Project extends Entity {
  const Project({
    required this.id,
    required this.ownerId,
    required this.title,
    this.description = '',
    this.location = '',
    this.surface = '',
    this.images = const [],
  });

  @override
  final String id;
  final String ownerId;
  final String title;
  final String description;
  final String location;
  final String surface;
  final List<String> images;

  String? get cover => images.isEmpty ? null : images.first;

  factory Project.fromMap(Map<String, Object?> m) {
    List<String> imgs = const [];
    final raw = m['images'];
    if (raw is String && raw.isNotEmpty) {
      try {
        imgs = List<String>.from(jsonDecode(raw) as List);
      } catch (_) {}
    }
    return Project(
      id: str(m['id']),
      ownerId: str(m['owner_id']),
      title: str(m['title']),
      description: str(m['description']),
      location: str(m['location']),
      surface: str(m['surface']),
      images: imgs,
    );
  }

  @override
  Map<String, Object?> toMap() => {
        'id': id,
        'owner_id': ownerId,
        'title': title,
        'description': description,
        'location': location,
        'surface': surface,
        'images': jsonEncode(images),
      };
}
