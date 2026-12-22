import 'package:bcrypt/bcrypt.dart';
import 'package:flutter/foundation.dart';

/// bcrypt hashing executed in a background isolate so the UI never freezes.
class PasswordHasher {
  const PasswordHasher({this.logRounds = 10});

  final int logRounds;

  Future<String> hash(String password) =>
      compute(_hash, [password, logRounds]);

  Future<bool> verify(String password, String hash) =>
      compute(_verify, [password, hash]);

  static String _hash(List<Object> args) =>
      BCrypt.hashpw(args[0] as String, BCrypt.gensalt(logRounds: args[1] as int));

  static bool _verify(List<String> args) {
    try {
      return BCrypt.checkpw(args[0], args[1]);
    } catch (_) {
      return false;
    }
  }
}
