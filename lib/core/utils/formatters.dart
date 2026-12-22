import 'package:intl/intl.dart';

class Formatters {
  const Formatters._();

  static String price(num value) =>
      '${NumberFormat.decimalPattern().format(value)} DZD';

  /// Short price for tight spaces: 250K DZD, 1.2M DZD.
  static String compactPrice(num value) => '${NumberFormat.compact().format(value)} DZD';

  static String date(String? iso, {String locale = 'en'}) {
    if (iso == null || iso.isEmpty) return '';
    final d = DateTime.tryParse(iso)?.toLocal();
    if (d == null) return '';
    return DateFormat.yMMMd(locale).format(d);
  }

  static String dateTime(String? iso, {String locale = 'en'}) {
    if (iso == null || iso.isEmpty) return '';
    final d = DateTime.tryParse(iso)?.toLocal();
    if (d == null) return '';
    return DateFormat.yMMMd(locale).add_Hm().format(d);
  }

  static String initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    if (parts.isEmpty) return '?';
    return parts.take(2).map((p) => p[0].toUpperCase()).join();
  }
}
