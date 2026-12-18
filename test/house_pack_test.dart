import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:evos/house/house_models.dart';
import 'package:evos/house/house_pack.dart';
import 'package:evos/house/house_pack_pages.dart';
import 'package:evos/house/house_result_screen.dart';
import 'package:evos/house/house_sample.dart';
import 'package:evos/house/house_strings.dart';
import 'package:evos/house/naksha_view.dart';
import 'package:evos/l10n/app_localizations.dart';
import 'package:evos/models/onboarding.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/harness.dart';

// The house pack: one PDF of a plot, made on the phone (lib/house/
// house_pack.dart, house_pack_pages.dart). Its pages in every language, the
// PDF it makes, and the button on the plot's screen, in test mode with the
// sample plans.

HouseStrings _strings(String language) =>
    HouseStrings.of(lookupAppLocalizations(Locale(language)));

final HouseStrings _english = _strings('en');

const List<String> _languages = <String>[
  'en',
  'hi',
  'hi_Latn',
  'mr',
  'ta',
  'te',
  'kn',
  'ml',
];

HouseStrings _stringsFor(String code) {
  if (code == 'hi_Latn') {
    return HouseStrings.of(
      lookupAppLocalizations(
        const Locale.fromSubtags(languageCode: 'hi', scriptCode: 'Latn'),
      ),
    );
  }
  return _strings(code);
}

/// A plot the sample book planned (what a test-mode build shows), with its
/// cost when [withCost].
HouseSession _sample({
  int upperFloors = 1,
  int width = 30,
  int length = 40,
  bool withCost = true,
}) {
  final HouseSampleBook book = HouseSampleBook();
  final HouseSession planned = book
      .makeNaksha(
        form: HouseForm(
          pincode: '560058',
          widthFt: width,
          lengthFt: length,
          upperFloors: upperFloors,
          quality: HouseQuality.standard,
          scope: HouseScope.full,
        ),
      )
      .session;
  return withCost ? book.makeKharcha(sessionId: planned.id).session : planned;
}

/// The server's own reply (test/fixtures), made by the packer: 20 × 30, G+1.
HouseSession _fixture() => HouseResult.fromJson(
      jsonDecode(File('test/fixtures/house_reply.json').readAsStringSync()),
    )!.session;

HousePackLayout _layout(HouseSession session, HouseStrings strings) =>
    HousePackLayout(
      session: session,
      naksha: session.naksha!,
      strings: strings,
      appName: 'Ghar AI',
      date: DateTime(2026, 12, 17),
    );

String _latin(Uint8List bytes) => latin1.decode(bytes);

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

final Finder _packButton = find.bySemanticsIdentifier('house_pack_button');

/// A G+1 plan of a 30 × 40 plot, on its Plan tab, with its cost worked out
/// when [withCost].
Future<Harness> _withPlan(
  WidgetTester tester, {
  bool withCost = true,
  List<Override> overrides = const <Override>[],
}) async {
  final Harness h = await launch(tester, overrides: overrides);
  Future<void> type(String identifier, String text) =>
      tester.enterText(find.bySemanticsIdentifier(identifier), text);
  await type('house_pincode_field', '560058');
  await type('house_width_field', '30');
  await type('house_length_field', '40');
  await tester.pump();
  await _tap(tester, find.text('G+1'));
  await _tap(tester, find.text('Make the house plan'));
  if (withCost) {
    await _tap(tester, find.bySemanticsIdentifier('house_kharcha_for_this'));
    await _tap(tester, find.text('Plan'));
  }
  return h;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('the pages', () {
    test('are a cover, two more sides, one per floor and the cost', () {
      for (int floors = 0; floors <= 3; floors++) {
        expect(
          _layout(_sample(upperFloors: floors), _english).pageCount,
          2 + floors + 1 + 1,
        );
        expect(
          _layout(_sample(upperFloors: floors, withCost: false), _english)
              .pageCount,
          2 + floors + 1,
        );
      }
      expect(_layout(_fixture(), _english).pageCount, 2 + 2 + 1);
    });

    test("list each floor's rooms as the plan has them", () {
      final HouseSession session = _sample(upperFloors: 2);
      for (final PlanFloor floor in session.naksha!.floors) {
        final List<HousePackRoomRow> rows = housePackRooms(floor, _english);
        expect(rows.length, floor.rooms.length);
        for (int i = 0; i < rows.length; i++) {
          final PlanRoom room = floor.rooms[i];
          expect(rows[i].name, _english.roomName(room));
          expect(
            rows[i].size,
            '${feetLabel(room.width)} × ${feetLabel(room.depth)}',
          );
          expect(
            rows[i].area,
            '${(room.width * room.depth).round()} ${_english.sqft}',
          );
        }
      }
      // The server's own plan, room by room.
      final PlanFloor ground = _fixture().naksha!.floors.first;
      expect(
        housePackRooms(ground, _english).map((HousePackRoomRow r) => r.name),
        ground.rooms.map(_english.roomName),
      );
    });

    test('write half feet and group large areas the Indian way', () {
      const PlanFloor floor = PlanFloor(
        level: 0,
        rooms: <PlanRoom>[
          PlanRoom(type: 'living', x: 0, y: 0, width: 13.5, depth: 10),
          PlanRoom(type: 'shop', x: 0, y: 10, width: 40, depth: 30),
        ],
        doors: <PlanDoor>[],
      );
      final List<HousePackRoomRow> rows = housePackRooms(floor, _english);
      expect(rows.first.size, "13'6\" × 10'");
      expect(rows.first.area, '135 sq ft');
      expect(rows.last.area, '1,200 sq ft');
    });

    test('fit their A4 sheet in every language, for every plan', () {
      final List<HouseSession> plans = <HouseSession>[
        _sample(upperFloors: 0),
        _sample(upperFloors: 3),
        _sample(upperFloors: 2, withCost: false),
        // Long and narrow: the plan drawing is tall.
        _sample(upperFloors: 1, width: 20, length: 60),
        _fixture(),
      ];
      for (final String code in _languages) {
        final HouseStrings strings = _stringsFor(code);
        for (final HouseSession plan in plans) {
          final HousePackLayout layout = _layout(plan, strings);
          for (int i = 0; i < layout.pageCount; i++) {
            final ui.PictureRecorder recorder = ui.PictureRecorder();
            final bool fits = layout.paintPage(Canvas(recorder), i);
            recorder.endRecording().dispose();
            expect(
              fits,
              isTrue,
              reason: '$code, ${plan.form.floorsLabel} '
                  '${plan.form.widthFt}x${plan.form.lengthFt}, page ${i + 1}',
            );
          }
        }
      }
    });

    test('are named after the plot', () {
      expect(housePackFileName(_sample().form), 'GharAI_560058_30x40.pdf');
      final HouseForm odd = HouseForm(
        pincode: '56 00/58',
        widthFt: 20,
        lengthFt: 60,
        upperFloors: 0,
        quality: HouseQuality.basic,
        scope: HouseScope.full,
      );
      expect(housePackFileName(odd), 'GharAI_560058_20x60.pdf');
    });
  });

  group('the PDF', () {
    testWidgets('is a whole PDF with one A4 picture per page', (tester) async {
      for (final (int floors, bool withCost) in <(int, bool)>[
        (3, true),
        (0, false),
      ]) {
        final HouseSession session =
            _sample(upperFloors: floors, withCost: withCost);
        final HousePack pack = (await tester.runAsync(
          () => makeHousePack(session: session, strings: _english),
        ))!;
        final String text = _latin(pack.bytes);
        final int expected = 2 + floors + 1 + (withCost ? 1 : 0);

        expect(text.startsWith('%PDF-'), isTrue);
        expect(text.endsWith('%%EOF\n'), isTrue);
        expect(pack.pageCount, expected);
        expect(RegExp(r'/Type /Page\b(?!s)').allMatches(text).length, expected);
        expect(text, contains('/Count $expected'));
        expect(
          RegExp(r'/Width 1240 /Height 1754 ').allMatches(text).length,
          expected,
        );
        expect(pack.fileName, 'GharAI_560058_30x40.pdf');
        // Under the 3 MB a G+3 plot is allowed.
        expect(pack.bytes.length, lessThan(3 * 1024 * 1024));
      }
    });

    testWidgets('refuses a plot with no plan', (tester) async {
      final HouseSampleBook book = HouseSampleBook();
      final HouseSession costOnly = book
          .makeKharcha(
            form: const HouseForm(
              pincode: '560058',
              widthFt: 30,
              lengthFt: 40,
              upperFloors: 0,
              quality: HouseQuality.basic,
              scope: HouseScope.full,
            ),
          )
          .session;
      await expectLater(
        makeHousePack(session: costOnly, strings: _english),
        throwsStateError,
      );
    });
  });

  group('the button', () {
    setUp(_signedIn);

    testWidgets('shares the pack as a PDF, in test mode', (tester) async {
      String? sharedText;
      HouseShareFile? shared;
      final Harness h = await _withPlan(
        tester,
        overrides: <Override>[
          houseShareProvider.overrideWithValue(
            ({required String text, HouseShareFile? file}) async {
              sharedText = text;
              shared = file;
            },
          ),
        ],
      );

      expect(find.text('Share house pack (PDF)'), findsOneWidget);
      await tester.ensureVisible(_packButton);
      await tester.pumpAndSettle();
      await tester.runAsync(() async {
        await tester.tap(_packButton);
        // Drawing the pages is real work, off the test's fake clock.
        for (int i = 0; i < 300 && shared == null; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 20));
        }
      });
      await tester.pumpAndSettle();

      expect(shared, isNotNull);
      expect(shared!.mimeType, 'application/pdf');
      expect(shared!.name, 'GharAI_560058_30x40.pdf');
      expect(_latin(shared!.bytes.sublist(0, 5)), '%PDF-');
      expect(sharedText, contains('30 × 40 ft'));
      expect(sharedText, contains('first sketch'));
      final Map<String, Object?> event =
          h.recorder.properties('House Pack Shared');
      expect(event['floors'], 2);
      expect(event['pages'], 2 + 2 + 1);
      expect(event['with_cost'], isTrue);
      expect(event['ms'], isA<int>());
      expect(h.recorder.firebaseEvents, contains('house_pack_shared'));
      // Ready for another.
      expect(find.text('Share house pack (PDF)'), findsOneWidget);
    });

    testWidgets('is on the 3D tab too, and works without a cost',
        (tester) async {
      HouseShareFile? shared;
      final Harness h = await _withPlan(
        tester,
        withCost: false,
        overrides: <Override>[
          houseShareProvider.overrideWithValue(
            ({required String text, HouseShareFile? file}) async {
              shared = file;
            },
          ),
        ],
      );
      await _tap(tester, find.bySemanticsIdentifier('house_3d_tab'));
      await tester.ensureVisible(_packButton);
      await tester.pumpAndSettle();
      await tester.runAsync(() async {
        await tester.tap(_packButton);
        for (int i = 0; i < 300 && shared == null; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 20));
        }
      });
      await tester.pumpAndSettle();

      expect(shared?.mimeType, 'application/pdf');
      expect(h.recorder.properties('House Pack Shared')['pages'], 2 + 2);
      expect(h.recorder.properties('House Pack Shared')['with_cost'], isFalse);
    });

    testWidgets('says so when the pack cannot be shared', (tester) async {
      bool asked = false;
      final Harness h = await _withPlan(
        tester,
        overrides: <Override>[
          houseShareProvider.overrideWithValue(
            ({required String text, HouseShareFile? file}) async {
              asked = true;
              throw StateError('no share sheet');
            },
          ),
        ],
      );
      await tester.ensureVisible(_packButton);
      await tester.pumpAndSettle();
      await tester.runAsync(() async {
        await tester.tap(_packButton);
        for (int i = 0; i < 300 && !asked; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 20));
        }
      });
      await tester.pump();

      expect(
        find.text('The house pack could not be made. Please try again.'),
        findsOneWidget,
      );
      await tester.pumpAndSettle();
      // The button is back, for another try.
      expect(find.text('Share house pack (PDF)'), findsOneWidget);
      // Made on the phone: none of the day's plans was used for it.
      expect(h.backend.houses.quota.used, 1);
    });

    for (final (String name, Size size, double textScale)
        in <(String, Size, double)>[
      ('a 360 dp phone', const Size(360, 780), 1),
      ('a 360 dp phone at text size 2', const Size(360, 780), 2),
      ('a 320 × 568 phone at text size 2', const Size(320, 568), 2),
    ]) {
      testWidgets('fits $name', (tester) async {
        tester.view.physicalSize = size * 2;
        tester.view.devicePixelRatio = 2;
        tester.platformDispatcher.textScaleFactorTestValue = textScale;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

        await _withPlan(tester);
        await tester.ensureVisible(_packButton);
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(tester.getSize(_packButton).width, lessThanOrEqualTo(size.width));
      });
    }
  });
}
