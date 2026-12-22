import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart' as native;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Phones use the platform plugin; desktops use the bundled FFI library.
DatabaseFactory platformDatabaseFactory() {
  if (Platform.isMacOS || Platform.isWindows || Platform.isLinux) {
    sqfliteFfiInit();
    return databaseFactoryFfi;
  }
  return native.databaseFactory;
}

Future<String> platformDatabasePath(DatabaseFactory factory, String fileName) async =>
    p.join(await factory.getDatabasesPath(), fileName);
