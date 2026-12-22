import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:supabase/supabase.dart';

import '../../core/config/app_config.dart';
import '../../core/security/secure_storage.dart';
import '../../core/utils/ids.dart';
import '../../core/utils/logger.dart';
import '../local/schema.dart';
import 'remote_backend.dart';

/// Supabase implementation (Postgres + Auth + Storage).
///
/// Security model: the client only holds the public *anon* key; every table
/// is protected server-side by Row Level Security (see supabase/schema.sql),
/// so a user can only modify rows they own. The auth session (JWT +
/// refresh token) is persisted in the platform keychain.
class SupabaseBackend implements RemoteBackend {
  SupabaseBackend(this._secure);

  final SecureStore _secure;
  late final SupabaseClient _client;
  StreamSubscription<AuthState>? _authSub;
  RealtimeChannel? _channel;
  final _remoteChanges = StreamController<String>.broadcast();

  static const _imageTypes = {'.jpg', '.jpeg', '.png', '.webp', '.heic'};
  static const _maxImageBytes = 8 * 1024 * 1024;

  @override
  Stream<String> get remoteChanges => _remoteChanges.stream;

  /// Live updates: Postgres changes on the synced tables, filtered by Row
  /// Level Security with the user's own token, so nobody is told about rows
  /// they may not read. Each event only triggers a normal pull.
  void _listenRealtime() {
    if (_channel != null) return;
    var channel = _client.channel('hh-sync');
    for (final t in Schema.synced) {
      channel = channel.onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: t.name,
        callback: (payload) => _remoteChanges.add(payload.table),
      );
    }
    _channel = channel..subscribe();
  }

  Future<void> _stopRealtime() async {
    final c = _channel;
    _channel = null;
    if (c != null) await _client.removeChannel(c);
  }

  @override
  bool get isConfigured => true;

  @override
  bool get hasSession => _client.auth.currentSession != null;

  @override
  String? get authUid => _client.auth.currentUser?.id;

  @override
  Future<void> init() async {
    _client = SupabaseClient(
      AppConfig.supabaseUrl,
      AppConfig.supabaseAnonKey,
      authOptions: const AuthClientOptions(authFlowType: AuthFlowType.implicit),
    );
    final saved = await _secure.read(SecureStore.kRemoteSession);
    if (saved != null) {
      try {
        await _client.auth.recoverSession(saved);
      } catch (e) {
        Log.d('Remote session could not be restored: $e');
        await _secure.delete(SecureStore.kRemoteSession);
      }
    }
    _authSub = _client.auth.onAuthStateChange.listen((state) async {
      final s = state.session;
      if (s == null) {
        await _secure.delete(SecureStore.kRemoteSession);
        await _stopRealtime();
      } else {
        await _secure.write(SecureStore.kRemoteSession, jsonEncode(s.toJson()));
        _client.realtime.setAuth(s.accessToken);
        _listenRealtime();
      }
    });
    final restored = _client.auth.currentSession;
    if (restored != null) {
      _client.realtime.setAuth(restored.accessToken);
      _listenRealtime();
    }
  }

  @override
  Future<String?> signUp(String email, String password) async {
    final res = await _client.auth.signUp(email: email, password: password);
    return res.session == null ? null : res.user?.id;
  }

  @override
  Future<String> signIn(String email, String password) async {
    final res = await _client.auth.signInWithPassword(email: email, password: password);
    final id = res.user?.id;
    if (id == null) throw const AuthException('No user');
    return id;
  }

  @override
  Future<void> signOut() async {
    try {
      await _client.auth.signOut();
    } catch (_) {}
    await _secure.delete(SecureStore.kRemoteSession);
  }

  @override
  Future<void> updatePassword(String newPassword) async {
    if (!hasSession) return;
    await _client.auth.updateUser(UserAttributes(password: newPassword));
  }

  @override
  Future<void> sendPasswordReset(String email) =>
      _client.auth.resetPasswordForEmail(email);

  @override
  Future<void> upsert(String table, List<Map<String, Object?>> rows) async {
    if (rows.isEmpty) return;
    await _client.from(table).upsert(rows, onConflict: 'id');
  }

  @override
  Future<void> updateRow(String table, String id, Map<String, Object?> values) async {
    final res = await _client.from(table).update(values).eq('id', id).select('id');
    if (res.isEmpty) throw StateError('update of $table/$id rejected');
  }

  @override
  Future<List<Map<String, Object?>>> pullSince(String table, String? since, {int pageSize = 500}) async {
    final out = <Map<String, Object?>>[];
    var from = 0;
    while (true) {
      var q = _client.from(table).select();
      if (since != null) q = q.gt('synced_at', since);
      final page = await q.order('synced_at').range(from, from + pageSize - 1);
      out.addAll(page.map((e) => Map<String, Object?>.from(e)));
      if (page.length < pageSize) break;
      from += pageSize;
    }
    return out;
  }

  @override
  Future<Map<String, Object?>?> profileByAuthUid(String uid) async {
    final r = await _client.from('profiles').select().eq('auth_uid', uid).limit(1);
    return r.isEmpty ? null : Map<String, Object?>.from(r.first);
  }

  @override
  Future<String> uploadFile(String localPath, String folder) async {
    final file = File(localPath);
    final ext = p.extension(localPath).toLowerCase();
    if (!_imageTypes.contains(ext)) throw ArgumentError('Unsupported file type');
    if (await file.length() > _maxImageBytes) throw ArgumentError('File too large');
    final path = '$folder/${newId()}$ext';
    final bucket = _client.storage.from(AppConfig.storageBucket);
    await bucket.upload(path, file, fileOptions: const FileOptions(upsert: false));
    return bucket.getPublicUrl(path);
  }

  @override
  Future<String> uploadBytes(Uint8List bytes, String extension, String folder) async {
    final ext = extension.toLowerCase();
    if (!_imageTypes.contains(ext)) throw ArgumentError('Unsupported file type');
    if (bytes.length > _maxImageBytes) throw ArgumentError('File too large');
    final path = '$folder/${newId()}$ext';
    final bucket = _client.storage.from(AppConfig.storageBucket);
    await bucket.uploadBinary(path, bytes,
        fileOptions: FileOptions(upsert: false, contentType: ext == '.jpg' ? 'image/jpeg' : 'image/${ext.substring(1)}'));
    return bucket.getPublicUrl(path);
  }

  Future<void> dispose() async {
    await _authSub?.cancel();
    await _stopRealtime();
    await _remoteChanges.close();
  }
}
