// lib/data/repositories/documentation_repository.dart
import 'package:homehub/data/databases/dbhelper.dart';
import 'package:homehub/data/models/documentation.dart';

class DocumentationRepository {
  // Insert a documentation
  Future<int> addDocumentation(Documentation doc) async {
    return await DBHelper.insertDocumentation(doc.toMap());
  }

  // Get all documentation for a user
  Future<List<Documentation>> getDocumentationForUser(String username) async {
    final maps = await DBHelper.getDocumentationForUser(username);
    return maps.map((map) => Documentation.fromMap(map)).toList();
  }
}
