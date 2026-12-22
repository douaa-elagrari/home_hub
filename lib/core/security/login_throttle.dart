import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Brute-force protection that survives app restarts.
///
/// After [maxAttempts] failures for the same identifier the account is
/// locked; each further lockout doubles the wait (30s, 60s, 120s ... max 15m).
/// Identifiers are stored hashed so the prefs file leaks no e-mails.
class LoginThrottle {
  LoginThrottle(this._prefs);

  final SharedPreferences _prefs;
  static const maxAttempts = 5;
  static const _base = Duration(seconds: 30);
  static const _max = Duration(minutes: 15);

  String _key(String identifier) =>
      'hh.throttle.${sha256.convert(utf8.encode(identifier.toLowerCase())).toString().substring(0, 24)}';

  Map<String, dynamic> _read(String id) {
    final raw = _prefs.getString(_key(id));
    if (raw == null) return {'fails': 0, 'locks': 0, 'until': 0};
    return jsonDecode(raw) as Map<String, dynamic>;
  }

  /// Remaining lock time, or [Duration.zero] when sign-in is allowed.
  Duration remainingLock(String identifier) {
    final until = (_read(identifier)['until'] as num).toInt();
    final left = until - DateTime.now().millisecondsSinceEpoch;
    return left > 0 ? Duration(milliseconds: left) : Duration.zero;
  }

  int attemptsLeft(String identifier) =>
      maxAttempts - (_read(identifier)['fails'] as num).toInt();

  Future<void> registerFailure(String identifier) async {
    final s = _read(identifier);
    var fails = (s['fails'] as num).toInt() + 1;
    var locks = (s['locks'] as num).toInt();
    var until = (s['until'] as num).toInt();
    if (fails >= maxAttempts) {
      final wait = _base * (1 << locks.clamp(0, 5));
      until = DateTime.now()
          .add(wait > _max ? _max : wait)
          .millisecondsSinceEpoch;
      locks++;
      fails = 0;
    }
    await _prefs.setString(
        _key(identifier), jsonEncode({'fails': fails, 'locks': locks, 'until': until}));
  }

  Future<void> reset(String identifier) => _prefs.remove(_key(identifier));
}
