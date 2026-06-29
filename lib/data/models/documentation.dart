// lib/data/models/documentation.dart
class Documentation {
  final int? id;
  final String title;
  final String username;
  final String? image; // optional image path
  final String googleDriveLink;

  Documentation({
    this.id,
    required this.title,
    required this.username,
    this.image,
    required this.googleDriveLink,
  });

  // Convert a Documentation object into a Map
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'username': username,
      'image': image,
      'googleDriveLink': googleDriveLink,
    };
  }

  // Create a Documentation object from a Map
  factory Documentation.fromMap(Map<String, dynamic> map) {
    return Documentation(
      id: map['id'] as int?,
      title: map['title'] as String,
      username: map['username'] as String,
      image: map['image'] as String?,
      googleDriveLink: map['googleDriveLink'] as String,
    );
  }
}
