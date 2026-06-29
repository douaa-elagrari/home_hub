import 'package:homehub/data/models/project.dart';
import 'package:homehub/data/databases/dbHelper.dart';
import 'package:sqflite/sqflite.dart';

class ProjectRepository {
  Future<void> addProject(Project project) async {
    final db = await DBHelper.getDatabase();
    await db.insert(
      'projects',
      project.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Project>> getProjectsForUser(String username) async {
    final db = await DBHelper.getDatabase();
    final result = await db.query(
      'projects',
      where: 'username = ?',
      whereArgs: [username],
    );

    return result.map((e) => Project.fromMap(e)).toList();
  }
}
