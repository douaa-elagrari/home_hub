import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';

/// Minimal logger: verbose in debug, silent in release so no personal data
/// ends up in device logs.
class Log {
  const Log._();

  static void d(String message, {String tag = 'HomeHub'}) {
    if (kDebugMode) developer.log(message, name: tag);
  }

  static void e(String message, {Object? error, StackTrace? stack, String tag = 'HomeHub'}) {
    if (kDebugMode) {
      developer.log(message, name: tag, error: error, stackTrace: stack, level: 1000);
    }
  }
}
