// Live end-to-end check against the configured Supabase project:
//   flutter test integration_test/supabase_live_test.dart -d macos --dart-define-from-file=env/dev.json
// Creates two test accounts (a freelancer and a client) in that project.
import 'package:flutter_test/flutter_test.dart';
import 'package:homehub/app/di.dart';
import 'package:homehub/core/config/app_config.dart';
import 'package:homehub/data/models/models.dart';
import 'package:homehub/data/repositories/auth_repository.dart';
import 'package:homehub/data/repositories/catalog_repositories.dart';
import 'package:homehub/data/repositories/order_repository.dart';
import 'package:homehub/data/repositories/review_repository.dart';
import 'package:homehub/data/sync/sync_engine.dart';
import 'package:homehub/data/sync/sync_status.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  test('freelancer and client sync through Supabase', () async {
    expect(AppConfig.isRemoteConfigured, isTrue, reason: 'run with --dart-define-from-file=env/dev.json');
    await configureDependencies();
    final auth = sl<AuthRepository>();
    final sync = sl<SyncEngine>();

    Future<void> synced(String step) async {
      for (var attempt = 0; attempt < 5; attempt++) {
        await sync.syncNow();
        for (var i = 0; i < 150 && sync.status.value.phase == SyncPhase.syncing; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 200));
        }
        final st = sync.status.value;
        if (st.phase == SyncPhase.idle && st.pending == 0) {
          // ignore: avoid_print
          print('LIVE ✓ $step synced');
          return;
        }
        await Future<void>.delayed(const Duration(seconds: 1));
      }
      fail('$step did not sync: ${sync.status.value}');
    }

    final stamp = DateTime.now().millisecondsSinceEpoch;
    const password = 'Live-Test-2026';
    final proEmail = 'hh.pro.$stamp@homehub-test.dev';
    final clientEmail = 'hh.client.$stamp@homehub-test.dev';

    // 1) Freelancer signs up and publishes a service.
    final pro = await auth.signUp(SignUpData(
      role: UserRole.freelancer, username: 'pro$stamp', email: proEmail, password: password,
      fullName: 'Live Test Pro', profession: 'Electrician', city: 'Alger', phone: '0550000000'));
    expect(pro.authUid, isNotNull, reason: 'remote account not created');
    final serviceId = await sl<ServiceRepository>()
        .create({'title': 'Live wiring check', 'price': 1500.0, 'category': 'Electricity'}, actorId: pro.id);
    await synced('freelancer profile + service');
    await auth.signOut();

    // 2) Client signs up and books the service.
    final client = await auth.signUp(SignUpData(
      role: UserRole.client, username: 'client$stamp', email: clientEmail, password: password, fullName: 'Live Test Client'));
    expect(client.authUid, isNotNull);
    await synced('client profile');
    await sl<OrderRepository>().place(
      Order(id: '', ownerId: client.id, providerId: pro.id, kind: OrderKind.service, itemId: serviceId,
          itemTitle: 'ignored', quantity: 2, address: 'Alger centre', phone: '0551111111',
          scheduledFor: DateTime.now().add(const Duration(days: 2)).toUtc().toIso8601String()),
      actorId: client.id,
    );
    await synced('client order + notification');
    await sl<ReviewRepository>().upsert(actorId: client.id, providerId: pro.id, rating: 5, comment: 'Live test review: great work');
    await synced('client review');
    await auth.signOut();

    // 3) Freelancer signs back in and accepts.
    await auth.signIn(proEmail, password);
    final order = (await sl<OrderRepository>().receivedBy(pro.id)).single;
    expect((await sl<ReviewRepository>().summary(pro.id)).count, 1);
    expect(order.total, 3000.0);
    await sl<OrderRepository>().changeStatus(order, OrderStatus.accepted, actorId: pro.id);
    await synced('order accepted');
    await auth.signOut();

    // ignore: avoid_print
    print('LIVE accounts: $proEmail / $clientEmail  order=${order.id}');
  }, timeout: const Timeout(Duration(minutes: 4)));
}
