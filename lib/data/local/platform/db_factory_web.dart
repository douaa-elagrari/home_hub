import 'package:sqflite_common/sqlite_api.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

/// Browsers: SQLite compiled to WebAssembly, persisted in IndexedDB.
DatabaseFactory platformDatabaseFactory() => databaseFactoryFfiWeb;

Future<String> platformDatabasePath(DatabaseFactory factory, String fileName) async => fileName;
