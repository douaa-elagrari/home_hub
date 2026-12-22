import 'dart:typed_data';

/// Abstraction over the external backend. The rest of the app depends only
/// on this interface, so Supabase could be swapped for Firebase or a custom
/// REST API by writing another implementation.
abstract class RemoteBackend {
  /// True when the backend is configured (URL + key provided at build time).
  bool get isConfigured;

  /// True when configured AND an authenticated remote session exists.
  bool get hasSession;

  String? get authUid;

  Future<void> init();

  /// Creates the remote account. Returns the remote auth uid, or null if the
  /// account requires e-mail confirmation first.
  Future<String?> signUp(String email, String password);

  /// Returns the remote auth uid, throws on invalid credentials.
  Future<String> signIn(String email, String password);

  Future<void> signOut();

  Future<void> updatePassword(String newPassword);

  Future<void> sendPasswordReset(String email);

  Future<void> upsert(String table, List<Map<String, Object?>> rows);

  /// Updates an existing row the current user does not own (e.g. a provider
  /// changing an order's status). Throws when the server rejects it.
  Future<void> updateRow(String table, String id, Map<String, Object?> values);

  /// Rows whose server-side `synced_at` is after [since] (null = everything),
  /// ordered by `synced_at`.
  Future<List<Map<String, Object?>>> pullSince(String table, String? since, {int pageSize});

  Future<Map<String, Object?>?> profileByAuthUid(String uid);

  /// Uploads a local file and returns its public https URL.
  Future<String> uploadFile(String localPath, String folder);

  /// Uploads in-memory bytes (browsers have no file system) and returns the
  /// public https URL. [extension] includes the dot, e.g. `.png`.
  Future<String> uploadBytes(Uint8List bytes, String extension, String folder);

  /// Emits a table name whenever the server reports a change the current
  /// user may see (live updates across devices and the website).
  Stream<String> get remoteChanges;
}

/// Used when no backend is configured: the app is purely local.
class OfflineBackend implements RemoteBackend {
  @override
  bool get isConfigured => false;
  @override
  bool get hasSession => false;
  @override
  String? get authUid => null;
  @override
  Future<void> init() async {}
  @override
  Future<String?> signUp(String email, String password) async => null;
  @override
  Future<String> signIn(String email, String password) =>
      Future.error(StateError('offline'));
  @override
  Future<void> signOut() async {}
  @override
  Future<void> updatePassword(String newPassword) async {}
  @override
  Future<void> sendPasswordReset(String email) async {}
  @override
  Future<void> upsert(String table, List<Map<String, Object?>> rows) async {}
  @override
  Future<void> updateRow(String table, String id, Map<String, Object?> values) async {}
  @override
  Future<List<Map<String, Object?>>> pullSince(String table, String? since, {int pageSize = 500}) async => const [];
  @override
  Future<Map<String, Object?>?> profileByAuthUid(String uid) async => null;
  @override
  Future<String> uploadFile(String localPath, String folder) async => localPath;
  @override
  Future<String> uploadBytes(Uint8List bytes, String extension, String folder) =>
      Future.error(StateError('offline'));
  @override
  Stream<String> get remoteChanges => const Stream.empty();
}
