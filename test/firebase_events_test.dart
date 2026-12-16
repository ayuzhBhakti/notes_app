import 'package:evos/services/firebase_events.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('firebaseEventName', () {
    test('Title Case becomes snake_case', () {
      expect(firebaseEventName('House Plan Made'), 'house_plan_made');
      expect(firebaseEventName('OTP Verified'), 'otp_verified');
      expect(firebaseEventName('UPI App Selected'), 'upi_app_selected');
    });

    test('a name Firebase logs itself gets a suffix', () {
      expect(firebaseEventName('App Update'), 'app_update_x');
      expect(firebaseEventName('First Open'), 'first_open_x');
      expect(firebaseEventName('App Update Prompted'), 'app_update_prompted');
    });

    test('reserved prefixes, a leading digit and length are made valid', () {
      expect(firebaseEventName('Google Pay Chosen'), 'x_google_pay_chosen');
      expect(firebaseEventName('ga_thing'), 'x_ga_thing');
      expect(firebaseEventName('3 Plans'), 'x_3_plans');
      final String long = firebaseEventName('word ' * 20);
      expect(long.length, lessThanOrEqualTo(kFirebaseNameMax));
      expect(long.endsWith('_'), isFalse);
    });

    test('every name is one Firebase accepts', () {
      final RegExp valid = RegExp(r'^[a-z][a-z0-9_]{0,39}$');
      for (final String event in <String>[
        'Install Attributed',
        'Meta Ad Attributed',
        'Review Account Signed In',
        'House Plan Requested',
        'App Update Downloaded',
        '  odd -- name!! ',
      ]) {
        expect(firebaseEventName(event), matches(valid), reason: event);
      }
    });
  });

  group('firebaseParams', () {
    test('bools become text, numbers stay numbers, nulls are left out', () {
      expect(
        firebaseParams(<String, Object?>{
          'new_user': true,
          'amount': 3.0,
          'attempt': 1,
          'gone': null,
        }),
        <String, Object>{'new_user': 'true', 'amount': 3.0, 'attempt': 1},
      );
    });

    test('long values are cut to 100 characters, and at most 25 are kept', () {
      final Map<String, Object> params = firebaseParams(<String, Object?>{
        'raw': 'x' * 300,
        for (int i = 0; i < 40; i++) 'p$i': i,
      });
      expect((params['raw']! as String).length, kFirebaseValueMax);
      expect(params.length, kFirebaseParamsMax);
      expect(params.keys.first, 'raw');
    });

    test('names are made valid', () {
      expect(
        firebaseParams(<String, Object?>{'Plan ID': 'm', 'firebase_x': 1}),
        <String, Object>{'plan_id': 'm', 'x_firebase_x': 1},
      );
    });
  });
}
