/// A user-facing error. [message] is a localization key (see `app_en.arb`)
/// or plain text; never a raw stack trace or SQL error.
class AppException implements Exception {
  const AppException(this.message, {this.cause});

  final String message;
  final Object? cause;

  @override
  String toString() => 'AppException($message)';
}

class AuthException extends AppException {
  const AuthException(super.message, {super.cause});
}

class PermissionDeniedException extends AppException {
  const PermissionDeniedException([super.message = 'errorPermissionDenied']);
}

class ValidationException extends AppException {
  const ValidationException(super.message);
}
