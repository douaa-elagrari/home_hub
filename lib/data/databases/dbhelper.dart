import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'database_config.dart';

class DBHelper {
  static Database? _database;

  // Updated DB version including documentation table
  static const int currentVersion = 8;

  // ------------------- Get Database -------------------
  static Future<Database> getDatabase() async {
    if (_database != null) return _database!;

    _database = await openDatabase(
      join(await getDatabasesPath(), DatabaseConfig.databaseName),
      version: currentVersion,
      onCreate: (db, version) async {
        await _createAllTables(db);
        print('✅ Database created with all tables (version $version)');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        print('🔄 Upgrading database from $oldVersion to $newVersion');
        await _migrateDatabase(db, oldVersion, newVersion);
      },
    );

    return _database!;
  }

  // ------------------- Create all tables -------------------
  static Future<void> _createAllTables(Database db) async {
    await db.execute(DatabaseConfig.createUsersTable);
    await db.execute(DatabaseConfig.createProductsTable);
    await db.execute(DatabaseConfig.createAgencyTable);
    await db.execute(DatabaseConfig.createFreelancerTable);
    await db.execute(DatabaseConfig.createServicesTable);
    await db.execute(DatabaseConfig.createProjectsTable);
    await db.execute(DatabaseConfig.createOffersTable);
    await db.execute(
      DatabaseConfig.createDocumentationTable,
    ); // <-- Documentation table
  }

  // ------------------- Database migration -------------------
  static Future<void> _migrateDatabase(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    for (int version = oldVersion + 1; version <= newVersion; version++) {
      await _applyMigration(db, version);
    }
  }

  static Future<void> _applyMigration(Database db, int targetVersion) async {
    switch (targetVersion) {
      case 7:
        await _ensureTableExists(
          db,
          'offers',
          DatabaseConfig.createOffersTable,
        );
        break;
      case 8:
        await _ensureTableExists(
          db,
          'documentation',
          DatabaseConfig.createDocumentationTable,
        );
        break;
      default:
        print('No migration needed for version $targetVersion');
    }
  }

  // ------------------- Table helpers -------------------
  static Future<void> _ensureTableExists(
    Database db,
    String tableName,
    String createSQL,
  ) async {
    final tables = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type='table' AND name='$tableName'",
    );
    if (tables.isEmpty) {
      await db.execute(createSQL);
      print('✅ $tableName table created');
    }
  }

  // ------------------- Projects methods -------------------
  static Future<int> insertProject(Map<String, dynamic> project) async {
    final db = await getDatabase();
    if (project['imagePaths'] is List) {
      project['imagePaths'] = project['imagePaths'].toString();
    }
    return await db.insert(
      'projects',
      project,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  static Future<List<Map<String, dynamic>>> getProjects() async {
    final db = await getDatabase();
    return await db.query('projects', orderBy: 'id DESC');
  }

  // ------------------- Offers methods -------------------
  static Future<int> insertOffer(Map<String, dynamic> offer) async {
    final db = await getDatabase();

    if (offer['expiryDate'] is DateTime) {
      offer['expiryDate'] = (offer['expiryDate'] as DateTime).toIso8601String();
    }

    await deleteExpiredOffers();

    return await db.insert(
      'offers',
      offer,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  static Future<List<Map<String, dynamic>>> getOffers() async {
    final db = await getDatabase();
    final now = DateTime.now().toIso8601String();
    await deleteExpiredOffers();

    return await db.query(
      'offers',
      where: 'expiryDate IS NULL OR expiryDate > ?',
      whereArgs: [now],
      orderBy: 'id DESC',
    );
  }

  static Future<int> deleteExpiredOffers() async {
    final db = await getDatabase();
    final now = DateTime.now().toIso8601String();

    return await db.delete(
      'offers',
      where: 'expiryDate IS NOT NULL AND expiryDate <= ?',
      whereArgs: [now],
    );
  }

  // ------------------- Documentation methods -------------------
  static Future<int> insertDocumentation(Map<String, dynamic> doc) async {
    final db = await getDatabase();
    return await db.insert(
      'documentation',
      doc,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  static Future<List<Map<String, dynamic>>> getDocumentationForUser(
    String username,
  ) async {
    final db = await getDatabase();
    return await db.query(
      'documentation',
      where: 'username = ?',
      whereArgs: [username],
      orderBy: 'id DESC',
    );
  }
}
