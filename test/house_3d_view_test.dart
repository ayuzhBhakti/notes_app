import 'dart:typed_data';

import 'package:evos/house/house_3d_view.dart';
import 'package:evos/house/house_result_screen.dart';
import 'package:evos/models/onboarding.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/harness.dart';

// The 3D tab of a plot, from a plan the sample book made (what a test-mode
// build shows), in English.

void _signedIn() {
  SharedPreferences.setMockInitialValues(<String, Object>{
    'onboarding_v1': const OnboardingState(
      stage: OnboardingStage.notes,
      reviewAccount: true,
    ).encode(),
    'evos_session_v1': 'fake-session',
    'app_language_v1': 'en',
  });
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// A plan of a 30 × 40 plot with [upperFloors] floors above the ground, on
/// its 3D tab.
Future<Harness> _on3dTab(
  WidgetTester tester, {
  int upperFloors = 2,
  List<Override> overrides = const <Override>[],
}) async {
  final Harness h = await launch(tester, overrides: overrides);
  Future<void> type(String identifier, String text) =>
      tester.enterText(find.bySemanticsIdentifier(identifier), text);
  await type('house_pincode_field', '560058');
  await type('house_width_field', '30');
  await type('house_length_field', '40');
  await tester.pump();
  if (upperFloors > 0) await _tap(tester, find.text('G+$upperFloors'));
  await _tap(tester, find.text('Make the house plan'));
  await _tap(tester, find.bySemanticsIdentifier('house_3d_tab'));
  return h;
}

final Finder _view = find.bySemanticsIdentifier('house_3d_view');

House3dPainter _painter(WidgetTester tester) => tester
    .widgetList<CustomPaint>(
      find.descendant(
        of: find.byType(House3dView),
        matching: find.byType(CustomPaint),
      ),
    )
    .map((CustomPaint p) => p.painter)
    .whereType<House3dPainter>()
    .single;

void _noOverflow(WidgetTester tester) {
  // An overflow is reported as an exception: none may be pending.
  expect(tester.takeException(), isNull);
}

void main() {
  setUp(_signedIn);

  testWidgets('opens from a plan, beside Plan and Cost, and says what it is',
      (tester) async {
    final Harness h = await _on3dTab(tester);

    expect(find.text('Plan'), findsOneWidget);
    expect(find.text('Cost'), findsOneWidget);
    expect(_view, findsOneWidget);
    expect(find.textContaining('first sketch'), findsOneWidget);
    expect(find.text('Drag to turn · pinch to zoom'), findsOneWidget);
    // Sent once, as the tab opens, in the view it opens in.
    expect(
      h.recorder.events.where((String e) => e == 'House 3D Viewed'),
      hasLength(1),
    );
    expect(h.recorder.properties('House 3D Viewed'), <String, Object?>{
      'floors': 3,
      'mode': 'dollhouse',
    });
    expect(h.recorder.firebaseEvents, contains('house_3d_viewed'));

    // Back to the plan: its drawing is there as before.
    await _tap(tester, find.text('Plan'));
    expect(find.bySemanticsIdentifier('house_naksha_drawing'), findsOneWidget);
  });

  testWidgets('the floor buttons show the floors up to the one chosen',
      (tester) async {
    await _on3dTab(tester);

    // The ground floor first.
    expect(_painter(tester).boxes.every((b) => b.level == 0), isTrue);
    expect(_painter(tester).labelLevel, 0);

    await _tap(tester, find.bySemanticsIdentifier('house_3d_floor_1'));
    expect(_painter(tester).boxes.map((b) => b.level).toSet(), <int>{0, 1});
    expect(_painter(tester).labelLevel, 1);

    await _tap(tester, find.bySemanticsIdentifier('house_3d_floor_all'));
    expect(_painter(tester).boxes.map((b) => b.level).toSet(), <int>{0, 1, 2});
    expect(_painter(tester).labelLevel, 2);
  });

  testWidgets('the switch shows the house from outside, roof and all',
      (tester) async {
    await _on3dTab(tester);
    expect(find.bySemanticsIdentifier('house_3d_mode_toggle'), findsOneWidget);
    expect(_painter(tester).labels, isNotEmpty);

    await _tap(tester, find.text('Outside'));

    final House3dPainter outside = _painter(tester);
    expect(outside.labels, isEmpty);
    expect(outside.boxes, hasLength(outside.model.boxes.length));

    await _tap(tester, find.text('Inside'));
    expect(_painter(tester).labels, isNotEmpty);
  });

  // Seen on the owner's phone (2026-12-17): one drag in Outside put the
  // view back to Inside.
  testWidgets('a drag in Outside keeps it Outside', (tester) async {
    await _on3dTab(tester);
    await _tap(tester, find.text('Outside'));
    expect(_painter(tester).labels, isEmpty);

    await tester.drag(_view, const Offset(150, -40));
    await tester.pumpAndSettle();
    await tester.drag(_view, const Offset(-90, 30));
    await tester.pumpAndSettle();

    final House3dPainter after = _painter(tester);
    expect(after.labels, isEmpty, reason: 'still Outside');
    expect(after.boxes, hasLength(after.model.boxes.length));
  });

  // Outside is a look at the house, near eye level, so the front (windows,
  // entrance) shows rather than mostly the roof.
  testWidgets('Outside starts low enough to see the front of the house',
      (tester) async {
    await _on3dTab(tester);
    final double insidePitch = _painter(tester).camera.pitch;
    await _tap(tester, find.text('Outside'));

    final double outsidePitch = _painter(tester).camera.pitch;
    expect(outsidePitch, lessThan(insidePitch));
    expect(outsidePitch, lessThanOrEqualTo(0.6));
  });

  testWidgets('the view chosen is kept across tabs', (tester) async {
    final Harness h = await _on3dTab(tester);
    await _tap(tester, find.text('Outside'));
    await _tap(tester, find.text('Cost'));
    await _tap(tester, find.bySemanticsIdentifier('house_3d_tab'));

    expect(_painter(tester).labels, isEmpty);
    final List<Map<String, Object?>> sent = <Map<String, Object?>>[
      for (final (String method, Map<String, Object?> args) in h.recorder.calls)
        if (method == 'track' && args['event'] == 'House 3D Viewed')
          args['properties']! as Map<String, Object?>,
    ];
    expect(sent.map((Map<String, Object?> p) => p['mode']), <String>[
      'dollhouse',
      'outside',
    ]);
  });

  testWidgets('a drag turns the house, a double tap puts it back',
      (tester) async {
    await _on3dTab(tester);
    final House3dCamera start = _painter(tester).camera;

    await tester.drag(_view, const Offset(120, 60));
    await tester.pumpAndSettle();

    final House3dCamera turned = _painter(tester).camera;
    expect(turned.yaw, isNot(start.yaw));
    expect(turned.pitch, greaterThan(start.pitch));
    _noOverflow(tester);

    // Far past the top: held at the steepest view, not over it.
    await tester.drag(_view, const Offset(0, 2000));
    await tester.pumpAndSettle();
    expect(_painter(tester).camera.pitch, House3dCamera.maxPitch);

    await tester.tap(_view);
    await tester.pump(const Duration(milliseconds: 80));
    await tester.tap(_view);
    await tester.pumpAndSettle();
    expect(_painter(tester).camera, const House3dCamera());
  });

  testWidgets('a pinch zooms, within limits', (tester) async {
    await _on3dTab(tester);
    final Offset centre = tester.getCenter(_view);
    final TestGesture one = await tester.startGesture(centre - const Offset(20, 0));
    final TestGesture two =
        await tester.startGesture(centre + const Offset(20, 0), pointer: 7);
    await one.moveBy(const Offset(-100, 0));
    await two.moveBy(const Offset(100, 0));
    await tester.pump();
    await one.up();
    await two.up();
    await tester.pumpAndSettle();

    expect(_painter(tester).camera.zoom, greaterThan(1));
    expect(_painter(tester).camera.zoom,
        lessThanOrEqualTo(House3dCamera.maxZoom));
  });

  testWidgets('a one-floor house has no floor buttons', (tester) async {
    await _on3dTab(tester, upperFloors: 0);

    expect(_view, findsOneWidget);
    expect(find.bySemanticsIdentifier('house_3d_floor_all'), findsNothing);
  });

  testWidgets('shares the 3D view as a picture', (tester) async {
    String? sharedText;
    Uint8List? sharedPng;
    final Harness h = await _on3dTab(
      tester,
      overrides: <Override>[
        houseShareProvider.overrideWithValue(
          ({required String text, HouseShareFile? file}) async {
            sharedText = text;
            sharedPng = file?.bytes;
          },
        ),
      ],
    );

    await tester.runAsync(() async {
      await tester.tap(find.bySemanticsIdentifier('house_share_button'));
      for (int i = 0; i < 100 && sharedPng == null; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
    });
    await tester.pumpAndSettle();

    expect(sharedPng, isNotNull);
    expect(sharedPng!.sublist(1, 4), <int>[0x50, 0x4E, 0x47]);
    expect(sharedText, contains('30 × 40 ft'));
    expect(sharedText, contains('first sketch'));
    expect(h.recorder.properties('House Plan Shared'), <String, Object?>{
      'kind': 'model_3d',
    });
  });

  for (final (String name, Size size, double textScale) in <(String, Size, double)>[
    ('a 360 dp phone', const Size(360, 780), 1),
    ('a 320 × 568 phone at text size 2', const Size(320, 568), 2),
  ]) {
    testWidgets('fits $name', (tester) async {
      tester.view.physicalSize = size * 2;
      tester.view.devicePixelRatio = 2;
      tester.platformDispatcher.textScaleFactorTestValue = textScale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await _on3dTab(tester);
      _noOverflow(tester);
      expect(_view, findsOneWidget);
      expect(tester.getSize(_view).width, lessThanOrEqualTo(size.width));

      await _tap(tester, find.bySemanticsIdentifier('house_3d_floor_2'));
      await _tap(tester, find.bySemanticsIdentifier('house_3d_mode_toggle'));
      await tester.drag(_view, const Offset(-80, 30));
      await tester.pumpAndSettle();
      _noOverflow(tester);
      // The note is still there to scroll to.
      await tester.ensureVisible(find.textContaining('first sketch'));
      expect(find.textContaining('first sketch'), findsOneWidget);

      // Every switch is a single line, however big the text.
      for (final RenderParagraph text in tester
          .renderObjectList<RenderParagraph>(
            find.descendant(
              of: find.byType(House3dView),
              matching: find.byType(RichText),
            ),
          )) {
        expect(text.didExceedMaxLines, isFalse);
      }
    });
  }
}
