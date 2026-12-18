import '../l10n/app_localizations.dart';
import 'house_models.dart';

/// Every word on the house screens, in the app's language. The words live
/// in lib/l10n (all eight languages); this gathers them in the shapes the
/// screens use (lists, maps by the server's keys, templates).
class HouseStrings {
  const HouseStrings._({
    required this.tabHome,
    required this.tabHistory,
    required this.homeTitle,
    required this.homeSubtitle,
    required this.settings,
    required this.noPlansLeft,
    required this.fieldPincode,
    required this.fieldWidth,
    required this.fieldWidthHint,
    required this.fieldLength,
    required this.fieldLengthHint,
    required this.feet,
    required this.fieldFloors,
    required this.fieldQuality,
    required this.qualities,
    required this.fieldScope,
    required this.scopes,
    required this.makeNaksha,
    required this.getKharcha,
    required this.pincodeError,
    required this.sideError,
    required this.makingNakshaTitle,
    required this.makingNakshaSteps,
    required this.makingKharchaTitle,
    required this.makingKharchaSteps,
    required this.makingNote,
    required this.naksha,
    required this.kharcha,
    required this.model3dTab,
    required this.model3dInside,
    required this.model3dOutside,
    required this.model3dAllFloors,
    required this.model3dHint,
    required this.model3dLabel,
    required this.packButton,
    required this.packMaking,
    required this.packFailed,
    required this.packTitle,
    required this.packSubtitle,
    required this.packPincode,
    required this.packPlotSize,
    required this.packDate,
    required this.packFront,
    required this.packMoreSides,
    required this.packBackLeft,
    required this.packRight,
    required this.packInside,
    required this.packRooms,
    required this.packRoom,
    required this.packSize,
    required this.packArea,
    required this.packNoCost,
    required this.packPage,
    required this.floorNames,
    required this.floorAbove,
    required this.road,
    required this.change,
    required this.cancel,
    required this.usesOnePlan,
    required this.getKharchaForThis,
    required this.makeNakshaForThis,
    required this.viewNaksha,
    required this.viewKharcha,
    required this.share,
    required this.shareCaption,
    required this.noNakshaYet,
    required this.noKharchaYet,
    required this.nakshaInProgress,
    required this.nakshaFailed,
    required this.conceptNote,
    required this.estimate,
    required this.estimateRange,
    required this.estimateNote,
    required this.statArea,
    required this.statRate,
    required this.statFloors,
    required this.breakdown,
    required this.sqft,
    required this.perSqft,
    required this.lakh,
    required this.crore,
    required this.thousand,
    required this.costHeads,
    required this.rooms,
    required this.historyTitle,
    required this.historySubtitle,
    required this.historyEmptyTitle,
    required this.historyEmptyBody,
    required this.historyError,
    required this.retry,
    required this.today,
    required this.errorDailyLimit,
    required this.errorChangesUnavailable,
    required this.errorChangesFailed,
    required this.errorChangesNotApplied,
    required this.errorFailed,
    required this.errorNetwork,
    required this.errorSignedOut,
    required this.errorSubscriptionRequired,
    required this.language,
    required this.l,
  });

  final String tabHome;
  final String tabHistory;
  final String homeTitle;
  final String homeSubtitle;
  final String settings;

  final String noPlansLeft;
  final String fieldPincode;
  final String fieldWidth;
  final String fieldWidthHint;
  final String fieldLength;
  final String fieldLengthHint;
  final String feet;
  final String fieldFloors;
  final String fieldQuality;
  final Map<HouseQuality, String> qualities;
  final String fieldScope;
  final Map<HouseScope, String> scopes;
  final String makeNaksha;
  final String getKharcha;
  final String pincodeError;
  final String sideError;
  final String makingNakshaTitle;
  final List<String> makingNakshaSteps;
  final String makingKharchaTitle;
  final List<String> makingKharchaSteps;
  final String makingNote;
  final String naksha;
  final String kharcha;

  /// The 3D tab, its two views, its "every floor" choice, the line on how
  /// to turn it, and what a screen reader says for the drawing.
  final String model3dTab;
  final String model3dInside;
  final String model3dOutside;
  final String model3dAllFloors;
  final String model3dHint;
  final String model3dLabel;

  // The house pack: one PDF of the plot, made on the phone (house_pack.dart).
  final String packButton;
  final String packMaking;
  final String packFailed;
  final String packTitle;
  final String packSubtitle;
  final String packPincode;
  final String packPlotSize;
  final String packDate;
  final String packFront;
  final String packMoreSides;
  final String packBackLeft;
  final String packRight;
  final String packInside;
  final String packRooms;
  final String packRoom;
  final String packSize;
  final String packArea;
  final String packNoCost;

  /// Keeps `{n}` (this page) and `{total}` (the page count).
  final String packPage;

  /// The ground floor and the floors above it, by level.
  final List<String> floorNames;

  /// For a level past [floorNames]. `{n}` is the level.
  final String floorAbove;
  final String road;
  final String change;
  final String cancel;
  final String usesOnePlan;
  final String getKharchaForThis;
  final String makeNakshaForThis;
  final String viewNaksha;
  final String viewKharcha;
  final String share;

  /// Under a shared plan or cost. `{app}` is the app's name.
  final String shareCaption;
  final String noNakshaYet;
  final String noKharchaYet;
  final String nakshaInProgress;
  final String nakshaFailed;

  /// Under every plan: what it is, and what it is not.
  final String conceptNote;
  final String estimate;

  /// `{low}` and `{high}` are amounts.
  final String estimateRange;

  /// Under every cost: what it is, and what it is not.
  final String estimateNote;
  final String statArea;
  final String statRate;
  final String statFloors;
  final String breakdown;
  final String sqft;
  final String perSqft;
  final String lakh;
  final String crore;
  final String thousand;
  final Map<String, String> costHeads;
  final Map<String, String> rooms;
  final String historyTitle;
  final String historySubtitle;
  final String historyEmptyTitle;
  final String historyEmptyBody;
  final String historyError;
  final String retry;
  final String today;
  final String errorDailyLimit;
  final String errorChangesUnavailable;
  final String errorChangesFailed;
  final String errorChangesNotApplied;
  final String errorFailed;
  final String errorNetwork;
  final String errorSignedOut;
  final String errorSubscriptionRequired;
  final String language;

  /// Every word of the app in this language, for the plan's choices and
  /// notes (added 2026-12-17), which need no shape of their own.
  final AppLocalizations l;

  /// The house screens' words in the app's language, from lib/l10n. The
  /// templates keep `{n}`, `{app}`, `{low}` and `{high}` as they are: the
  /// screens fill them in.
  factory HouseStrings.of(AppLocalizations l) => HouseStrings._(
        tabHome: l.houseTabHome,
        tabHistory: l.houseTabHistory,
        homeTitle: l.houseHomeTitle,
        homeSubtitle: l.houseHomeSubtitle,
        settings: l.houseSettings,
        noPlansLeft: l.houseNoPlansLeft,
        fieldPincode: l.houseFieldPincode,
        fieldWidth: l.houseFieldWidth,
        fieldWidthHint: l.houseFieldWidthHint,
        fieldLength: l.houseFieldLength,
        fieldLengthHint: l.houseFieldLengthHint,
        feet: l.houseFeet,
        fieldFloors: l.houseFieldFloors,
        fieldQuality: l.houseFieldQuality,
        qualities: <HouseQuality, String>{
          HouseQuality.basic: l.houseQualityBasic,
          HouseQuality.standard: l.houseQualityStandard,
          HouseQuality.premium: l.houseQualityPremium,
        },
        fieldScope: l.houseFieldScope,
        scopes: <HouseScope, String>{
          HouseScope.full: l.houseScopeFull,
          HouseScope.structure: l.houseScopeStructure,
          HouseScope.finishing: l.houseScopeFinishing,
        },
        makeNaksha: l.houseMakeNaksha,
        getKharcha: l.houseGetKharcha,
        pincodeError: l.housePincodeError,
        sideError: l.houseSideError,
        makingNakshaTitle: l.houseMakingNakshaTitle,
        makingNakshaSteps: <String>[
          l.houseMakingNakshaStep1,
          l.houseMakingNakshaStep2,
          l.houseMakingNakshaStep3,
          l.houseMakingNakshaStep4,
        ],
        makingKharchaTitle: l.houseMakingKharchaTitle,
        makingKharchaSteps: <String>[
          l.houseMakingKharchaStep1,
          l.houseMakingKharchaStep2,
          l.houseMakingKharchaStep3,
        ],
        makingNote: l.houseMakingNote,
        naksha: l.houseNaksha,
        kharcha: l.houseKharcha,
        model3dTab: l.house3dTab,
        model3dInside: l.house3dInside,
        model3dOutside: l.house3dOutside,
        model3dAllFloors: l.house3dAllFloors,
        model3dHint: l.house3dHint,
        model3dLabel: l.house3dLabel,
        packButton: l.housePackButton,
        packMaking: l.housePackMaking,
        packFailed: l.housePackFailed,
        packTitle: l.housePackTitle,
        packSubtitle: l.housePackSubtitle,
        packPincode: l.housePackPincode,
        packPlotSize: l.housePackPlotSize,
        packDate: l.housePackDate,
        packFront: l.housePackFront,
        packMoreSides: l.housePackMoreSides,
        packBackLeft: l.housePackBackLeft,
        packRight: l.housePackRight,
        packInside: l.housePackInside,
        packRooms: l.housePackRooms,
        packRoom: l.housePackRoom,
        packSize: l.housePackSize,
        packArea: l.housePackArea,
        packNoCost: l.housePackNoCost,
        packPage: l.housePackPage('{n}', '{total}'),
        floorNames: <String>[
          l.houseFloor0,
          l.houseFloor1,
          l.houseFloor2,
          l.houseFloor3,
        ],
        floorAbove: l.houseFloorAbove('{n}'),
        road: l.houseRoad,
        change: l.houseChange,
        cancel: l.cancel,
        usesOnePlan: l.houseUsesOnePlan,
        getKharchaForThis: l.houseGetKharchaForThis,
        makeNakshaForThis: l.houseMakeNakshaForThis,
        viewNaksha: l.houseViewNaksha,
        viewKharcha: l.houseViewKharcha,
        share: l.houseShare,
        shareCaption: l.houseShareCaption('{app}'),
        noNakshaYet: l.houseNoNakshaYet,
        noKharchaYet: l.houseNoKharchaYet,
        nakshaInProgress: l.houseNakshaInProgress,
        nakshaFailed: l.houseNakshaFailed,
        conceptNote: l.houseConceptNote,
        estimate: l.houseEstimate,
        estimateRange: l.houseEstimateRange('{low}', '{high}'),
        estimateNote: l.houseEstimateNote,
        statArea: l.houseStatArea,
        statRate: l.houseStatRate,
        statFloors: l.houseStatFloors,
        breakdown: l.houseBreakdown,
        sqft: l.houseSqft,
        perSqft: l.housePerSqft,
        lakh: l.houseLakh,
        crore: l.houseCrore,
        thousand: l.houseThousand,
        costHeads: <String, String>{
          'cement': l.houseCostCement,
          'steel': l.houseCostSteel,
          'sand': l.houseCostSand,
          'bricks': l.houseCostBricks,
          'labour': l.houseCostLabour,
          'flooring': l.houseCostFlooring,
          'doors_windows': l.houseCostDoorsWindows,
          'electrical': l.houseCostElectrical,
          'plumbing': l.houseCostPlumbing,
          'paint': l.houseCostPaint,
        },
        // The server's room kinds (`PlanRoom.type`), named in the app's
        // language. A kind added on the server later still draws, as its
        // own word (see [roomName]).
        rooms: <String, String>{
          'living': l.houseRoomLiving,
          'dining': l.houseRoomDining,
          'kitchen': l.houseRoomKitchen,
          'bedroom': l.houseRoomBedroom,
          'master_bedroom': l.houseRoomMasterBedroom,
          'toilet': l.houseRoomToilet,
          'pooja': l.houseRoomPooja,
          'parking': l.houseRoomParking,
          'store': l.houseRoomStore,
          'utility': l.houseRoomUtility,
          'balcony': l.houseRoomBalcony,
          'study': l.houseRoomStudy,
          'lounge': l.houseRoomLounge,
          'shop': l.houseRoomShop,
          'stairs': l.houseRoomStairs,
          'other': l.houseRoomOther,
          // From the no-AI planner (house_plan_v2.ts), 2026-12-17.
          'passage': l.houseRoomPassage,
          'porch': l.houseRoomPorch,
          'dress': l.houseRoomDress,
          'open_space': l.houseRoomOpenSpace,
          'garden': l.houseRoomGarden,
          'terrace': l.houseRoomTerrace,
        },
        historyTitle: l.houseHistoryTitle,
        historySubtitle: l.houseHistorySubtitle,
        historyEmptyTitle: l.houseHistoryEmptyTitle,
        historyEmptyBody: l.houseHistoryEmptyBody,
        historyError: l.houseHistoryError,
        retry: l.retry,
        today: l.houseToday,
        errorDailyLimit: l.houseErrorDailyLimit,
        errorChangesUnavailable: l.houseErrorChangesUnavailable,
        errorChangesFailed: l.houseErrorChangesFailed,
        errorChangesNotApplied: l.houseErrorChangesNotApplied,
        errorFailed: l.houseErrorFailed,
        errorNetwork: l.houseErrorNetwork,
        errorSignedOut: l.houseErrorSignedOut,
        errorSubscriptionRequired: l.houseErrorSubscriptionRequired,
        language: l.language,
        l: l,
      );

  /// "3 plans left today", with one plan read as one in every language.
  String plansLeft(int n) => l.housePlansLeft(n);

  /// The name of a floor, by level.
  String floorName(int level) => level < floorNames.length
      ? floorNames[level]
      : floorAbove.replaceFirst('{n}', '$level');

  /// A room's label: its own name, the kind's name in this language, or, for
  /// a kind this version does not know, the server's word made readable.
  String roomName(PlanRoom room) =>
      room.name ?? rooms[room.type] ?? room.type.replaceAll('_', ' ');

  /// A plan note (`PlanNote.code` from the server) in this language; null
  /// for a code this version does not know, which is then not shown.
  String? noteText(PlanNote note) {
    final String subject = note.subject ?? '';
    return switch (note.code) {
      'bedrooms_short' => l.houseNoteBedroomsShort,
      'room_dropped' => l.houseNoteRoomDropped(
          subject == 'pooja' ? l.housePoojaRoom : rooms[subject] ?? subject.replaceAll('_', ' '),
        ),
      'parking_reduced' => l.houseNoteParkingReduced,
      'vastu_not_met' => l.houseNoteVastu(vastuRule(subject)),
      'no_passage' => l.houseNoteNoPassage,
      'upper_floor_unplanned' => l.houseNoteUpperUnplanned,
      _ => null,
    };
  }

  /// A Vastu rule (`VastuRule` in `house_v2_checks.ts`) in this language.
  String vastuRule(String rule) => switch (rule) {
        'kitchen_se' => l.houseVastuKitchenSe,
        'master_sw' => l.houseVastuMasterSw,
        'pooja_ne' => l.houseVastuPoojaNe,
        'no_toilet_ne' => l.houseVastuNoToiletNe,
        'stairs_sw' => l.houseVastuStairsSw,
        _ => rule.replaceAll('_', ' '),
      };

  /// The label of a toilets choice.
  String toiletChoice(String value) => switch (value) {
        'common' => l.houseToiletCommon,
        'one_attached' => l.houseToiletOneAttached,
        _ => l.houseToiletAllAttached,
      };

  /// The label of a parking choice.
  String parkingChoice(String value) => switch (value) {
        'none' => l.houseParkingNone,
        'bike' => l.houseParkingBike,
        'car1' => l.houseParkingCar1,
        _ => l.houseParkingCar2,
      };

  /// The name of a facing (N, E, S, W).
  String facingName(String value) => switch (value) {
        'N' => l.houseFacingN,
        'E' => l.houseFacingE,
        'S' => l.houseFacingS,
        _ => l.houseFacingW,
      };

  /// The label of a yes/no choice.
  String flagName(String flag) => switch (flag) {
        'pooja' => l.housePoojaRoom,
        'balcony' => l.houseRoomBalcony,
        'study' => l.houseRoomStudy,
        'shop' => l.houseRoomShop,
        _ => l.houseChoiceVastu,
      };

  String costHead(String key) => costHeads[key] ?? key.replaceAll('_', ' ');

  /// Rupees the way they are said: ₹22.8 लाख, ₹1.25 crore, ₹85 हज़ार.
  String money(int rupees) {
    String trimmed(double value) {
      final String text = value.toStringAsFixed(value >= 100 ? 0 : 2);
      return text.contains('.')
          ? text.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '')
          : text;
    }

    if (rupees >= 10000000) return '₹${trimmed(rupees / 10000000)} $crore';
    if (rupees >= 100000) return '₹${trimmed(rupees / 100000)} $lakh';
    if (rupees >= 1000) return '₹${trimmed(rupees / 1000)} $thousand';
    return '₹$rupees';
  }
}

/// 1200 as 1,200 and 120000 as 1,20,000, the way amounts are written in
/// India.
String groupedIndian(int value) {
  final String digits = value.toString();
  if (digits.length <= 3) return digits;
  final String lastThree = digits.substring(digits.length - 3);
  final String rest = digits.substring(0, digits.length - 3);
  final StringBuffer out = StringBuffer();
  for (int i = 0; i < rest.length; i++) {
    if (i > 0 && (rest.length - i).isEven) out.write(',');
    out.write(rest[i]);
  }
  return '$out,$lastThree';
}
