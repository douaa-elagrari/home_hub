import 'dart:convert';

class Project {
  final int? id;
  final String title;
  final String description;
  final String username;
  final List<String>? imagePaths;

  Project({
    this.id,
    required this.title,
    required this.description,
    required this.username,
    this.imagePaths,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'username': username,
      'imagePaths': imagePaths != null ? jsonEncode(imagePaths) : null,
    };
  }

  factory Project.fromMap(Map<String, dynamic> map) {
    return Project(
      id: map['id'],
      title: map['title'],
      description: map['description'],
      username: map['username'],
      imagePaths: map['imagePaths'] != null
          ? List<String>.from(jsonDecode(map['imagePaths']))
          : null,
    );
  }
}
