import 'package:flutter_test/flutter_test.dart';
import 'package:homehub/core/security/password_hasher.dart';
import 'package:homehub/core/security/sanitizer.dart';
import 'package:homehub/core/security/validators.dart';

void main() {
  group('Validators', () {
    test('password policy', () {
      expect(Validators.password('short'), 'errorPasswordLength');
      expect(Validators.password('alllowercase1'), 'errorPasswordWeak');
      expect(Validators.password('Strong123'), isNull);
      expect(Validators.password('A1${'a' * 80}'), 'errorPasswordTooLong');
    });

    test('email & username', () {
      expect(Validators.email('a@b.co'), isNull);
      expect(Validators.email('nope'), 'errorEmail');
      expect(Validators.username('ok_name'), isNull);
      expect(Validators.username("x'; DROP TABLE"), 'errorUsername');
    });

    test('only https links are safe', () {
      expect(Validators.isSafeUrl('https://drive.google.com/x'), isTrue);
      expect(Validators.isSafeUrl('http://example.com'), isFalse);
      expect(Validators.isSafeUrl('javascript:alert(1)'), isFalse);
      expect(Validators.isSafeUrl('file:///etc/passwd'), isFalse);
    });
  });

  test('Sanitizer strips markup and control chars and caps length', () {
    expect(Sanitizer.text('<b>hi</b>\u0000 there'), 'hi there');
    expect(Sanitizer.text('x' * 900, maxLength: 10).length, 10);
    expect(Sanitizer.email('  John@Mail.COM '), 'john@mail.com');
  });

  test('bcrypt hashing verifies and never stores plain text', () async {
    const h = PasswordHasher(logRounds: 4);
    final hash = await h.hash('Secret123');
    expect(hash, isNot(contains('Secret123')));
    expect(await h.verify('Secret123', hash), isTrue);
    expect(await h.verify('wrong', hash), isFalse);
  });
}
