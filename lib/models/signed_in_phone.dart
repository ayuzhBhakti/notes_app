import 'dart:convert';

/// The mobile number the device is signed in with, read from the saved
/// session's access token (the `phone` claim `phone-login` signs into it).
/// For display only: the token is not checked here, the server checks it.
/// Null when there is no session or the token carries no number.
String? phoneFromSession(String? sessionJson) {
  if (sessionJson == null || sessionJson.isEmpty) return null;
  try {
    final Object? session = jsonDecode(sessionJson);
    if (session is! Map<String, Object?>) return null;
    final Object? token = session['access_token'];
    if (token is! String) return null;
    final List<String> parts = token.split('.');
    if (parts.length != 3) return null;
    final Object? claims =
        jsonDecode(utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))));
    if (claims is! Map<String, Object?>) return null;
    final Object? phone = claims['phone'];
    return phone is String && phone.isNotEmpty ? phone : null;
  } on FormatException {
    return null;
  }
}

/// "+91 98765 •••10": an Indian number with its middle digits hidden, as
/// Settings shows it (someone may be looking over the user's shoulder).
/// Accepts "+919876543210" or "919876543210"; anything else is returned
/// unchanged.
String maskPhone(String phone) {
  final String digits = phone.replaceAll(RegExp(r'\D'), '');
  if (digits.length != 12 || !digits.startsWith('91')) return phone;
  final String national = digits.substring(2);
  return '+91 ${national.substring(0, 5)} •••${national.substring(8)}';
}
