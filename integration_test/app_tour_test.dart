import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:homehub/main.dart' as app;
import 'package:homehub/features/catalog/widgets/catalog_cards.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';

/// Drives the real app through the main flows (client + professional) and
/// saves a screenshot of every screen into the app documents folder (tour/).
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<void> settle(WidgetTester t, [int ms = 600]) async {
    for (var i = 0; i < ms ~/ 100; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> shot(WidgetTester t, String name) async {
    await settle(t, 1200);
    await t.runAsync(() async {
      final view = t.binding.renderViews.first;
      final layer = view.debugLayer! as OffsetLayer;
      final image = await layer.toImage(view.paintBounds, pixelRatio: 1);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      final dir = Directory('${(await getApplicationDocumentsDirectory()).path}/tour')..createSync(recursive: true);
      File('${dir.path}/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    });
  }

  Future<void> waitFor(WidgetTester t, Finder f, {int seconds = 20}) async {
    for (var i = 0; i < seconds * 10; i++) {
      await t.pump(const Duration(milliseconds: 100));
      if (f.evaluate().isNotEmpty) return;
    }
    throw TestFailure('Timed out waiting for $f');
  }

  Future<void> signIn(WidgetTester t, String email) async {
    await waitFor(t, find.byType(TextFormField));
    await t.enterText(find.byType(TextFormField).at(0), email);
    await t.enterText(find.byType(TextFormField).at(1), 'Demo1234');
    await t.tap(find.widgetWithText(ElevatedButton, 'Sign in'));
  }

  testWidgets('client and pro tour', (t) async {
    await app.main();
    await settle(t, 2500);

    if (find.text('Skip').evaluate().isNotEmpty) {
      await shot(t, '01_onboarding');
      await t.tap(find.text('Skip'));
    }
    await waitFor(t, find.text('Hire a service'));
    await shot(t, '02_welcome');

    await t.tap(find.text('Hire a service'));
    await settle(t);
    await shot(t, '03_sign_in');
    await signIn(t, 'demo@homehub.dz');
    await waitFor(t, find.text('Top professionals'));
    await shot(t, '04_client_home');

    await t.tap(find.text('Explore').last);
    await shot(t, '05_explore');

    await t.tap(find.byType(ProviderCard).first);
    await waitFor(t, find.text('Book a service'));
    await shot(t, '06_provider_detail');
    await t.drag(find.byType(CustomScrollView), const Offset(0, -900));
    await shot(t, '07_provider_reviews');
    await t.pageBack();
    await settle(t);

    await t.tap(find.text('Orders').last);
    await shot(t, '08_orders');
    await t.tap(find.text('Profile').last);
    await shot(t, '09_profile');

    await t.scrollUntilVisible(find.text('Log out'), 300, scrollable: find.byType(Scrollable).last);
    await shot(t, '09b_profile_bottom');
    await t.tap(find.text('Log out'));
    await settle(t);
    await t.tap(find.widgetWithText(FilledButton, 'Log out'));
    await waitFor(t, find.text('Provide a service'));
    await settle(t, 1500);
    await t.tap(find.text('Provide a service'));
    await settle(t);
    await signIn(t, 'pro@homehub.dz');
    await waitFor(t, find.text('Overview'));
    await shot(t, '10_pro_dashboard');
    await t.tap(find.text('Listings').last);
    await shot(t, '11_pro_listings');
    await t.tap(find.text('Requests').last);
    await shot(t, '12_pro_requests');
  });
}
