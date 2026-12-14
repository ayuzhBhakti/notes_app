import 'package:evos/models/update_policy.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('UpdatePolicy.fromConfig', () {
    test('reads both values', () {
      final UpdatePolicy policy = UpdatePolicy.fromConfig(<String, String>{
        'update_min_version_code': '12',
        'update_flexible_enabled': 'true',
      });

      expect(policy.minVersionCode, 12);
      expect(policy.flexibleEnabled, isTrue);
    });

    test('defaults to nothing forced and flexible off when rows are missing',
        () {
      final UpdatePolicy policy =
          UpdatePolicy.fromConfig(const <String, String>{});

      expect(policy.minVersionCode, 0);
      expect(policy.flexibleEnabled, isFalse);
    });

    test('counts a bad or negative number as 0', () {
      for (final String bad in <String>['', 'abc', '1.5', '-3', ' ']) {
        final UpdatePolicy policy = UpdatePolicy.fromConfig(
          <String, String>{'update_min_version_code': bad},
        );
        expect(policy.minVersionCode, 0, reason: 'for "$bad"');
      }
    });

    test('tolerates whitespace and letter case', () {
      final UpdatePolicy policy = UpdatePolicy.fromConfig(<String, String>{
        'update_min_version_code': ' 7 ',
        'update_flexible_enabled': ' TRUE ',
      });

      expect(policy.minVersionCode, 7);
      expect(policy.flexibleEnabled, isTrue);
    });

    test('anything but true leaves flexible off', () {
      for (final String value in <String>['false', '1', 'yes', '']) {
        final UpdatePolicy policy = UpdatePolicy.fromConfig(
          <String, String>{'update_flexible_enabled': value},
        );
        expect(policy.flexibleEnabled, isFalse, reason: 'for "$value"');
      }
    });
  });
}
