/// Form validators. They return a localization key (resolved by the UI with
/// `context.tr(key)`) or `null` when the value is valid.
class Validators {
  const Validators._();

  static final _email = RegExp(r'^[a-zA-Z0-9._%+\-]+@[a-zA-Z0-9.\-]+\.[a-zA-Z]{2,}$');
  static final _username = RegExp(r'^[a-zA-Z0-9_.]{3,30}$');
  static final _phone = RegExp(r'^\+?[0-9 ]{8,16}$');

  static String? required(String? v) =>
      (v == null || v.trim().isEmpty) ? 'errorRequired' : null;

  static String? email(String? v) {
    if (v == null || v.trim().isEmpty) return 'errorRequired';
    return _email.hasMatch(v.trim()) ? null : 'errorEmail';
  }

  static String? username(String? v) {
    if (v == null || v.trim().isEmpty) return 'errorRequired';
    return _username.hasMatch(v.trim()) ? null : 'errorUsername';
  }

  static String? identifier(String? v) {
    if (v == null || v.trim().isEmpty) return 'errorRequired';
    if (v.trim().length < 3 || v.trim().length > 254) return 'errorIdentifier';
    return null;
  }

  static String? phone(String? v, {bool optional = false}) {
    if (v == null || v.trim().isEmpty) return optional ? null : 'errorRequired';
    return _phone.hasMatch(v.trim()) ? null : 'errorPhone';
  }

  /// Strong password policy: >= 8 chars, upper, lower, digit.
  static String? password(String? v) {
    if (v == null || v.isEmpty) return 'errorRequired';
    if (v.length < 8) return 'errorPasswordLength';
    if (v.length > 72) return 'errorPasswordTooLong'; // bcrypt limit
    if (!RegExp(r'[A-Z]').hasMatch(v) ||
        !RegExp(r'[a-z]').hasMatch(v) ||
        !RegExp(r'[0-9]').hasMatch(v)) {
      return 'errorPasswordWeak';
    }
    return null;
  }

  static String? Function(String?) confirm(String Function() original) =>
      (v) => v != original() ? 'errorPasswordMatch' : null;

  static String? price(String? v, {bool optional = false}) {
    if (v == null || v.trim().isEmpty) return optional ? null : 'errorRequired';
    final n = double.tryParse(v.trim().replaceAll(',', '.'));
    return (n == null || n < 0 || n > 100000000) ? 'errorNumber' : null;
  }

  static String? percent(String? v) {
    if (v == null || v.trim().isEmpty) return 'errorRequired';
    final n = double.tryParse(v.trim());
    return (n == null || n <= 0 || n > 100) ? 'errorPercent' : null;
  }

  /// Only https links are accepted (no `javascript:`, `file:` ...).
  static String? httpsUrl(String? v, {bool optional = false}) {
    if (v == null || v.trim().isEmpty) return optional ? null : 'errorRequired';
    return isSafeUrl(v.trim()) ? null : 'errorUrl';
  }

  static bool isSafeUrl(String value) {
    final uri = Uri.tryParse(value);
    return uri != null && uri.scheme == 'https' && uri.host.contains('.');
  }

  /// 0 = empty, 1 = weak, 2 = medium, 3 = strong.
  static int passwordStrength(String p) {
    if (p.isEmpty) return 0;
    var score = 0;
    if (p.length >= 8) score++;
    if (p.length >= 12) score++;
    if (RegExp(r'[A-Z]').hasMatch(p) && RegExp(r'[a-z]').hasMatch(p)) score++;
    if (RegExp(r'[0-9]').hasMatch(p)) score++;
    if (RegExp(r'[^A-Za-z0-9]').hasMatch(p)) score++;
    if (score >= 4) return 3;
    if (score >= 3) return 2;
    return 1;
  }
}
