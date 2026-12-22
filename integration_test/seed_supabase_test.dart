// Fills the configured Supabase project with realistic test data through the
// app's own repositories and sync engine (so every row passes the same
// security rules as real users):
//   flutter test integration_test/seed_supabase_test.dart -d macos --dart-define-from-file=env/dev.json
// All seeded accounts share the password below. Run it once per project.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:homehub/app/di.dart';
import 'package:homehub/core/config/app_config.dart';
import 'package:homehub/data/local/app_database.dart';
import 'package:homehub/data/models/models.dart';
import 'package:homehub/data/repositories/auth_repository.dart';
import 'package:homehub/data/repositories/catalog_repositories.dart';
import 'package:homehub/data/repositories/favorite_repository.dart';
import 'package:homehub/data/repositories/order_repository.dart';
import 'package:homehub/data/repositories/profile_repository.dart';
import 'package:homehub/data/repositories/review_repository.dart';
import 'package:homehub/data/sync/sync_engine.dart';
import 'package:homehub/data/sync/sync_status.dart';
import 'package:integration_test/integration_test.dart';

const password = 'HomeHub2026';

class Acc {
  const Acc(
    this.key,
    this.role,
    this.username,
    this.email, {
    this.fullName = '',
    this.company = '',
    this.profession = '',
    this.city = '',
    this.phone = '',
    this.description = '',
    this.avatar,
    this.rate = 0,
  });
  final String key,
      username,
      email,
      fullName,
      company,
      profession,
      city,
      phone,
      description;
  final UserRole role;
  final String? avatar;
  final double rate;
}

const accounts = [
  Acc(
    'ahmed',
    UserRole.freelancer,
    'ahmed.b',
    'ahmed@homehub-demo.dz',
    fullName: 'Ahmed Benmouhoun',
    profession: 'Electrician',
    city: 'Sidi Abdellah',
    phone: '+213 552 34 56 78',
    avatar: 'assets/images/electrecian.png',
    rate: 2500,
    description:
        'Certified electrician: wiring, lighting installation, panels and repairs. 10 years of experience.',
  ),
  Acc(
    'fatima',
    UserRole.freelancer,
    'fatima.k',
    'fatima@homehub-demo.dz',
    fullName: 'Fatima Kaci',
    profession: 'Architect',
    city: 'Oran',
    phone: '+213 661 23 45 67',
    avatar: 'assets/images/architect.png',
    rate: 4000,
    description:
        'Residential architect: plans, building permits and 3D renders.',
  ),
  Acc(
    'ali',
    UserRole.freelancer,
    'ali.ben',
    'ali@homehub-demo.dz',
    fullName: 'Ali Ben',
    profession: 'Plumber',
    city: 'Bab Ezzouar',
    phone: '+213 698 76 54 32',
    avatar: 'assets/images/plumber.png',
    rate: 1500,
    description:
        'Fast and reliable plumbing repairs, leaks, water heaters and bathroom installs.',
  ),
  Acc(
    'youssef',
    UserRole.freelancer,
    'youssef.m',
    'youssef@homehub-demo.dz',
    fullName: 'Youssef Meziane',
    profession: 'Builder',
    city: 'Constantine',
    phone: '+213 770 11 22 33',
    avatar: 'assets/images/builder.png',
    rate: 3000,
    description:
        'Masonry, renovation and finishing work for houses and apartments.',
  ),
  Acc(
    'modern',
    UserRole.company,
    'modern.design',
    'modern@homehub-demo.dz',
    company: 'Modern Design Agency',
    city: 'Algiers - Hydra',
    phone: '+213 558 44 22 11',
    avatar: 'assets/images/home_edit.png',
    description:
        'Premium home decor and interior design services for all budgets.',
  ),
  Acc(
    'baitna',
    UserRole.company,
    'baitna',
    'baitna@homehub-demo.dz',
    company: 'Baitna Agency',
    city: 'Blida',
    phone: '+213 550 12 34 56',
    avatar: 'assets/images/baitna.png',
    description:
        'Turnkey renovation: we manage your project from plans to delivery.',
  ),
  Acc(
    'buildmart',
    UserRole.company,
    'buildmart',
    'buildmart@homehub-demo.dz',
    company: 'BuildMart Store',
    city: 'Setif',
    phone: '+213 552 98 76 54',
    avatar: 'assets/images/building.png',
    description:
        'Building materials, tools, lighting and furniture delivered to your door.',
  ),
  Acc(
    'atlas',
    UserRole.company,
    'atlas.construction',
    'atlas@homehub-demo.dz',
    company: 'Atlas Construction',
    city: 'Tizi Ouzou',
    phone: '+213 553 70 80 90',
    avatar: 'assets/images/design.png',
    description:
        'General contractor for villas and small buildings: structure, roofing and finishing.',
  ),
  Acc(
    'sara',
    UserRole.client,
    'sara.b',
    'sara@homehub-demo.dz',
    fullName: 'Sara Benali',
    city: 'Algiers',
    phone: '+213 555 10 20 30',
  ),
  Acc(
    'karim',
    UserRole.client,
    'karim.o',
    'karim@homehub-demo.dz',
    fullName: 'Karim Ouali',
    city: 'Oran',
    phone: '+213 555 40 50 60',
  ),
];

String inDays(int d) =>
    DateTime.now().toUtc().add(Duration(days: d)).toIso8601String();

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  test(
    'seed Supabase with agencies, freelancers, listings, orders and reviews',
    () async {
      expect(
        AppConfig.isRemoteConfigured,
        isTrue,
        reason: 'run with --dart-define-from-file=env/dev.json',
      );
      await configureDependencies();
      final auth = sl<AuthRepository>();
      final sync = sl<SyncEngine>();
      final db = sl<AppDatabase>();
      final services = sl<ServiceRepository>();
      final orders = sl<OrderRepository>();

      final alreadySeeded =
          await sl<ProfileRepository>().byIdentifier('karim@homehub-demo.dz') !=
          null;

      Future<void> synced(String step) async {
        for (var attempt = 0; attempt < 5; attempt++) {
          await sync.syncNow();
          for (
            var i = 0;
            i < 150 && sync.status.value.phase == SyncPhase.syncing;
            i++
          ) {
            await Future<void>.delayed(const Duration(milliseconds: 200));
          }
          final st = sync.status.value;
          if (st.phase == SyncPhase.idle && st.pending == 0) {
            // ignore: avoid_print
            print('SEED ✓ $step');
            return;
          }
          await Future<void>.delayed(const Duration(seconds: 1));
        }
        fail('$step did not sync: ${sync.status.value}');
      }

      final users = <String, AppUser>{};
      final serviceIds = <String, String>{}; // title -> id
      final productIds = <String, String>{}; // name -> id

      Future<AppUser> signUp(Acc a) async {
        final u = await auth.signUp(
          SignUpData(
            role: a.role,
            username: a.username,
            email: a.email,
            password: password,
            fullName: a.fullName,
            companyName: a.company,
            profession: a.profession,
            city: a.city,
            phone: a.phone,
            description: a.description,
          ),
        );
        expect(
          u.authUid,
          isNotNull,
          reason: 'Supabase account not created for ${a.email}',
        );
        if (a.avatar != null || a.rate > 0) {
          await db.updateEntity(
            'profiles',
            u.id,
            {'avatar': a.avatar, 'hourly_rate': a.rate},
            actorId: u.id,
            ownerColumn: 'id',
          );
        }
        return users[a.key] = u;
      }

      // ---------------------------------------------------------------- pros
      final catalogue = <String, Future<void> Function(String)>{
        'ahmed': (id) async {
          for (final s in [
            (
              'Electrical installation',
              'Complete wiring for new homes and renovations.',
              15000.0,
            ),
            ('Lighting setup', 'LED lighting design and installation.', 6000.0),
            (
              'Electrical panel upgrade',
              'Replace old fuse boxes with a modern, safe panel.',
              18000.0,
            ),
          ]) {
            serviceIds[s.$1] = await services.create({
              'title': s.$1,
              'description': s.$2,
              'category': 'Electricity',
              'price': s.$3,
            }, actorId: id);
          }
          await sl<ProjectRepository>().create({
            'title': 'Smart lighting install',
            'description': 'Full LED and smart switch installation.',
            'location': 'Sidi Abdellah',
            'surface': '140 m²',
            'images': jsonEncode(['assets/images/interiorDesign.png']),
          }, actorId: id);
          await sl<OfferRepository>().create({
            'title': 'Free electrical diagnosis',
            'description': 'Free safety check with any installation.',
            'discount': 10.0,
            'image': 'assets/images/electrecian.png',
            'expires_at': inDays(25),
          }, actorId: id);
          await sl<DocumentRepository>().create({
            'title': 'Electrician certificate',
            'description': 'Professional certification',
            'link': 'https://drive.google.com/',
            'image': 'assets/images/electrecian.png',
          }, actorId: id);
        },
        'fatima': (id) async {
          for (final s in [
            (
              'House plans & permit',
              'Architectural plans and building permit file.',
              80000.0,
            ),
            (
              '3D interior render',
              'Photo-realistic renders of your future interior.',
              20000.0,
            ),
          ]) {
            serviceIds[s.$1] = await services.create({
              'title': s.$1,
              'description': s.$2,
              'category': 'Architecture',
              'price': s.$3,
            }, actorId: id);
          }
          await sl<ProjectRepository>().create({
            'title': 'Contemporary villa in Algiers',
            'description':
                'Villa on the heights of Algiers with a panoramic bay view, natural light and noble materials.',
            'location': 'Algiers',
            'surface': '450 m²',
            'images': jsonEncode([
              'assets/images/villa1_1.png',
              'assets/images/villa1_2.png',
              'assets/images/villa1_3.png',
            ]),
          }, actorId: id);
          await sl<ProjectRepository>().create({
            'title': 'Family house plan',
            'description':
                'Two-storey family house designed for energy efficiency.',
            'location': 'Oran',
            'surface': '220 m²',
            'images': jsonEncode(['assets/images/house_plan.png']),
          }, actorId: id);
          await sl<OfferRepository>().create({
            'title': '3D render -15%',
            'description': 'For any plan ordered this month.',
            'discount': 15.0,
            'image': 'assets/images/house_plan.png',
            'expires_at': inDays(15),
          }, actorId: id);
          await sl<DocumentRepository>().create({
            'title': 'Portfolio brochure',
            'description': 'PDF of recent projects',
            'link': 'https://drive.google.com/',
            'image': 'assets/images/house_plan.png',
          }, actorId: id);
        },
        'ali': (id) async {
          for (final s in [
            ('Leak repair', 'Detection and repair of water leaks.', 3000.0),
            (
              'Bathroom installation',
              'Shower, toilets, sinks and piping.',
              25000.0,
            ),
            (
              'Water heater install',
              'Installation and connection of gas or electric water heaters.',
              7000.0,
            ),
          ]) {
            serviceIds[s.$1] = await services.create({
              'title': s.$1,
              'description': s.$2,
              'category': 'Plumbing',
              'price': s.$3,
            }, actorId: id);
          }
          await sl<OfferRepository>().create({
            'title': 'Free leak inspection',
            'description': 'Inspection free with any repair.',
            'discount': 15.0,
            'image': 'assets/images/plumber.png',
            'expires_at': inDays(10),
          }, actorId: id);
        },
        'youssef': (id) async {
          for (final s in [
            (
              'Full renovation',
              'Painting, flooring, tiling and finishing.',
              250000.0,
            ),
            ('Tiling', 'Floor and wall tiling, per room.', 35000.0),
          ]) {
            serviceIds[s.$1] = await services.create({
              'title': s.$1,
              'description': s.$2,
              'category': 'Construction',
              'price': s.$3,
            }, actorId: id);
          }
          await sl<OfferRepository>().create({
            'title': 'Renovation -10%',
            'description': 'On full renovations booked before month end.',
            'discount': 10.0,
            'image': 'assets/images/builder.png',
            'expires_at': inDays(20),
          }, actorId: id);
          await sl<DocumentRepository>().create({
            'title': 'Insurance certificate',
            'description': 'Ten-year liability insurance',
            'link': 'https://drive.google.com/',
            'image': 'assets/images/builder.png',
          }, actorId: id);
        },
        'modern': (id) async {
          serviceIds['Interior design package'] = await services.create({
            'title': 'Interior design package',
            'description':
                'Complete apartment redesign with furniture selection.',
            'category': 'Design',
            'price': 120000.0,
          }, actorId: id);
          serviceIds['Decor consultation'] = await services.create({
            'title': 'Decor consultation',
            'description': 'Two-hour home visit with a decor plan.',
            'category': 'Design',
            'price': 8000.0,
          }, actorId: id);
          for (final p in [
            (
              'Decor accessories set',
              'Vases, frames and ornaments to finish any room.',
              'Decor',
              25000.0,
              'assets/images/accessories.png',
              12,
            ),
            (
              'Wall mirror',
              'Large round mirror with wooden frame.',
              'Decor',
              8000.0,
              'assets/images/mirror.png',
              20,
            ),
            (
              'Scented candles',
              'Set of 3 scented candles.',
              'Decor',
              3000.0,
              'assets/images/candles.png',
              50,
            ),
          ]) {
            productIds[p.$1] = await sl<ProductRepository>().create({
              'name': p.$1,
              'description': p.$2,
              'category': p.$3,
              'price': p.$4,
              'image': p.$5,
              'stock': p.$6,
            }, actorId: id);
          }
          await sl<ProjectRepository>().create({
            'title': 'Living room makeover',
            'description': 'Modern living room redesign with custom furniture.',
            'location': 'Hydra',
            'surface': '60 m²',
            'images': jsonEncode([
              'assets/images/interior_design.png',
              'assets/images/interior.png',
            ]),
          }, actorId: id);
          await sl<OfferRepository>().create({
            'title': 'Interior design -20%',
            'description': 'Book a full design package this month.',
            'discount': 20.0,
            'image': 'assets/images/offer.png',
            'expires_at': inDays(20),
          }, actorId: id);
        },
        'baitna': (id) async {
          serviceIds['Garden landscape design'] = await services.create({
            'title': 'Garden landscape design',
            'description': 'Plants, lighting and stone pathways.',
            'category': 'Design',
            'price': 60000.0,
          }, actorId: id);
          serviceIds['Turnkey renovation'] = await services.create({
            'title': 'Turnkey renovation',
            'description': 'From plans to delivery, one team for everything.',
            'category': 'Construction',
            'price': 400000.0,
          }, actorId: id);
          await sl<ProjectRepository>().create({
            'title': 'Turnkey apartment',
            'description': 'Complete renovation of a 4-room apartment.',
            'location': 'Blida',
            'surface': '110 m²',
            'images': jsonEncode(['assets/images/design_house.png']),
          }, actorId: id);
          await sl<OfferRepository>().create({
            'title': 'Spring garden offer',
            'description': 'Landscaping at a reduced price this season.',
            'discount': 25.0,
            'image': 'assets/images/design_house.png',
            'expires_at': inDays(30),
          }, actorId: id);
          await sl<DocumentRepository>().create({
            'title': 'Company registration',
            'description': 'Commercial register extract',
            'link': 'https://drive.google.com/',
            'image': 'assets/images/baitna.png',
          }, actorId: id);
        },
        'buildmart': (id) async {
          for (final p in [
            (
              'Book shelves',
              'Solid wood modular shelves.',
              'Furniture',
              12000.0,
              'assets/images/book_shelves.png',
              8,
            ),
            (
              'Wooden armchair',
              'Handmade wooden armchair.',
              'Furniture',
              5000.0,
              'assets/images/furni.png',
              5,
            ),
            (
              'Paint bucket 20L',
              'Washable interior paint, white.',
              'Materials',
              1000.0,
              'assets/images/paint.png',
              100,
            ),
            (
              'Electric drill 600W',
              'Powerful drill for wood, metal and concrete.',
              'Tools',
              5500.0,
              'assets/images/electricdrill.png',
              15,
            ),
            (
              'Cement bag 25kg',
              'High-strength Portland cement.',
              'Materials',
              950.0,
              'assets/images/ciment.png',
              300,
            ),
            (
              'LED work light',
              'Rechargeable LED light with adjustable brightness.',
              'Lighting',
              3400.0,
              'assets/images/led.png',
              0,
            ),
          ]) {
            productIds[p.$1] = await sl<ProductRepository>().create({
              'name': p.$1,
              'description': p.$2,
              'category': p.$3,
              'price': p.$4,
              'image': p.$5,
              'stock': p.$6,
            }, actorId: id);
          }
          serviceIds['Home delivery'] = await services.create({
            'title': 'Home delivery',
            'description': 'Delivery of heavy materials within the wilaya.',
            'category': 'Delivery',
            'price': 2000.0,
          }, actorId: id);
          await sl<OfferRepository>().create({
            'title': 'Paint week',
            'description': 'All paints and tools discounted.',
            'discount': 30.0,
            'image': 'assets/images/paint.png',
            'expires_at': inDays(7),
          }, actorId: id);
        },
        'atlas': (id) async {
          serviceIds['Villa construction'] = await services.create({
            'title': 'Villa construction',
            'description':
                'Structure, roofing and finishing for individual villas.',
            'category': 'Construction',
            'price': 9000000.0,
          }, actorId: id);
          serviceIds['Roof waterproofing'] = await services.create({
            'title': 'Roof waterproofing',
            'description':
                'Membrane waterproofing for flat roofs, 10-year guarantee.',
            'category': 'Construction',
            'price': 90000.0,
          }, actorId: id);
          await sl<ProjectRepository>().create({
            'title': 'Villa in Tizi Ouzou',
            'description': 'Three-level family villa delivered in 14 months.',
            'location': 'Tizi Ouzou',
            'surface': '380 m²',
            'images': jsonEncode([
              'assets/images/villa1_2.png',
              'assets/images/building.png',
            ]),
          }, actorId: id);
          await sl<OfferRepository>().create({
            'title': 'Free site study',
            'description': 'Free feasibility study for new villa projects.',
            'discount': 5.0,
            'image': 'assets/images/building.png',
            'expires_at': inDays(40),
          }, actorId: id);
        },
      };

      if (!alreadySeeded) {
        for (final a in accounts.where((a) => a.role.isPro)) {
          final u = await signUp(a);
          await catalogue[a.key]!(u.id);
          await synced('${a.key}: profile and listings');
          await auth.signOut();
        }

        // -------------------------------------------------------------- clients
        Future<void> order(
          String client,
          String itemTitle, {
          bool product = false,
          int qty = 1,
        }) => orders.place(
          Order(
            id: '',
            ownerId: users[client]!.id,
            providerId: '',
            kind: product ? OrderKind.product : OrderKind.service,
            itemId: product ? productIds[itemTitle]! : serviceIds[itemTitle]!,
            itemTitle: itemTitle,
            quantity: qty,
            address: '${users[client]!.city} centre',
            phone: users[client]!.phone,
            note: 'Seeded test order',
            scheduledFor: product ? null : inDays(5),
          ),
          actorId: users[client]!.id,
        );
        Future<void> review(
          String client,
          String pro,
          double rating,
          String comment,
        ) => sl<ReviewRepository>().upsert(
          actorId: users[client]!.id,
          providerId: users[pro]!.id,
          rating: rating,
          comment: comment,
        );

        final sara = await signUp(accounts.firstWhere((a) => a.key == 'sara'));
        await order('sara', 'Electrical installation');
        await order('sara', '3D interior render');
        await order('sara', 'Full renovation');
        await order('sara', 'Leak repair');
        await order('sara', 'Paint bucket 20L', product: true, qty: 3);
        await order('sara', 'Wall mirror', product: true);
        await review(
          'sara',
          'ahmed',
          5,
          'Very professional and on time. Highly recommended!',
        );
        await review(
          'sara',
          'fatima',
          5,
          'Beautiful renders, very attentive to details.',
        );
        await review(
          'sara',
          'youssef',
          4.5,
          'Excellent finishing work, a few days late.',
        );
        await review(
          'sara',
          'ali',
          3.5,
          'Good repair but hard to reach by phone.',
        );
        final fav = sl<FavoriteRepository>();
        await fav.toggle(sara.id, FavoriteType.provider, users['ahmed']!.id);
        await fav.toggle(sara.id, FavoriteType.provider, users['fatima']!.id);
        await fav.toggle(
          sara.id,
          FavoriteType.product,
          productIds['Paint bucket 20L']!,
        );
        await synced('sara: orders, reviews, favorites');
        await auth.signOut();

        final karim = await signUp(
          accounts.firstWhere((a) => a.key == 'karim'),
        );
        await order('karim', 'Electric drill 600W', product: true);
        await order('karim', 'Interior design package');
        await order('karim', 'Garden landscape design');
        await order('karim', 'Cement bag 25kg', product: true, qty: 10);
        await order('karim', 'Roof waterproofing');
        await review(
          'karim',
          'baitna',
          4,
          'Lovely garden, the team was friendly.',
        );
        await review(
          'karim',
          'buildmart',
          4.5,
          'Fast delivery and fair prices.',
        );
        await review(
          'karim',
          'modern',
          4,
          'Great design ideas, a bit of delay on delivery.',
        );
        await review(
          'karim',
          'atlas',
          5,
          'Serious company, the roof has been perfect since.',
        );
        await fav.toggle(karim.id, FavoriteType.provider, users['baitna']!.id);
        await fav.toggle(
          karim.id,
          FavoriteType.product,
          productIds['Book shelves']!,
        );
        // Karim changes his mind about the cement.
        final cement = (await orders.placedBy(
          karim.id,
        )).firstWhere((o) => o.itemTitle == 'Cement bag 25kg');
        await orders.changeStatus(
          cement,
          OrderStatus.cancelled,
          actorId: karim.id,
        );
        await synced('karim: orders, reviews, favorites');
        await auth.signOut();
      }

      // ---------------------------------- providers answer their requests
      final answers = <String, Map<String, List<OrderStatus>>>{
        'fatima': {
          '3D interior render': [OrderStatus.accepted],
        },
        'youssef': {
          'Full renovation': [OrderStatus.accepted, OrderStatus.completed],
        },
        'ali': {
          'Leak repair': [OrderStatus.declined],
        },
        'buildmart': {
          'Electric drill 600W': [OrderStatus.accepted, OrderStatus.completed],
          'Wall mirror': [],
        },
        'baitna': {
          'Garden landscape design': [
            OrderStatus.accepted,
            OrderStatus.completed,
          ],
        },
        'atlas': {
          'Roof waterproofing': [OrderStatus.accepted],
        },
      };
      for (final entry in answers.entries) {
        final a = accounts.firstWhere((x) => x.key == entry.key);
        final me = await auth.signIn(a.email, password);
        for (final step in entry.value.entries) {
          for (final next in step.value) {
            final o = (await orders.receivedBy(
              me.id,
            )).firstWhere((o) => o.itemTitle == step.key);
            if (o.status == next ||
                (o.status == OrderStatus.completed &&
                    next == OrderStatus.accepted)) {
              continue;
            }
            await orders.changeStatus(o, next, actorId: me.id);
            await synced('${entry.key}: ${step.key} -> ${next.name}');
          }
        }
        await synced('${entry.key}: answered requests');
        await auth.signOut();
      }
    },
    timeout: const Timeout(Duration(minutes: 10)),
  );
}
