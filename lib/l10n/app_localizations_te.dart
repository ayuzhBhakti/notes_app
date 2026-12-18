// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Telugu (`te`).
class AppLocalizationsTe extends AppLocalizations {
  AppLocalizationsTe([String locale = 'te']) : super(locale);

  @override
  String get continueLabel => 'కొనసాగించండి';

  @override
  String get cancel => 'రద్దు చేయండి';

  @override
  String get close => 'మూసివేయండి';

  @override
  String get retry => 'మళ్లీ ప్రయత్నించండి';

  @override
  String get languageTitle => 'మీ భాషను ఎంచుకోండి';

  @override
  String get languageSubtitle => 'Choose your language';

  @override
  String get language => 'భాష';

  @override
  String bootstrapFailed(String app) {
    return '$app ప్రారంభం కాలేదు';
  }

  @override
  String phoneWelcome(String app) {
    return '$app కి స్వాగతం';
  }

  @override
  String get phoneSubtitle =>
      'సైన్ ఇన్ చేయడానికి లేదా కొత్త ఖాతా తెరవడానికి మీ మొబైల్ నంబర్ నమోదు చేయండి.';

  @override
  String get phoneLabel => 'మొబైల్ నంబర్';

  @override
  String get phoneTestMode => 'టెస్ట్ మోడ్: SMS పంపబడదు.';

  @override
  String get sendCode => 'కోడ్ పంపండి';

  @override
  String get phoneSmsNote => 'మేము SMS ద్వారా 6 అంకెల కోడ్ పంపుతాము.';

  @override
  String get phoneEmpty => 'మీ మొబైల్ నంబర్ నమోదు చేయండి.';

  @override
  String get phoneInvalidIndia => 'సరైన 10 అంకెల మొబైల్ నంబర్ నమోదు చేయండి.';

  @override
  String get phoneInvalidOther => 'సరైన మొబైల్ నంబర్ నమోదు చేయండి.';

  @override
  String countryLabel(String country, String code) {
    return 'దేశం: $country, +$code';
  }

  @override
  String get countryTitle => 'మీ దేశాన్ని ఎంచుకోండి';

  @override
  String get countrySearchHint => 'దేశం లేదా కోడ్ వెతకండి';

  @override
  String countryNoMatch(String query) {
    return '\"$query\" కి సరిపోయే దేశం లేదు.';
  }

  @override
  String get changeNumber => 'నంబర్ మార్చండి';

  @override
  String get otpTitle => 'కోడ్ నమోదు చేయండి';

  @override
  String otpSentTo(String phone) {
    return '$phone కి SMS ద్వారా పంపాము';
  }

  @override
  String otpResendIn(String time) {
    return '$time లో మళ్లీ పంపండి';
  }

  @override
  String get otpResend => 'కోడ్ మళ్లీ పంపండి';

  @override
  String otpTestMode(String code) {
    return 'టెస్ట్ మోడ్: SMS పంపబడదు. కోడ్ $code.';
  }

  @override
  String get verify => 'ధృవీకరించండి';

  @override
  String get otpFieldLabel => '6 అంకెల కోడ్';

  @override
  String get legalConsentLead => 'కొనసాగడం ద్వారా మీరు మా ';

  @override
  String get termsOfService => 'సేవా నిబంధనలు';

  @override
  String get legalAnd => ' మరియు ';

  @override
  String get privacyPolicy => 'గోప్యతా విధానం';

  @override
  String get legalConsentTail => ' అంగీకరిస్తున్నారు.';

  @override
  String get refundPolicy => 'రీఫండ్ విధానం';

  @override
  String get cancellationPolicy => 'రద్దు విధానం';

  @override
  String logoLabel(String app) {
    return '$app లోగో';
  }

  @override
  String paywallUnlock(String app) {
    return '$app అన్‌లాక్ చేయండి';
  }

  @override
  String get paywallFeaturePlan => 'ఇంటి ప్లాన్';

  @override
  String get paywallFeatureCost => 'ఖర్చు అంచనా';

  @override
  String get paywallFeatureShare => 'సేవ్ చేసి పంపండి';

  @override
  String get paywallFeatureCancel => 'ఎప్పుడైనా రద్దు చేయండి';

  @override
  String paywallPayNow(String trial) {
    return 'ఇప్పుడే $trial చెల్లించండి';
  }

  @override
  String get paywallUpiSelect => 'UPI యాప్ ఎంచుకోండి';

  @override
  String get paywallUpiSheetTitle => 'UPI AutoPay తో చెల్లించండి';

  @override
  String get payingWith => 'చెల్లింపు దీనితో';

  @override
  String autoPayMonth(String recurring) {
    return 'తర్వాత $recurring/నెల UPI AutoPay ద్వారా · ఎప్పుడైనా రద్దు చేయవచ్చు';
  }

  @override
  String autoPayWeek(String recurring) {
    return 'తర్వాత $recurring/వారం UPI AutoPay ద్వారా · ఎప్పుడైనా రద్దు చేయవచ్చు';
  }

  @override
  String priceLabelMonth(String trial, String recurring) {
    return 'ఈరోజు $trial, తర్వాత నెలకు $recurring';
  }

  @override
  String priceLabelWeek(String trial, String recurring) {
    return 'ఈరోజు $trial, తర్వాత వారానికి $recurring';
  }

  @override
  String get paywallTestMode => 'టెస్ట్ మోడ్: డబ్బు కట్ అవ్వదు.';

  @override
  String ratingLabel(String value, String caption) {
    return '5 కి $value రేటింగ్. $caption';
  }

  @override
  String get previewVideoLabel => 'ప్రివ్యూ వీడియో';

  @override
  String get payOpeningUpi => 'మీ UPI యాప్ తెరుచుకుంటోంది';

  @override
  String payOpeningApp(String app) {
    return '$app తెరుచుకుంటోంది';
  }

  @override
  String get payConfirming => 'మీ చెల్లింపును నిర్ధారిస్తున్నాం';

  @override
  String get payPreparing => 'మీ చెల్లింపు సిద్ధమవుతోంది';

  @override
  String get payKeepOpen =>
      'దీనికి కొన్ని సెకన్లు పడుతుంది. దయచేసి యాప్ తెరిచే ఉంచండి.';

  @override
  String get noUpiApp =>
      'ఈ ఫోన్‌లో UPI యాప్ ఏదీ లేదు. PhonePe, Google Pay, Paytm లేదా BHIM ఇన్‌స్టాల్ చేసి తిరిగి రండి.';

  @override
  String get errNetwork => 'సర్వర్‌ను చేరుకోలేకపోయాం.';

  @override
  String get errNetworkHint => 'కనెక్షన్ చెక్ చేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get errTooMany => 'చాలా సార్లు ప్రయత్నించారు.';

  @override
  String get errTooManyHint => 'ఒక నిమిషం ఆగి మళ్లీ ప్రయత్నించండి.';

  @override
  String get errWrongCode => 'ఈ కోడ్ సరైనది కాదు, లేదా దాని గడువు ముగిసింది.';

  @override
  String get errWrongCodeHint => 'SMS చూడండి, లేదా కొత్త కోడ్ అడగండి.';

  @override
  String get errSignedOut => 'మీరు లాగ్ అవుట్ అయ్యారు. మళ్లీ సైన్ ఇన్ చేయండి.';

  @override
  String get errCountry => 'ఈ దేశానికి ఇంకా కోడ్ పంపలేము.';

  @override
  String get errCountryHint => 'భారతీయ మొబైల్ నంబర్ వాడండి.';

  @override
  String get errAlreadySubscribed =>
      'మీ సబ్‌స్క్రిప్షన్ ఇప్పటికే యాక్టివ్‌గా ఉంది.';

  @override
  String get errPlanChanged => 'ధర మారింది. దయచేసి చూసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get errServer => 'మా వైపు ఏదో తప్పు జరిగింది. మళ్లీ ప్రయత్నించండి.';

  @override
  String errCodeHint(String code) {
    return 'ఎర్రర్ కోడ్: $code';
  }

  @override
  String get errUpiUnavailable => 'ఆ UPI యాప్ తెరుచుకోలేదు.';

  @override
  String get errUpiUnavailableHint => 'వేరే UPI యాప్ ఎంచుకోండి.';

  @override
  String get errDeclined => 'చెల్లింపు జరగలేదు.';

  @override
  String get errDeclinedHint =>
      'డబ్బు ఏమీ కట్ కాలేదు. మళ్లీ ప్రయత్నించండి, లేదా వేరే UPI యాప్ వాడండి.';

  @override
  String get errPending => 'మీ చెల్లింపును ఇంకా నిర్ధారిస్తున్నాం.';

  @override
  String get errPendingHint =>
      'దీనికి ఒక నిమిషం పట్టవచ్చు. చెల్లింపు జరిగితే, మీరు ఆటోమేటిక్‌గా లోపలికి వెళ్తారు.';

  @override
  String get errSlowNetworkHint =>
      'కనెక్షన్ చెక్ చేసి మళ్లీ ప్రయత్నించండి. డబ్బు ఏమీ కట్ కాలేదు.';

  @override
  String get errUnsupported => 'ఈ ఫోన్‌లో చెల్లింపులు అందుబాటులో లేవు.';

  @override
  String get errGeneric => 'ఏదో తప్పు జరిగింది.';

  @override
  String get profileTitle => 'ప్రొఫైల్';

  @override
  String get account => 'ఖాతా';

  @override
  String aboutApp(String app) {
    return '$app గురించి';
  }

  @override
  String get aboutSubtitle => 'మమ్మల్ని సంప్రదించండి, నిబంధనలు, విధానాలు';

  @override
  String get logOut => 'లాగ్ అవుట్';

  @override
  String get logOutTitle => 'లాగ్ అవుట్ చేయాలా?';

  @override
  String get logOutBody =>
      'మీ ప్లాన్‌లు, ఖర్చులు మీ నంబర్‌తో సేవ్ అయ్యాయి. మళ్లీ సైన్ ఇన్ చేసినప్పుడు ఇక్కడే ఉంటాయి.';

  @override
  String get signedIn => 'సైన్ ఇన్ అయ్యారు';

  @override
  String get callUs => 'మాకు కాల్ చేయండి';

  @override
  String get emailUs => 'మాకు ఈమెయిల్ చేయండి';

  @override
  String appVersion(String version, String build) {
    return 'వెర్షన్ $version ($build)';
  }

  @override
  String get houseTabHome => 'హోమ్';

  @override
  String get houseTabHistory => 'హిస్టరీ';

  @override
  String get houseHomeTitle => 'ఇంటి ప్లాన్';

  @override
  String get houseHomeSubtitle =>
      'మీ ప్లాట్ వివరాలు నింపండి, ప్లాన్ మరియు ఖర్చు పొందండి';

  @override
  String get houseSettings => 'సెట్టింగ్‌లు';

  @override
  String housePlansLeft(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'ఈరోజు ఇంకా $n ప్లాన్‌లు',
      one: 'ఈరోజు ఇంకా 1 ప్లాన్',
    );
    return '$_temp0';
  }

  @override
  String get houseNoPlansLeft => 'ఈరోజు పరిమితి ముగిసింది';

  @override
  String get houseFieldPincode => 'కట్టే స్థలం (పిన్‌కోడ్)';

  @override
  String get houseFieldWidth => 'ముందు వెడల్పు';

  @override
  String get houseFieldWidthHint => 'రోడ్డు వైపు';

  @override
  String get houseFieldLength => 'ప్లాట్ లోతు';

  @override
  String get houseFieldLengthHint => 'రోడ్డు నుండి వెనుక వరకు';

  @override
  String get houseFeet => 'ft';

  @override
  String get houseFieldFloors => 'ఎన్ని అంతస్తులు';

  @override
  String get houseFieldQuality => 'నిర్మాణ నాణ్యత';

  @override
  String get houseQualityBasic => 'బేసిక్';

  @override
  String get houseQualityStandard => 'స్టాండర్డ్';

  @override
  String get houseQualityPremium => 'ప్రీమియం';

  @override
  String get houseFieldScope => 'ఏమి కట్టిస్తున్నారు';

  @override
  String get houseScopeFull => 'పూర్తి ఇల్లు';

  @override
  String get houseScopeStructure => 'నిర్మాణం మాత్రమే';

  @override
  String get houseScopeFinishing => 'ఫినిషింగ్ మాత్రమే';

  @override
  String get houseMakeNaksha => 'ఇంటి ప్లాన్ చేయండి';

  @override
  String get houseGetKharcha => 'నిర్మాణ ఖర్చు తెలుసుకోండి';

  @override
  String get housePincodeError => 'సరైన 6 అంకెల పిన్‌కోడ్ రాయండి';

  @override
  String get houseSideError => '10 నుండి 200 మధ్య పూర్ణ సంఖ్య రాయండి';

  @override
  String get houseMakingNakshaTitle => 'మీ ఇంటి ప్లాన్ తయారవుతోంది…';

  @override
  String get houseMakingNakshaStep1 => 'ప్లాట్ కొలతలు చూస్తున్నాం';

  @override
  String get houseMakingNakshaStep2 => 'గదులను ఎంచుకుంటున్నాం';

  @override
  String get houseMakingNakshaStep3 => 'గదులను ప్లాట్‌లో అమరుస్తున్నాం';

  @override
  String get houseMakingNakshaStep4 => 'తలుపులు పెడుతున్నాం';

  @override
  String get houseMakingKharchaTitle => 'ఖర్చు లెక్కిస్తున్నాం…';

  @override
  String get houseMakingKharchaStep1 => 'మొత్తం విస్తీర్ణం లెక్కిస్తున్నాం';

  @override
  String get houseMakingKharchaStep2 => 'రేటు వేస్తున్నాం';

  @override
  String get houseMakingKharchaStep3 => 'ఖర్చును భాగాలుగా విభజిస్తున్నాం';

  @override
  String get houseMakingNote =>
      'దీనికి సుమారు ఒక నిమిషం పట్టవచ్చు. దయచేసి స్క్రీన్ తెరిచే ఉంచండి.';

  @override
  String get houseNaksha => 'ప్లాన్';

  @override
  String get houseKharcha => 'ఖర్చు';

  @override
  String get houseFloor0 => 'గ్రౌండ్ ఫ్లోర్';

  @override
  String get houseFloor1 => 'మొదటి అంతస్తు';

  @override
  String get houseFloor2 => 'రెండవ అంతస్తు';

  @override
  String get houseFloor3 => 'మూడవ అంతస్తు';

  @override
  String houseFloorAbove(String n) {
    return 'అంతస్తు $n';
  }

  @override
  String get houseRoad => 'రోడ్డు';

  @override
  String get houseChange => 'వేరే డిజైన్';

  @override
  String get houseUsesOnePlan => 'ఈరోజు ప్లాన్‌లలో 1 వాడబడుతుంది';

  @override
  String get houseGetKharchaForThis => 'దీన్ని కట్టే ఖర్చు తెలుసుకోండి';

  @override
  String get houseMakeNakshaForThis => 'దీనికి ప్లాన్ చేయండి';

  @override
  String get houseViewNaksha => 'ప్లాన్ చూడండి';

  @override
  String get houseViewKharcha => 'ఖర్చు చూడండి';

  @override
  String get houseShare => 'పంపండి';

  @override
  String houseShareCaption(String app) {
    return '$app తో తయారైంది';
  }

  @override
  String get houseNoNakshaYet => 'ఈ ప్లాట్ ప్లాన్ ఇంకా తయారవలేదు';

  @override
  String get houseNoKharchaYet => 'ఈ ప్లాట్ ఖర్చు ఇంకా లెక్కించలేదు';

  @override
  String get houseNakshaInProgress => 'తయారవుతోంది…';

  @override
  String get houseNakshaFailed => 'ప్లాన్ తయారు కాలేదు. మళ్లీ ప్రయత్నించండి.';

  @override
  String get houseConceptNote =>
      'ఇది ఆలోచనల కోసం మొదటి స్కెచ్ మాత్రమే. కట్టే ముందు ఇంజనీర్ లేదా ఆర్కిటెక్ట్‌తో తప్పకుండా చెక్ చేయించండి.';

  @override
  String get houseEstimate => 'అంచనా ఖర్చు';

  @override
  String houseEstimateRange(String low, String high) {
    return '$low నుండి $high మధ్య';
  }

  @override
  String get houseEstimateNote =>
      'ఇది అంచనా మాత్రమే, కొటేషన్ కాదు. అసలు ఖర్చు ప్రదేశం, సామాను ధరలు, మీ కాంట్రాక్టర్‌పై ఆధారపడి మారుతుంది.';

  @override
  String get houseStatArea => 'మొత్తం విస్తీర్ణం';

  @override
  String get houseStatRate => 'రేటు';

  @override
  String get houseStatFloors => 'అంతస్తులు';

  @override
  String get houseBreakdown => 'డబ్బు ఎక్కడెక్కడ';

  @override
  String get houseSqft => 'చ. అడుగులు';

  @override
  String get housePerSqft => 'చ. అడుగుకు';

  @override
  String get houseLakh => 'లక్షలు';

  @override
  String get houseCrore => 'కోట్లు';

  @override
  String get houseThousand => 'వేలు';

  @override
  String get houseCostCement => 'సిమెంట్';

  @override
  String get houseCostSteel => 'స్టీల్ (కడ్డీలు)';

  @override
  String get houseCostSand => 'ఇసుక మరియు కంకర';

  @override
  String get houseCostBricks => 'ఇటుకలు / బ్లాక్‌లు';

  @override
  String get houseCostLabour => 'కూలీ';

  @override
  String get houseCostFlooring => 'ఫ్లోరింగ్ మరియు టైల్స్';

  @override
  String get houseCostDoorsWindows => 'తలుపులు మరియు కిటికీలు';

  @override
  String get houseCostElectrical => 'ఎలక్ట్రికల్ పని';

  @override
  String get houseCostPlumbing => 'ప్లంబింగ్ మరియు శానిటరీ';

  @override
  String get houseCostPaint => 'పుట్టీ మరియు పెయింట్';

  @override
  String get houseRoomLiving => 'హాల్';

  @override
  String get houseRoomDining => 'భోజనాల గది';

  @override
  String get houseRoomKitchen => 'వంటగది';

  @override
  String get houseRoomBedroom => 'బెడ్‌రూమ్';

  @override
  String get houseRoomMasterBedroom => 'మాస్టర్ బెడ్‌రూమ్';

  @override
  String get houseRoomToilet => 'టాయిలెట్';

  @override
  String get houseRoomPooja => 'పూజ గది';

  @override
  String get houseRoomParking => 'పార్కింగ్';

  @override
  String get houseRoomStore => 'స్టోర్';

  @override
  String get houseRoomUtility => 'యుటిలిటీ';

  @override
  String get houseRoomBalcony => 'బాల్కనీ';

  @override
  String get houseRoomStudy => 'స్టడీ';

  @override
  String get houseRoomLounge => 'లాంజ్';

  @override
  String get houseRoomShop => 'దుకాణం';

  @override
  String get houseRoomStairs => 'మెట్లు';

  @override
  String get houseRoomOther => 'గది';

  @override
  String get houseHistoryTitle => 'హిస్టరీ';

  @override
  String get houseHistorySubtitle => 'మీరు సేవ్ చేసిన ప్లాన్‌లు, ఖర్చులు';

  @override
  String get houseHistoryEmptyTitle => 'ఇక్కడ ఇంకా ఏమీ లేదు';

  @override
  String get houseHistoryEmptyBody =>
      'మీరు చేసే ప్లాన్‌లు, ఖర్చులు ఇక్కడ సేవ్ అవుతాయి.';

  @override
  String get houseHistoryError => 'హిస్టరీ తెరవలేకపోయాం';

  @override
  String get houseToday => 'ఈరోజు';

  @override
  String get houseErrorDailyLimit =>
      'ఈరోజు పరిమితి ముగిసింది. రేపు మళ్లీ రండి.';

  @override
  String get houseErrorChangesUnavailable =>
      'డిజైన్ మార్చడం ప్రస్తుతం అందుబాటులో లేదు.';

  @override
  String get houseErrorChangesFailed =>
      'ఇప్పుడు మార్పు చేయలేకపోయాం. మీ ప్లాన్ తిరిగి ఇవ్వబడింది, కాసేపాగి మళ్లీ ప్రయత్నించండి.';

  @override
  String get houseErrorChangesNotApplied =>
      'ఆ మార్పు ప్లాన్‌లో చేయలేకపోయాం. ఏ గదులు మార్చాలో స్పష్టంగా రాసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get houseErrorFailed => 'ఇప్పుడు తయారు కాలేదు. మళ్లీ ప్రయత్నించండి.';

  @override
  String get houseErrorNetwork =>
      'ఇంటర్నెట్ లేదు. కనెక్షన్ చెక్ చేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get houseErrorSignedOut =>
      'మీరు లాగ్ అవుట్ అయ్యారు. మళ్లీ సైన్ ఇన్ చేయండి.';

  @override
  String get houseErrorSubscriptionRequired =>
      'ప్లాన్‌లు, ఖర్చులు చేయడానికి సబ్‌స్క్రిప్షన్ కావాలి.';

  @override
  String get house3dTab => '3D';

  @override
  String get house3dInside => 'లోపల';

  @override
  String get house3dOutside => 'బయట';

  @override
  String get house3dAllFloors => 'అన్నీ';

  @override
  String get house3dHint =>
      'తిప్పడానికి వేలితో లాగండి · జూమ్ కోసం రెండు వేళ్లతో విడదీయండి';

  @override
  String get house3dLabel => 'ఇంటి 3D మోడల్';

  @override
  String get housePackButton => 'ఇంటి ప్యాక్ (PDF) పంపండి';

  @override
  String get housePackMaking => 'మీ ఇంటి ప్యాక్ తయారవుతోంది…';

  @override
  String get housePackFailed =>
      'ఇంటి ప్యాక్ తయారు కాలేదు. దయచేసి మళ్ళీ ప్రయత్నించండి.';

  @override
  String get housePackTitle => 'ఇంటి ప్యాక్';

  @override
  String get housePackSubtitle =>
      'మీ ఇంటి ప్లాన్, 3D చిత్రాలు మరియు ఖర్చు — మీ బిల్డర్‌కు లేదా మేస్త్రికి చూపించడానికి.';

  @override
  String get housePackPincode => 'పిన్‌కోడ్';

  @override
  String get housePackPlotSize => 'ప్లాట్ సైజు';

  @override
  String get housePackDate => 'తేదీ';

  @override
  String get housePackFront => 'బయట నుండి, రోడ్డు వైపు నుండి';

  @override
  String get housePackMoreSides => 'బయట నుండి, మరో రెండు వైపుల నుండి';

  @override
  String get housePackBackLeft => 'వెనుక, ఎడమ వైపు నుండి';

  @override
  String get housePackRight => 'కుడి వైపు నుండి';

  @override
  String get housePackInside => 'లోపల, 3Dలో';

  @override
  String get housePackRooms => 'గదులు';

  @override
  String get housePackRoom => 'గది';

  @override
  String get housePackSize => 'సైజు';

  @override
  String get housePackArea => 'విస్తీర్ణం';

  @override
  String get housePackNoCost =>
      'ఖర్చు: ఇంకా లెక్కించలేదు. యాప్‌లో ఖర్చు ట్యాబ్ తెరిచి పొందండి.';

  @override
  String housePackPage(String n, String total) {
    return 'పేజీ $n / $total';
  }

  @override
  String get houseChoicesTitle => 'మీ ఎంపికలు';

  @override
  String get houseChoiceAuto => 'ఆటో';

  @override
  String get houseChoiceBedrooms => 'బెడ్‌రూమ్‌లు';

  @override
  String get houseChoiceToilets => 'టాయిలెట్లు';

  @override
  String get houseToiletCommon => 'కామన్ మాత్రమే';

  @override
  String get houseToiletOneAttached => 'ఒకటి అటాచ్డ్';

  @override
  String get houseToiletAllAttached => 'అన్నీ అటాచ్డ్';

  @override
  String get houseChoiceParking => 'పార్కింగ్';

  @override
  String get houseParkingNone => 'వద్దు';

  @override
  String get houseParkingBike => 'బైక్';

  @override
  String get houseParkingCar1 => '1 కారు';

  @override
  String get houseParkingCar2 => '2 కార్లు';

  @override
  String get houseChoiceFacing => 'రోడ్డు ఏ దిశలో ఉంది?';

  @override
  String get houseFacingN => 'ఉత్తరం';

  @override
  String get houseFacingE => 'తూర్పు';

  @override
  String get houseFacingS => 'దక్షిణం';

  @override
  String get houseFacingW => 'పడమర';

  @override
  String get houseChoiceAlso => 'ఇంకా కావాలి';

  @override
  String get houseChoiceVastu => 'వాస్తు ప్రకారం';

  @override
  String get houseChangeChoices => 'ఎంపికలు మార్చండి';

  @override
  String get houseChoicesSheetTitle => 'మీ ఎంపికలను మార్చండి';

  @override
  String get houseChoicesSheetConfirm => 'కొత్త ప్లాన్ చేయండి';

  @override
  String houseDesignOf(String n, String total) {
    return 'డిజైన్ $n / $total';
  }

  @override
  String get houseNoteBedroomsShort =>
      'ఈ ప్లాట్‌లో మీరు అడిగిన దానికంటే తక్కువ బెడ్‌రూమ్‌లు సరిపోయాయి.';

  @override
  String houseNoteRoomDropped(String room) {
    return 'దీనికి స్థలం సరిపోలేదు: $room';
  }

  @override
  String get houseNoteParkingReduced =>
      'ఈ ప్లాట్‌లో అడిగిన దానికంటే తక్కువ పార్కింగ్ సరిపోయింది.';

  @override
  String houseNoteVastu(String rule) {
    return 'ఈ వాస్తు నియమం పాటించలేకపోయాం: $rule';
  }

  @override
  String get houseVastuKitchenSe => 'ఆగ్నేయంలో వంటగది';

  @override
  String get houseVastuMasterSw => 'నైరుతిలో మాస్టర్ బెడ్‌రూమ్';

  @override
  String get houseVastuPoojaNe => 'ఈశాన్యంలో పూజ గది';

  @override
  String get houseVastuNoToiletNe => 'ఈశాన్యంలో టాయిలెట్ ఉండకూడదు';

  @override
  String get houseVastuStairsSw => 'దక్షిణం లేదా పడమరలో మెట్లు';

  @override
  String get houseNoteNoPassage =>
      'ప్లాట్ నడవకు చాలా ఇరుకుగా ఉంది: గదులు ఒకదానిలోకి ఒకటి తెరుచుకుంటాయి.';

  @override
  String get houseNoteUpperUnplanned =>
      'ప్లాట్ మెట్లకు చాలా చిన్నది: పై అంతస్తులు ఖాళీగా వదిలేశాం.';

  @override
  String get houseRoomPassage => 'నడవ';

  @override
  String get houseRoomPorch => 'పోర్టికో';

  @override
  String get houseRoomDress => 'డ్రెస్సింగ్';

  @override
  String get houseRoomOpenSpace => 'ఖాళీ స్థలం';

  @override
  String get houseRoomGarden => 'తోట';

  @override
  String get houseRoomTerrace => 'టెర్రస్';

  @override
  String get housePoojaRoom => 'పూజ గది';

  @override
  String get otpChange => 'మార్చండి';

  @override
  String get otpAutoFill => 'SMS రాగానే కోడ్ దానంతట అదే నిండుతుంది';

  @override
  String get otpNotReceived => 'కోడ్ రాలేదా?';

  @override
  String get signInHeadline => 'మీ ఇంటి ప్లాన్, ఒక్క నిమిషంలో సిద్ధం';

  @override
  String get signInPitch =>
      'మీ ప్లాట్‌కు ప్లాన్, 3D మోడల్ మరియు నిర్మాణ ఖర్చు. భారతీయ ఇళ్ల కోసం.';

  @override
  String get signInTile3d => '3D మోడల్';

  @override
  String get houseSectionPlot => '1 · మీ ప్లాట్';

  @override
  String get houseSectionHome => '2 · మీ ఇల్లు';

  @override
  String get houseMoreOptions => 'మరిన్ని ఎంపికలు · టాయిలెట్లు, నాణ్యత';

  @override
  String get houseFewerOptions => 'తక్కువ ఎంపికలు';

  @override
  String get housePackCardTitle => 'మీ బిల్డర్ కోసం ఇంటి ప్యాక్';

  @override
  String get housePackCardBody => 'ప్లాన్, 3D చిత్రాలు మరియు ఖర్చు, ఒకే PDFలో';

  @override
  String get housePackCardSend => 'పంపండి';

  @override
  String get paywallPerkPlan => 'మీ భాషలో ఇంటి ప్లాన్';

  @override
  String get paywallPerk3d => 'షేర్ చేయడానికి 3D మోడల్';

  @override
  String get paywallPerkPack => 'ఖర్చు మరియు బిల్డర్ కోసం PDF';

  @override
  String get profileSignedInWith => 'మీ మొబైల్ నంబర్‌తో సైన్ ఇన్';

  @override
  String get profilePremium => 'ప్రీమియం';

  @override
  String profilePlansLeftLabel(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'ఈరోజు మిగిలిన ప్లాన్లు',
    );
    return '$_temp0';
  }

  @override
  String profilePlotsSavedLabel(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'సేవ్ చేసిన ప్లాట్లు',
    );
    return '$_temp0';
  }

  @override
  String get profileHelp => 'సహాయం: కాల్ లేదా WhatsApp';

  @override
  String get profileWhatsApp => 'WhatsApp';

  @override
  String get profilePolicies => 'నిబంధనలు మరియు విధానాలు';
}
