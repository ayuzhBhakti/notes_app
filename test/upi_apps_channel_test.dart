import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:evos/services/payment_gateway.dart';

/// How the answer of PaymentsChannel.kt's `upiApps` becomes [UpiApp]s.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const MethodChannel channel = MethodChannel('com.spacewire.evos/payments');

  void answer(Object? Function(MethodCall call) handler) {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (MethodCall call) async {
      return handler(call);
    });
    addTearDown(() => TestDefaultBinaryMessengerBinding
        .instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null));
  }

  test('reads the package, the name and the icon bytes', () async {
    final Uint8List png = Uint8List.fromList(<int>[137, 80, 78, 71]);
    answer((MethodCall call) => <Map<String, Object?>>[
          <String, Object?>{
            'package': 'com.phonepe.app',
            'name': 'PhonePe',
            'icon': png,
          },
          <String, Object?>{
            'package': 'net.one97.paytm',
            'name': 'Paytm',
            'icon': null,
          },
        ]);

    final List<UpiApp> apps = await MethodChannelPaymentsPlatform().upiApps();

    expect(apps.map((UpiApp a) => a.packageName),
        <String>['com.phonepe.app', 'net.one97.paytm']);
    expect(apps.map((UpiApp a) => a.name), <String>['PhonePe', 'Paytm']);
    expect(apps.first.icon, png);
    expect(apps.last.icon, isNull);
  });

  test('an answer from an older build, with no icon key, still reads',
      () async {
    answer((MethodCall call) => <Map<String, Object?>>[
          <String, Object?>{'package': 'in.org.npci.upiapp', 'name': 'BHIM'},
        ]);

    final List<UpiApp> apps = await MethodChannelPaymentsPlatform().upiApps();

    expect(apps.single.name, 'BHIM');
    expect(apps.single.icon, isNull);
  });

  test('an empty icon is no icon', () async {
    answer((MethodCall call) => <Map<String, Object?>>[
          <String, Object?>{
            'package': 'com.phonepe.app',
            'name': 'PhonePe',
            'icon': Uint8List(0),
          },
        ]);

    final List<UpiApp> apps = await MethodChannelPaymentsPlatform().upiApps();

    expect(apps.single.icon, isNull);
  });

  test('a failure on the phone lists no app', () async {
    answer((MethodCall call) =>
        throw PlatformException(code: 'failed', details: 'upi_query_failed'));

    expect(await MethodChannelPaymentsPlatform().upiApps(), isEmpty);
  });
}
