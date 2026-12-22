import 'dart:convert';

import 'package:sqflite_common/sqflite.dart' show ConflictAlgorithm;
import 'package:supabase/supabase.dart' as sb;

import '../../core/config/app_config.dart';
import '../../core/errors/app_exception.dart';
import '../../core/security/login_throttle.dart';
import '../../core/security/password_hasher.dart';
import '../../core/security/sanitizer.dart';
import '../../core/security/secure_storage.dart';
import '../../core/utils/ids.dart';
import '../../core/utils/logger.dart';
import '../local/app_database.dart';
import '../models/models.dart';
import '../remote/remote_backend.dart';
import '../sync/sync_engine.dart';
import 'profile_repository.dart';

class SignUpData {
  const SignUpData({
    required this.role,
    required this.username,
    required this.email,
    required this.password,
    this.fullName = '',
    this.phone = '',
    this.city = '',
    this.profession = '',
    this.companyName = '',
    this.vatNumber = '',
    this.description = '',
  });

  final UserRole role;
  final String username;
  final String email;
  final String password;
  final String fullName;
  final String phone;
  final String city;
  final String profession;
  final String companyName;
  final String vatNumber;
  final String description;
}

/// Authentication, offline first:
///
/// * Credentials are verified locally against a bcrypt hash, so sign-in
///   works without network.
/// * When a backend is configured the same credentials open a remote
///   session (Supabase Auth) used by the sync engine; accounts created
///   offline are linked to a remote account at the next online sign-in.
/// * A new device can sign in with a remote-only account: the profile is
///   downloaded and a local hash is created.
/// * Sessions are kept in the keychain with a sliding expiry.
class AuthRepository {
  AuthRepository({
    required AppDatabase db,
    required ProfileRepository profiles,
    required RemoteBackend remote,
    required SecureStore secure,
    required LoginThrottle throttle,
    required SyncEngine sync,
    PasswordHasher hasher = const PasswordHasher(),
  })  : _db = db,
        _profiles = profiles,
        _remote = remote,
        _secure = secure,
        _throttle = throttle,
        _sync = sync,
        _hasher = hasher;

  final AppDatabase _db;
  final ProfileRepository _profiles;
  final RemoteBackend _remote;
  final SecureStore _secure;
  final LoginThrottle _throttle;
  final SyncEngine _sync;
  final PasswordHasher _hasher;
  String? _dummyHash;

  // ------------------------------------------------------------ session

  Future<AppUser?> restoreSession() async {
    final raw = await _secure.read(SecureStore.kSession);
    if (raw == null) return null;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final expires = DateTime.parse(map['expires'] as String);
      if (expires.isBefore(DateTime.now())) {
        await _clearSession();
        return null;
      }
      final user = await _profiles.byId(map['uid'] as String);
      if (user == null) {
        await _clearSession();
        return null;
      }
      await _saveSession(user.id); // sliding expiry
      return user;
    } catch (_) {
      await _clearSession();
      return null;
    }
  }

  Future<void> _saveSession(String userId) => _secure.write(
        SecureStore.kSession,
        jsonEncode({
          'uid': userId,
          'expires': DateTime.now().add(AppConfig.sessionLifetime).toIso8601String(),
        }),
      );

  Future<void> _clearSession() => _secure.delete(SecureStore.kSession);

  /// Remaining lockout for an identifier (UI countdown).
  Duration lockRemaining(String identifier) => _throttle.remainingLock(identifier.trim());

  // ------------------------------------------------------------ sign in

  Future<AppUser> signIn(String rawIdentifier, String password) async {
    final identifier = Sanitizer.singleLine(rawIdentifier, maxLength: 254).toLowerCase();
    if (_throttle.remainingLock(identifier) > Duration.zero) {
      throw const AuthException('errorLocked');
    }

    AppUser? user = await _profiles.byIdentifier(identifier);
    var ok = false;

    if (user != null) {
      final hash = await _passwordHash(user.id);
      ok = hash != null && await _hasher.verify(password, hash);
      // The password may have been changed elsewhere (another device, a
      // reset e-mail): the server is the source of truth for linked accounts.
      if (!ok) ok = await _verifyRemotely(user, password);
    } else if (_remote.isConfigured && identifier.contains('@')) {
      user = await _signInRemoteOnly(identifier, password);
      ok = user != null;
    } else if (_remote.isConfigured) {
      // First sign-in on this device / browser: accounts are found by e-mail.
      throw const AuthException('errorUseEmailFirstTime');
    } else {
      // Burn comparable time so response time does not reveal whether the
      // account exists (user enumeration).
      _dummyHash ??= await _hasher.hash('timing-equaliser');
      await _hasher.verify(password, _dummyHash!);
    }

    if (!ok || user == null) {
      await _throttle.registerFailure(identifier);
      final left = _throttle.attemptsLeft(identifier);
      throw AuthException(_throttle.remainingLock(identifier) > Duration.zero
          ? 'errorLocked'
          : 'errorInvalidCredentials:$left');
    }

    await _throttle.reset(identifier);
    await _saveSession(user.id);
    await _linkRemote(user, password);
    return (await _profiles.byId(user.id)) ?? user;
  }

  /// Checks the password against the backend and, when it is accepted for
  /// this same account, refreshes the local hash.
  Future<bool> _verifyRemotely(AppUser user, String password) async {
    if (!_remote.isConfigured) return false;
    try {
      final uid = await _remote.signIn(user.email, password);
      if (user.authUid != null && uid != user.authUid) {
        await _remote.signOut();
        return false;
      }
      if (user.authUid == null) await _profiles.setAuthUid(user.id, uid);
      await _storeHash(user.id, password);
      return true;
    } catch (e) {
      Log.d('Remote password check failed: $e');
      return false;
    }
  }

  Future<String?> _passwordHash(String userId) async {
    final r = await _db.db.query('credentials', where: 'user_id = ?', whereArgs: [userId], limit: 1);
    return r.isEmpty ? null : r.first['password_hash'] as String;
  }

  Future<void> _storeHash(String userId, String password) async {
    await _db.db.insert('credentials', {
      'user_id': userId,
      'password_hash': await _hasher.hash(password),
      'updated_at': nowIso(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  /// First sign-in on a new device: account exists only on the server.
  Future<AppUser?> _signInRemoteOnly(String email, String password) async {
    final String uid;
    try {
      uid = await _remote.signIn(email, password);
    } on sb.AuthException catch (e) {
      Log.d('Remote sign-in refused: ${e.message}');
      return null; // wrong e-mail or password
    } catch (e) {
      Log.d('Remote sign-in unreachable: $e');
      throw const AppException('errorNetwork');
    }
    final row = await _remote.profileByAuthUid(uid);
    if (row == null) {
      await _remote.signOut();
      throw const AppException('errorProfileMissing');
    }
    final user = AppUser.fromMap(row);
    await _profiles.insertLocal(user, dirty: false);
    await _storeHash(user.id, password);
    await _sync.resetCursors();
    return user;
  }

  /// Opens (or creates) the remote session for a locally verified user.
  Future<void> _linkRemote(AppUser user, String password) async {
    if (!_remote.isConfigured) return;
    try {
      String? uid;
      try {
        uid = await _remote.signIn(user.email, password);
      } on sb.AuthException {
        if (user.authUid == null) uid = await _remote.signUp(user.email, password);
      }
      if (uid != null && uid != user.authUid) await _profiles.setAuthUid(user.id, uid);
      _sync.start();
    } catch (e) {
      Log.d('Remote link postponed: $e'); // offline: retried next sign-in
    }
  }

  // ------------------------------------------------------------ sign up

  Future<AppUser> signUp(SignUpData d) async {
    final email = Sanitizer.email(d.email);
    final username = Sanitizer.singleLine(d.username, maxLength: 30);
    if (await _profiles.emailTaken(email)) throw const AuthException('errorEmailTaken');
    if (await _profiles.usernameTaken(username)) throw const AuthException('errorUsernameTaken');

    String? authUid;
    if (_remote.isConfigured) {
      try {
        authUid = await _remote.signUp(email, d.password);
      } on sb.AuthException catch (e) {
        if ((e.statusCode == '422' || e.statusCode == '400') && e.message.toLowerCase().contains('registered')) {
          throw const AuthException('errorEmailTaken');
        }
        Log.d('Remote sign-up postponed: ${e.message}');
      } catch (e) {
        Log.d('Remote sign-up postponed (offline): $e');
      }
    }

    final user = AppUser(
      id: newId(),
      authUid: authUid,
      role: d.role,
      username: username,
      email: email,
      fullName: Sanitizer.singleLine(d.fullName, maxLength: 80),
      phone: Sanitizer.phone(d.phone),
      city: Sanitizer.singleLine(d.city, maxLength: 60),
      profession: Sanitizer.singleLine(d.profession, maxLength: 60),
      companyName: Sanitizer.singleLine(d.companyName, maxLength: 80),
      vatNumber: Sanitizer.singleLine(d.vatNumber, maxLength: 30),
      description: Sanitizer.text(d.description, maxLength: 600),
    );
    await _profiles.insertLocal(user);
    await _storeHash(user.id, d.password);
    await _saveSession(user.id);
    if (authUid != null) _sync.start();
    return (await _profiles.byId(user.id))!;
  }

  // ------------------------------------------------------------ account

  Future<void> changePassword(AppUser user, String current, String next) async {
    final hash = await _passwordHash(user.id);
    if (hash == null || !await _hasher.verify(current, hash)) {
      throw const AuthException('errorWrongPassword');
    }
    await _storeHash(user.id, next);
    try {
      await _remote.updatePassword(next);
    } catch (e) {
      Log.d('Remote password update failed: $e');
    }
  }

  Future<void> requestPasswordReset(String email) async {
    if (!_remote.isConfigured) throw const AppException('errorResetOffline');
    await _remote.sendPasswordReset(Sanitizer.email(email));
  }

  Future<void> signOut() async {
    _sync.stop();
    await _clearSession();
    await _remote.signOut();
    // Pull cursors are per device; the next account may be allowed to see
    // rows the previous one could not, so it starts with a full pull.
    await _sync.resetCursors();
  }

  /// Soft-deletes the profile and everything the user owns (tombstones are
  /// synced so the data disappears everywhere), then signs out.
  Future<void> deleteAccount(AppUser user, String password) async {
    final hash = await _passwordHash(user.id);
    if (hash == null || !await _hasher.verify(password, hash)) {
      throw const AuthException('errorWrongPassword');
    }
    final now = nowIso();
    await _db.db.transaction((txn) async {
      for (final t in ['services', 'products', 'projects', 'offers', 'documents', 'reviews', 'favorites']) {
        await txn.update(t, {'deleted': 1, 'updated_at': now, 'dirty': 1}, where: 'owner_id = ?', whereArgs: [user.id]);
      }
      await txn.update('profiles', {'deleted': 1, 'updated_at': now, 'dirty': 1}, where: 'id = ?', whereArgs: [user.id]);
      await txn.delete('credentials', where: 'user_id = ?', whereArgs: [user.id]);
    });
    await _sync.syncNow();
    await signOut();
  }
}
