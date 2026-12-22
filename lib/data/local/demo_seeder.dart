import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:sqflite_common/utils/utils.dart' show firstIntValue;

import '../../core/config/app_config.dart';
import '../../core/security/password_hasher.dart';
import '../../core/utils/ids.dart';
import 'app_database.dart';

/// Fills an empty database with a demo catalogue so the app is usable on
/// first launch. Seeded rows have fixed ids and `dirty = 0`, so they are
/// never pushed to the server.
///
/// Demo log-ins (debug builds only):
///   client: demo@homehub.dz / Demo1234
///   pro:    pro@homehub.dz  / Demo1234
class DemoSeeder {
  DemoSeeder(this._db, {PasswordHasher hasher = const PasswordHasher()}) : _hasher = hasher;

  final AppDatabase _db;
  final PasswordHasher _hasher;

  static String _id(int n) => '00000000-0000-4000-8000-${n.toString().padLeft(12, '0')}';

  static final clientId = _id(1);
  static final ahmedId = _id(2);
  static final fatimaId = _id(3);
  static final aliId = _id(4);
  static final youssefId = _id(5);
  static final modernId = _id(6);
  static final baitnaId = _id(7);
  static final buildMartId = _id(8);

  static const _prefix = '00000000-0000-4000-8000-';

  /// Removes the demo catalogue and anything that points at it. Used when
  /// demo data is disabled (e.g. with a real backend): demo rows exist only
  /// on this device, so orders, reviews or favourites aimed at them could
  /// never be accepted by the server.
  Future<int> purge() async {
    const like = "LIKE '$_prefix%'";
    const refs = {
      'orders': ['provider_id', 'item_id'],
      'notifications': ['recipient_id'],
      'favorites': ['item_id'],
      'reviews': ['provider_id'],
    };
    var removed = 0;
    await _db.db.transaction((txn) async {
      for (final t in ['notifications', 'orders', 'favorites', 'reviews', 'offers', 'documents', 'projects', 'products', 'services', 'profiles']) {
        final cols = ['id', 'owner_id', ...?refs[t]];
        removed += await txn.delete(t, where: cols.map((c) => '$c $like').join(' OR '));
      }
      await txn.delete('credentials', where: 'user_id $like');
    });
    if (removed > 0) {
      for (final t in ['profiles', 'services', 'products', 'orders', 'notifications', 'favorites', 'reviews']) {
        _db.notify(t);
      }
    }
    return removed;
  }

  Future<void> seedIfEmpty() async {
    if (!AppConfig.seedDemoAccounts) return;
    final count = firstIntValue(await _db.db.rawQuery('SELECT COUNT(*) FROM profiles')) ?? 0;
    if (count > 0) return;

    final now = DateTime.now().toUtc();
    final ts = now.toIso8601String();
    String inDays(int d) => now.add(Duration(days: d)).toIso8601String();
    var seq = 100;

    final batch = _db.db.batch();
    void add(String table, Map<String, Object?> v) => batch.insert(table, {
          'id': v['id'] ?? _id(seq++),
          ...v,
          'created_at': ts,
          'updated_at': ts,
          'deleted': 0,
          'dirty': 0,
        });

    Map<String, Object?> profile(String id, String role, String username, String email,
            {String fullName = '', String company = '', String profession = '', String city = '',
            String phone = '', String description = '', String? avatar, double rate = 0}) =>
        {
          'id': id,
          'owner_id': id,
          'role': role,
          'username': username,
          'email': email,
          'full_name': fullName,
          'company_name': company,
          'profession': profession,
          'city': city,
          'phone': phone,
          'description': description,
          'avatar': avatar,
          'hourly_rate': rate,
        };

    add('profiles', profile(clientId, 'client', 'demo', 'demo@homehub.dz',
        fullName: 'Demo Client', city: 'Algiers', phone: '+213 555 00 00 01'));
    add('profiles', profile(ahmedId, 'freelancer', 'ahmed.b', 'pro@homehub.dz',
        fullName: 'Ahmed Benmouhoun', profession: 'Electrician', city: 'Sidi Abdellah',
        phone: '+213 552 34 56 78', avatar: 'assets/images/electrecian.png', rate: 2500,
        description: 'Certified electrician: wiring, lighting installation, panels and repairs. 10 years of experience.'));
    add('profiles', profile(fatimaId, 'freelancer', 'fatima.k', 'fatima@homehub.dz',
        fullName: 'Fatima Kaci', profession: 'Architect', city: 'Oran',
        phone: '+213 661 23 45 67', avatar: 'assets/images/architect.png', rate: 4000,
        description: 'Residential architect – plans, building permits and 3D renders.'));
    add('profiles', profile(aliId, 'freelancer', 'ali.ben', 'ali@homehub.dz',
        fullName: 'Ali Ben', profession: 'Plumber', city: 'Bab Ezzouar',
        phone: '+213 698 76 54 32', avatar: 'assets/images/plumber.png', rate: 1500,
        description: 'Fast and reliable plumbing repairs, leaks, water heaters and bathroom installs.'));
    add('profiles', profile(youssefId, 'freelancer', 'youssef.m', 'youssef@homehub.dz',
        fullName: 'Youssef Meziane', profession: 'Builder', city: 'Constantine',
        phone: '+213 770 11 22 33', avatar: 'assets/images/builder.png', rate: 3000,
        description: 'Masonry, renovation and finishing work for houses and apartments.'));
    add('profiles', profile(modernId, 'company', 'modern.design', 'contact@modern-design.dz',
        company: 'Modern Design Agency', city: 'Algiers - Hydra', phone: '+213 558 44 22 11',
        avatar: 'assets/images/home_edit.png',
        description: 'Premium home decor and interior design services for all budgets.'));
    add('profiles', profile(baitnaId, 'company', 'baitna', 'hello@baitna.dz',
        company: 'Baitna Agency', city: 'Blida', phone: '+213 550 12 34 56',
        avatar: 'assets/images/baitna.png',
        description: 'Turnkey renovation: we manage your project from plans to delivery.'));
    add('profiles', profile(buildMartId, 'company', 'buildmart', 'shop@buildmart.dz',
        company: 'BuildMart Store', city: 'Setif', phone: '+213 552 98 76 54',
        avatar: 'assets/images/building.png',
        description: 'Building materials, tools, lighting and furniture delivered to your door.'));

    // Services ------------------------------------------------------------
    for (final s in [
      (ahmedId, 'Electrical installation', 'Complete wiring for new homes and renovations.', 'Electricity', 15000.0),
      (ahmedId, 'Lighting setup', 'LED lighting design and installation.', 'Electricity', 6000.0),
      (fatimaId, 'House plans & permit', 'Architectural plans and building permit file.', 'Architecture', 80000.0),
      (fatimaId, '3D interior render', 'Photo-realistic renders of your future interior.', 'Architecture', 20000.0),
      (aliId, 'Leak repair', 'Detection and repair of water leaks.', 'Plumbing', 3000.0),
      (aliId, 'Bathroom installation', 'Shower, toilets, sinks and piping.', 'Plumbing', 25000.0),
      (youssefId, 'Full renovation', 'Painting, flooring, tiling and finishing.', 'Construction', 250000.0),
      (modernId, 'Interior design package', 'Complete apartment redesign with furniture selection.', 'Design', 120000.0),
      (baitnaId, 'Garden landscape design', 'Plants, lighting and stone pathways.', 'Design', 60000.0),
    ]) {
      add('services', {'owner_id': s.$1, 'title': s.$2, 'description': s.$3, 'category': s.$4, 'price': s.$5});
    }

    // Products ------------------------------------------------------------
    for (final p in [
      ('Decor accessories set', 'Vases, frames and ornaments to finish any room.', 'Decor', 25000.0, 'assets/images/accessories.png', 12),
      ('Wall mirror', 'Large round mirror with wooden frame.', 'Decor', 8000.0, 'assets/images/mirror.png', 20),
      ('Scented candles', 'Set of 3 scented candles.', 'Decor', 3000.0, 'assets/images/candles.png', 50),
      ('Book shelves', 'Solid wood modular shelves.', 'Furniture', 12000.0, 'assets/images/book_shelves.png', 8),
      ('Wooden armchair', 'Handmade wooden armchair.', 'Furniture', 5000.0, 'assets/images/furni.png', 5),
      ('Paint bucket 20L', 'Washable interior paint, white.', 'Materials', 1000.0, 'assets/images/paint.png', 100),
      ('Electric drill 600W', 'Powerful drill for wood, metal and concrete.', 'Tools', 5500.0, 'assets/images/electricdrill.png', 15),
      ('Cement bag 25kg', 'High-strength Portland cement.', 'Materials', 950.0, 'assets/images/ciment.png', 300),
      ('LED work light', 'Rechargeable LED light with adjustable brightness.', 'Lighting', 3400.0, 'assets/images/led.png', 0),
    ]) {
      add('products', {
        'owner_id': buildMartId, 'name': p.$1, 'description': p.$2, 'category': p.$3,
        'price': p.$4, 'image': p.$5, 'stock': p.$6,
      });
    }

    // Projects ------------------------------------------------------------
    for (final p in [
      (fatimaId, 'Contemporary villa in Algiers', 'Villa on the heights of Algiers with a panoramic bay view, natural light and noble materials.', 'Algiers', '450 m²',
          ['assets/images/villa1_1.png', 'assets/images/villa1_2.png', 'assets/images/villa1_3.png']),
      (fatimaId, 'Family house plan', 'Two-storey family house designed for energy efficiency.', 'Oran', '220 m²', ['assets/images/house_plan.png']),
      (modernId, 'Living room makeover', 'Modern living room redesign with custom furniture.', 'Hydra', '60 m²',
          ['assets/images/interior_design.png', 'assets/images/interior.png']),
      (baitnaId, 'Turnkey apartment', 'Complete renovation of a 4-room apartment.', 'Blida', '110 m²', ['assets/images/design_house.png']),
      (ahmedId, 'Smart lighting install', 'Full LED and smart switch installation.', 'Sidi Abdellah', '140 m²', ['assets/images/interiorDesign.png']),
    ]) {
      add('projects', {
        'owner_id': p.$1, 'title': p.$2, 'description': p.$3, 'location': p.$4, 'surface': p.$5, 'images': jsonEncode(p.$6),
      });
    }

    // Offers ---------------------------------------------------------------
    add('offers', {'owner_id': modernId, 'title': 'Interior design -20%', 'description': 'Book a full design package this month.', 'discount': 20.0, 'image': 'assets/images/offer.png', 'expires_at': inDays(20)});
    add('offers', {'owner_id': aliId, 'title': 'Free leak inspection', 'description': 'Inspection free with any repair.', 'discount': 15.0, 'image': 'assets/images/plumber.png', 'expires_at': inDays(10)});
    add('offers', {'owner_id': buildMartId, 'title': 'Paint week', 'description': 'All paints and tools discounted.', 'discount': 30.0, 'image': 'assets/images/paint.png', 'expires_at': inDays(7)});

    // Documents ------------------------------------------------------------
    add('documents', {'owner_id': ahmedId, 'title': 'Electrician certificate', 'description': 'Professional certification', 'link': 'https://drive.google.com/', 'image': 'assets/images/electrecian.png'});
    add('documents', {'owner_id': fatimaId, 'title': 'Portfolio brochure', 'description': 'PDF of recent projects', 'link': 'https://drive.google.com/', 'image': 'assets/images/house_plan.png'});

    // Reviews --------------------------------------------------------------
    for (final r in [
      (clientId, ahmedId, 5.0, 'Very professional and on time. Highly recommended!'),
      (clientId, fatimaId, 4.5, 'Beautiful plans, very attentive to details.'),
      (clientId, modernId, 4.0, 'Great design ideas, a bit of delay on delivery.'),
      (fatimaId, aliId, 4.0, 'Fixed our leak quickly.'),
      (aliId, youssefId, 5.0, 'Excellent finishing work.'),
    ]) {
      add('reviews', {'owner_id': r.$1, 'provider_id': r.$2, 'rating': r.$3, 'comment': r.$4});
    }

    await batch.commit(noResult: true);

    if (kDebugMode) {
      final hash = await _hasher.hash('Demo1234');
      for (final id in [clientId, ahmedId]) {
        await _db.db.insert('credentials', {'user_id': id, 'password_hash': hash, 'updated_at': nowIso()});
      }
    }
  }
}
