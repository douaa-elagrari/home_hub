/// Normalises untrusted text before it is stored or sent anywhere.
///
/// SQL injection is prevented separately by *always* using parameterised
/// queries; this class removes control characters / markup and enforces
/// length limits so the database cannot be flooded.
class Sanitizer {
  const Sanitizer._();

  static final _control = RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F\x7F]');
  static final _tags = RegExp(r'<[^>]*>');

  static String text(String? input, {int maxLength = 500}) {
    var v = (input ?? '').replaceAll(_control, '').replaceAll(_tags, '').trim();
    if (v.length > maxLength) v = v.substring(0, maxLength);
    return v;
  }

  static String singleLine(String? input, {int maxLength = 120}) =>
      text(input, maxLength: maxLength).replaceAll(RegExp(r'\s+'), ' ');

  static String email(String? input) =>
      singleLine(input, maxLength: 254).toLowerCase();

  static String phone(String? input) =>
      (input ?? '').replaceAll(RegExp(r'[^0-9+ ]'), '').trim();
}
