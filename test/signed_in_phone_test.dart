import 'dart:convert';

import 'package:evos/models/signed_in_phone.dart';
import 'package:flutter_test/flutter_test.dart';

String _token(Map<String, Object?> claims) {
  String part(Object value) =>
      base64Url.encode(utf8.encode(jsonEncode(value))).replaceAll('=', '');
  return '${part(<String, String>{'alg': 'HS256'})}.${part(claims)}.c2ln';
}

String _session(String token) => jsonEncode(<String, Object?>{
      'access_token': token,
      'refresh_token': 'r',
    });

void main() {
  group('phoneFromSession', () {
    test('reads the phone claim of the saved access token', () {
      expect(
        phoneFromSession(_session(_token(<String, Object?>{'phone': '919876543210', 'sub': 'u'}))),
        '919876543210',
      );
    });

    test('is null with no session, a broken one, or no phone claim', () {
      expect(phoneFromSession(null), isNull);
      expect(phoneFromSession(''), isNull);
      expect(phoneFromSession('not json'), isNull);
      expect(phoneFromSession(_session('a.b')), isNull);
      expect(phoneFromSession(_session('a.%%%.c')), isNull);
      expect(phoneFromSession(_session(_token(<String, Object?>{'sub': 'u'})))
          , isNull);
    });
  });

  group('maskPhone', () {
    test('hides the middle digits of an Indian number', () {
      expect(maskPhone('+919876543210'), '+91 98765 •••10');
      expect(maskPhone('919876543210'), '+91 98765 •••10');
    });

    test('leaves anything else as it is', () {
      expect(maskPhone('+447911123456'), '+447911123456');
    });
  });
}
