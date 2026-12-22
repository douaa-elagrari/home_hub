import 'package:url_launcher/url_launcher.dart';

import '../security/validators.dart';

/// Opens external links safely: only tel:, mailto: and https: are allowed.
class Launcher {
  const Launcher._();

  static Future<bool> call(String phone) {
    final clean = phone.replaceAll(RegExp(r'[^0-9+]'), '');
    if (clean.length < 6) return Future.value(false);
    return launchUrl(Uri(scheme: 'tel', path: clean));
  }

  static Future<bool> email(String address, {String subject = ''}) {
    if (Validators.email(address) != null) return Future.value(false);
    return launchUrl(Uri(scheme: 'mailto', path: address, queryParameters: subject.isEmpty ? null : {'subject': subject}));
  }

  static Future<bool> web(String url) {
    if (!Validators.isSafeUrl(url)) return Future.value(false);
    return launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  }
}
