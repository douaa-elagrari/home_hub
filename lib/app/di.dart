import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/config/app_config.dart';
import '../core/security/login_throttle.dart';
import '../core/security/secure_storage.dart';
import '../core/utils/image_store.dart';
import '../data/local/app_database.dart';
import '../data/local/demo_seeder.dart';
import '../data/remote/remote_backend.dart';
import '../data/remote/supabase_backend.dart';
import '../data/repositories/auth_repository.dart';
import '../data/repositories/catalog_repositories.dart';
import '../data/repositories/favorite_repository.dart';
import '../data/repositories/notification_repository.dart';
import '../data/repositories/order_repository.dart';
import '../data/repositories/profile_repository.dart';
import '../data/repositories/review_repository.dart';
import '../data/sync/sync_engine.dart';

/// Service locator. Only the composition root (this file + `main.dart`)
/// knows concrete implementations; features receive repositories.
final sl = GetIt.instance;

Future<void> configureDependencies() async {
  final prefs = await SharedPreferences.getInstance();
  final secure = SecureStore();
  final db = await AppDatabase.open();
  final seeder = DemoSeeder(db);
  if (AppConfig.seedDemoAccounts) {
    await seeder.seedIfEmpty();
  } else {
    await seeder.purge();
  }

  final RemoteBackend remote = AppConfig.isRemoteConfigured ? SupabaseBackend(secure) : OfflineBackend();
  await remote.init();

  final sync = SyncEngine(db, remote);

  // Browsers upload picked pictures straight to Storage, into the folder of
  // the signed-in profile (the only folder the storage policy allows).
  ImageStore.webUploader = (bytes, ext) async {
    final uid = remote.authUid;
    if (uid == null) throw StateError('not signed in');
    final rows = await db.db.query('profiles', columns: ['id'], where: 'auth_uid = ?', whereArgs: [uid], limit: 1);
    if (rows.isEmpty) throw StateError('no profile');
    return remote.uploadBytes(bytes, ext, rows.first['id'] as String);
  };
  final profiles = ProfileRepository(db);
  final notifications = NotificationRepository(db);

  sl
    ..registerSingleton<SharedPreferences>(prefs)
    ..registerSingleton<SecureStore>(secure)
    ..registerSingleton<AppDatabase>(db)
    ..registerSingleton<RemoteBackend>(remote)
    ..registerSingleton<SyncEngine>(sync)
    ..registerSingleton<ProfileRepository>(profiles)
    ..registerSingleton<NotificationRepository>(notifications)
    ..registerSingleton<ServiceRepository>(ServiceRepository(db))
    ..registerSingleton<ProductRepository>(ProductRepository(db))
    ..registerSingleton<ProjectRepository>(ProjectRepository(db))
    ..registerSingleton<OfferRepository>(OfferRepository(db))
    ..registerSingleton<DocumentRepository>(DocumentRepository(db))
    ..registerSingleton<ReviewRepository>(ReviewRepository(db))
    ..registerSingleton<FavoriteRepository>(FavoriteRepository(db))
    ..registerSingleton<OrderRepository>(OrderRepository(db, notifications))
    ..registerSingleton<AuthRepository>(AuthRepository(
      db: db,
      profiles: profiles,
      remote: remote,
      secure: secure,
      throttle: LoginThrottle(prefs),
      sync: sync,
    ));
}
