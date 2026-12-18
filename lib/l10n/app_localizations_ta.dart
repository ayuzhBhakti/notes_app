// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Tamil (`ta`).
class AppLocalizationsTa extends AppLocalizations {
  AppLocalizationsTa([String locale = 'ta']) : super(locale);

  @override
  String get continueLabel => 'தொடரவும்';

  @override
  String get cancel => 'ரத்து செய்';

  @override
  String get close => 'மூடு';

  @override
  String get retry => 'மீண்டும் முயலவும்';

  @override
  String get languageTitle => 'உங்கள் மொழியைத் தேர்வு செய்யவும்';

  @override
  String get languageSubtitle => 'Choose your language';

  @override
  String get language => 'மொழி';

  @override
  String bootstrapFailed(String app) {
    return '$app தொடங்கவில்லை';
  }

  @override
  String phoneWelcome(String app) {
    return '$app-க்கு வரவேற்கிறோம்';
  }

  @override
  String get phoneSubtitle =>
      'உள்நுழைய அல்லது புதிய கணக்கு உருவாக்க உங்கள் மொபைல் எண்ணை உள்ளிடவும்.';

  @override
  String get phoneLabel => 'மொபைல் எண்';

  @override
  String get phoneTestMode => 'சோதனை முறை: SMS அனுப்பப்படாது.';

  @override
  String get sendCode => 'குறியீட்டை அனுப்பு';

  @override
  String get phoneSmsNote => 'SMS மூலம் 6 இலக்க குறியீட்டை அனுப்புவோம்.';

  @override
  String get phoneEmpty => 'உங்கள் மொபைல் எண்ணை உள்ளிடவும்.';

  @override
  String get phoneInvalidIndia => 'சரியான 10 இலக்க மொபைல் எண்ணை உள்ளிடவும்.';

  @override
  String get phoneInvalidOther => 'சரியான மொபைல் எண்ணை உள்ளிடவும்.';

  @override
  String countryLabel(String country, String code) {
    return 'நாடு: $country, +$code';
  }

  @override
  String get countryTitle => 'உங்கள் நாட்டைத் தேர்வு செய்யவும்';

  @override
  String get countrySearchHint => 'நாடு அல்லது குறியீட்டைத் தேடவும்';

  @override
  String countryNoMatch(String query) {
    return '\"$query\" உடன் பொருந்தும் நாடு இல்லை.';
  }

  @override
  String get changeNumber => 'எண்ணை மாற்று';

  @override
  String get otpTitle => 'குறியீட்டை உள்ளிடவும்';

  @override
  String otpSentTo(String phone) {
    return '$phone எண்ணுக்கு SMS மூலம் அனுப்பப்பட்டது';
  }

  @override
  String otpResendIn(String time) {
    return '$time இல் மீண்டும் அனுப்பலாம்';
  }

  @override
  String get otpResend => 'குறியீட்டை மீண்டும் அனுப்பு';

  @override
  String otpTestMode(String code) {
    return 'சோதனை முறை: SMS அனுப்பப்படாது. குறியீடு $code.';
  }

  @override
  String get verify => 'சரிபார்';

  @override
  String get otpFieldLabel => '6 இலக்க குறியீடு';

  @override
  String get legalConsentLead => 'தொடர்வதன் மூலம், எங்கள் ';

  @override
  String get termsOfService => 'சேவை விதிமுறைகள்';

  @override
  String get legalAnd => ' மற்றும் ';

  @override
  String get privacyPolicy => 'தனியுரிமைக் கொள்கை';

  @override
  String get legalConsentTail => ' ஆகியவற்றை ஏற்கிறீர்கள்.';

  @override
  String get refundPolicy => 'பணத்திருப்பக் கொள்கை';

  @override
  String get cancellationPolicy => 'ரத்துக் கொள்கை';

  @override
  String logoLabel(String app) {
    return '$app லோகோ';
  }

  @override
  String paywallUnlock(String app) {
    return '$app-ஐ அன்லாக் செய்யுங்கள்';
  }

  @override
  String get paywallFeaturePlan => 'வீட்டு வரைபடம்';

  @override
  String get paywallFeatureCost => 'செலவு மதிப்பீடு';

  @override
  String get paywallFeatureShare => 'சேமித்துப் பகிரவும்';

  @override
  String get paywallFeatureCancel => 'எப்போது வேண்டுமானாலும் ரத்து';

  @override
  String paywallPayNow(String trial) {
    return 'இப்போது $trial செலுத்துங்கள்';
  }

  @override
  String get paywallUpiSelect => 'UPI ஆப்பைத் தேர்வு செய்யவும்';

  @override
  String get paywallUpiSheetTitle => 'UPI AutoPay மூலம் செலுத்தவும்';

  @override
  String get payingWith => 'பணம் செலுத்துவது';

  @override
  String autoPayMonth(String recurring) {
    return 'பிறகு $recurring/மாதம் UPI AutoPay மூலம் · எப்போது வேண்டுமானாலும் ரத்து செய்யலாம்';
  }

  @override
  String autoPayWeek(String recurring) {
    return 'பிறகு $recurring/வாரம் UPI AutoPay மூலம் · எப்போது வேண்டுமானாலும் ரத்து செய்யலாம்';
  }

  @override
  String priceLabelMonth(String trial, String recurring) {
    return 'இன்று $trial, பிறகு மாதம் $recurring';
  }

  @override
  String priceLabelWeek(String trial, String recurring) {
    return 'இன்று $trial, பிறகு வாரம் $recurring';
  }

  @override
  String get paywallTestMode => 'சோதனை முறை: பணம் எடுக்கப்படாது.';

  @override
  String ratingLabel(String value, String caption) {
    return '5-க்கு $value மதிப்பீடு. $caption';
  }

  @override
  String get previewVideoLabel => 'முன்னோட்ட வீடியோ';

  @override
  String get payOpeningUpi => 'உங்கள் UPI ஆப் திறக்கிறது';

  @override
  String payOpeningApp(String app) {
    return '$app திறக்கிறது';
  }

  @override
  String get payConfirming => 'உங்கள் பணம் செலுத்தலை உறுதிசெய்கிறோம்';

  @override
  String get payPreparing => 'உங்கள் பணம் செலுத்தல் தயாராகிறது';

  @override
  String get payKeepOpen =>
      'இதற்கு சில விநாடிகள் ஆகும். ஆப்பைத் திறந்தே வைக்கவும்.';

  @override
  String get noUpiApp =>
      'இந்த போனில் UPI ஆப் எதுவும் இல்லை. PhonePe, Google Pay, Paytm அல்லது BHIM-ஐ நிறுவிவிட்டு திரும்ப வாருங்கள்.';

  @override
  String get errNetwork => 'சர்வரை அடைய முடியவில்லை.';

  @override
  String get errNetworkHint => 'இணைப்பைச் சரிபார்த்து மீண்டும் முயலவும்.';

  @override
  String get errTooMany => 'பல முறை முயன்றுவிட்டீர்கள்.';

  @override
  String get errTooManyHint => 'ஒரு நிமிடம் காத்திருந்து மீண்டும் முயலவும்.';

  @override
  String get errWrongCode =>
      'இந்தக் குறியீடு சரியில்லை, அல்லது காலாவதியாகிவிட்டது.';

  @override
  String get errWrongCodeHint =>
      'SMS-ஐப் பார்க்கவும், அல்லது புதிய குறியீடு கேட்கவும்.';

  @override
  String get errSignedOut =>
      'நீங்கள் வெளியேற்றப்பட்டீர்கள். மீண்டும் உள்நுழையவும்.';

  @override
  String get errCountry => 'இந்த நாட்டுக்கு இன்னும் குறியீடு அனுப்ப முடியாது.';

  @override
  String get errCountryHint => 'இந்திய மொபைல் எண்ணைப் பயன்படுத்தவும்.';

  @override
  String get errAlreadySubscribed => 'உங்கள் சந்தா ஏற்கனவே செயலில் உள்ளது.';

  @override
  String get errPlanChanged =>
      'விலை மாறிவிட்டது. சரிபார்த்து மீண்டும் முயலவும்.';

  @override
  String get errServer => 'எங்கள் பக்கம் ஏதோ தவறு நடந்தது. மீண்டும் முயலவும்.';

  @override
  String errCodeHint(String code) {
    return 'பிழைக் குறியீடு: $code';
  }

  @override
  String get errUpiUnavailable => 'அந்த UPI ஆப்பைத் திறக்க முடியவில்லை.';

  @override
  String get errUpiUnavailableHint => 'வேறு UPI ஆப்பைத் தேர்வு செய்யவும்.';

  @override
  String get errDeclined => 'பணம் செலுத்தல் நடக்கவில்லை.';

  @override
  String get errDeclinedHint =>
      'பணம் எதுவும் எடுக்கப்படவில்லை. மீண்டும் முயலவும், அல்லது வேறு UPI ஆப்பைப் பயன்படுத்தவும்.';

  @override
  String get errPending =>
      'உங்கள் பணம் செலுத்தலை இன்னும் உறுதிசெய்து வருகிறோம்.';

  @override
  String get errPendingHint =>
      'இதற்கு ஒரு நிமிடம் ஆகலாம். பணம் செலுத்தப்பட்டிருந்தால், நீங்கள் தானாக உள்ளே செல்வீர்கள்.';

  @override
  String get errSlowNetworkHint =>
      'இணைப்பைச் சரிபார்த்து மீண்டும் முயலவும். பணம் எதுவும் எடுக்கப்படவில்லை.';

  @override
  String get errUnsupported => 'இந்த போனில் பணம் செலுத்தல் கிடைக்காது.';

  @override
  String get errGeneric => 'ஏதோ தவறு நடந்தது.';

  @override
  String get profileTitle => 'சுயவிவரம்';

  @override
  String get account => 'கணக்கு';

  @override
  String aboutApp(String app) {
    return '$app பற்றி';
  }

  @override
  String get aboutSubtitle => 'எங்களைத் தொடர்புகொள்ள, விதிமுறைகள், கொள்கைகள்';

  @override
  String get logOut => 'வெளியேறு';

  @override
  String get logOutTitle => 'வெளியேறவா?';

  @override
  String get logOutBody =>
      'உங்கள் வரைபடங்களும் செலவுகளும் உங்கள் எண்ணுடன் சேமிக்கப்பட்டுள்ளன. மீண்டும் உள்நுழைந்தால் இங்கேயே இருக்கும்.';

  @override
  String get signedIn => 'உள்நுழைந்துள்ளீர்கள்';

  @override
  String get callUs => 'எங்களை அழைக்கவும்';

  @override
  String get emailUs => 'எங்களுக்கு மின்னஞ்சல் அனுப்பவும்';

  @override
  String appVersion(String version, String build) {
    return 'பதிப்பு $version ($build)';
  }

  @override
  String get houseTabHome => 'முகப்பு';

  @override
  String get houseTabHistory => 'வரலாறு';

  @override
  String get houseHomeTitle => 'வீட்டு வரைபடம்';

  @override
  String get houseHomeSubtitle =>
      'மனை விவரங்களை நிரப்பி, வரைபடமும் செலவும் பெறுங்கள்';

  @override
  String get houseSettings => 'அமைப்புகள்';

  @override
  String housePlansLeft(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'இன்று $n வரைபடங்கள் மீதம்',
      one: 'இன்று 1 வரைபடம் மீதம்',
    );
    return '$_temp0';
  }

  @override
  String get houseNoPlansLeft => 'இன்றைய வரம்பு முடிந்தது';

  @override
  String get houseFieldPincode => 'கட்டும் இடம் (பின்கோடு)';

  @override
  String get houseFieldWidth => 'முன்பக்க அகலம்';

  @override
  String get houseFieldWidthHint => 'சாலையை ஒட்டி';

  @override
  String get houseFieldLength => 'மனையின் நீளம்';

  @override
  String get houseFieldLengthHint => 'சாலையிலிருந்து பின்புறம் வரை';

  @override
  String get houseFeet => 'ft';

  @override
  String get houseFieldFloors => 'எத்தனை தளங்கள்';

  @override
  String get houseFieldQuality => 'கட்டுமானத் தரம்';

  @override
  String get houseQualityBasic => 'அடிப்படை';

  @override
  String get houseQualityStandard => 'நிலையான';

  @override
  String get houseQualityPremium => 'பிரீமியம்';

  @override
  String get houseFieldScope => 'என்ன கட்டுகிறீர்கள்';

  @override
  String get houseScopeFull => 'முழு வீடு';

  @override
  String get houseScopeStructure => 'கட்டமைப்பு மட்டும்';

  @override
  String get houseScopeFinishing => 'ஃபினிஷிங் மட்டும்';

  @override
  String get houseMakeNaksha => 'வீட்டு வரைபடம் உருவாக்கு';

  @override
  String get houseGetKharcha => 'கட்டுமானச் செலவை அறியவும்';

  @override
  String get housePincodeError => 'சரியான 6 இலக்க பின்கோடை எழுதவும்';

  @override
  String get houseSideError => '10 முதல் 200 வரை ஒரு முழு எண்ணை எழுதவும்';

  @override
  String get houseMakingNakshaTitle => 'உங்கள் வீட்டு வரைபடம் உருவாகிறது…';

  @override
  String get houseMakingNakshaStep1 => 'மனையின் அளவு பார்க்கப்படுகிறது';

  @override
  String get houseMakingNakshaStep2 => 'அறைகள் தேர்வு செய்யப்படுகின்றன';

  @override
  String get houseMakingNakshaStep3 => 'அறைகள் மனையில் பொருத்தப்படுகின்றன';

  @override
  String get houseMakingNakshaStep4 => 'கதவுகள் வைக்கப்படுகின்றன';

  @override
  String get houseMakingKharchaTitle => 'செலவு கணக்கிடப்படுகிறது…';

  @override
  String get houseMakingKharchaStep1 => 'மொத்தப் பரப்பு கணக்கிடப்படுகிறது';

  @override
  String get houseMakingKharchaStep2 => 'விலை விகிதம் பயன்படுத்தப்படுகிறது';

  @override
  String get houseMakingKharchaStep3 => 'செலவு பிரிக்கப்படுகிறது';

  @override
  String get houseMakingNote =>
      'இதற்கு சுமார் ஒரு நிமிடம் ஆகலாம். திரையைத் திறந்தே வைக்கவும்.';

  @override
  String get houseNaksha => 'வரைபடம்';

  @override
  String get houseKharcha => 'செலவு';

  @override
  String get houseFloor0 => 'தரைத் தளம்';

  @override
  String get houseFloor1 => 'முதல் தளம்';

  @override
  String get houseFloor2 => 'இரண்டாம் தளம்';

  @override
  String get houseFloor3 => 'மூன்றாம் தளம்';

  @override
  String houseFloorAbove(String n) {
    return 'தளம் $n';
  }

  @override
  String get houseRoad => 'சாலை';

  @override
  String get houseChange => 'வேறு வடிவமைப்பு';

  @override
  String get houseUsesOnePlan => 'இன்றைய வரைபடங்களில் 1 பயன்படும்';

  @override
  String get houseGetKharchaForThis => 'இதைக் கட்டும் செலவை அறியவும்';

  @override
  String get houseMakeNakshaForThis => 'இதற்கு வரைபடம் உருவாக்கு';

  @override
  String get houseViewNaksha => 'வரைபடம் பார்';

  @override
  String get houseViewKharcha => 'செலவு பார்';

  @override
  String get houseShare => 'பகிர்';

  @override
  String houseShareCaption(String app) {
    return '$app மூலம் உருவாக்கப்பட்டது';
  }

  @override
  String get houseNoNakshaYet =>
      'இந்த மனையின் வரைபடம் இன்னும் உருவாக்கப்படவில்லை';

  @override
  String get houseNoKharchaYet =>
      'இந்த மனையின் செலவு இன்னும் கணக்கிடப்படவில்லை';

  @override
  String get houseNakshaInProgress => 'உருவாகிறது…';

  @override
  String get houseNakshaFailed =>
      'வரைபடம் உருவாக்க முடியவில்லை. மீண்டும் முயலவும்.';

  @override
  String get houseConceptNote =>
      'இது யோசனைகளுக்கான முதல் வரைவு மட்டுமே. கட்டும் முன் ஒரு பொறியாளர் அல்லது கட்டடக் கலைஞரிடம் கட்டாயம் சரிபார்க்கவும்.';

  @override
  String get houseEstimate => 'மதிப்பிடப்பட்ட செலவு';

  @override
  String houseEstimateRange(String low, String high) {
    return '$low முதல் $high வரை';
  }

  @override
  String get houseEstimateNote =>
      'இது மதிப்பீடு மட்டுமே, விலைப்புள்ளி அல்ல. உண்மையான செலவு இடம், பொருள் விலை, உங்கள் ஒப்பந்ததாரரைப் பொறுத்து மாறும்.';

  @override
  String get houseStatArea => 'மொத்தப் பரப்பு';

  @override
  String get houseStatRate => 'விகிதம்';

  @override
  String get houseStatFloors => 'தளங்கள்';

  @override
  String get houseBreakdown => 'பணம் எங்கே செல்கிறது';

  @override
  String get houseSqft => 'ச.அடி';

  @override
  String get housePerSqft => 'ஒரு ச.அடிக்கு';

  @override
  String get houseLakh => 'லட்சம்';

  @override
  String get houseCrore => 'கோடி';

  @override
  String get houseThousand => 'ஆயிரம்';

  @override
  String get houseCostCement => 'சிமெண்ட்';

  @override
  String get houseCostSteel => 'கம்பி (ஸ்டீல்)';

  @override
  String get houseCostSand => 'மணல் மற்றும் ஜல்லி';

  @override
  String get houseCostBricks => 'செங்கல் / பிளாக்';

  @override
  String get houseCostLabour => 'கூலி';

  @override
  String get houseCostFlooring => 'தரை மற்றும் டைல்ஸ்';

  @override
  String get houseCostDoorsWindows => 'கதவுகள் மற்றும் ஜன்னல்கள்';

  @override
  String get houseCostElectrical => 'மின் வேலை';

  @override
  String get houseCostPlumbing => 'பிளம்பிங் மற்றும் சானிட்டரி';

  @override
  String get houseCostPaint => 'புட்டி மற்றும் பெயிண்ட்';

  @override
  String get houseRoomLiving => 'வரவேற்பறை';

  @override
  String get houseRoomDining => 'சாப்பாட்டு அறை';

  @override
  String get houseRoomKitchen => 'சமையலறை';

  @override
  String get houseRoomBedroom => 'படுக்கையறை';

  @override
  String get houseRoomMasterBedroom => 'முதன்மைப் படுக்கையறை';

  @override
  String get houseRoomToilet => 'கழிவறை';

  @override
  String get houseRoomPooja => 'பூஜை அறை';

  @override
  String get houseRoomParking => 'பார்க்கிங்';

  @override
  String get houseRoomStore => 'ஸ்டோர்';

  @override
  String get houseRoomUtility => 'யுட்டிலிட்டி';

  @override
  String get houseRoomBalcony => 'பால்கனி';

  @override
  String get houseRoomStudy => 'படிப்பறை';

  @override
  String get houseRoomLounge => 'லவுஞ்ச்';

  @override
  String get houseRoomShop => 'கடை';

  @override
  String get houseRoomStairs => 'படிக்கட்டு';

  @override
  String get houseRoomOther => 'அறை';

  @override
  String get houseHistoryTitle => 'வரலாறு';

  @override
  String get houseHistorySubtitle => 'நீங்கள் சேமித்த வரைபடங்களும் செலவுகளும்';

  @override
  String get houseHistoryEmptyTitle => 'இங்கே இன்னும் எதுவும் இல்லை';

  @override
  String get houseHistoryEmptyBody =>
      'நீங்கள் உருவாக்கும் வரைபடங்களும் செலவுகளும் இங்கே சேமிக்கப்படும்.';

  @override
  String get houseHistoryError => 'வரலாற்றைத் திறக்க முடியவில்லை';

  @override
  String get houseToday => 'இன்று';

  @override
  String get houseErrorDailyLimit =>
      'இன்றைய வரம்பை அடைந்துவிட்டீர்கள். நாளை மீண்டும் வாருங்கள்.';

  @override
  String get houseErrorChangesUnavailable =>
      'வடிவமைப்பை மாற்றுவது இப்போது கிடைக்கவில்லை.';

  @override
  String get houseErrorChangesFailed =>
      'இப்போது மாற்றம் செய்ய முடியவில்லை. உங்கள் வரைபடம் திருப்பித் தரப்பட்டது, சிறிது நேரம் கழித்து முயலவும்.';

  @override
  String get houseErrorChangesNotApplied =>
      'அந்த மாற்றத்தை வரைபடத்தில் செய்ய முடியவில்லை. எந்த அறைகளை மாற்ற வேண்டும் என்று தெளிவாக எழுதி மீண்டும் முயலவும்.';

  @override
  String get houseErrorFailed =>
      'இப்போது உருவாக்க முடியவில்லை. மீண்டும் முயலவும்.';

  @override
  String get houseErrorNetwork =>
      'இணையம் இல்லை. இணைப்பைச் சரிபார்த்து மீண்டும் முயலவும்.';

  @override
  String get houseErrorSignedOut =>
      'நீங்கள் வெளியேற்றப்பட்டீர்கள். மீண்டும் உள்நுழையவும்.';

  @override
  String get houseErrorSubscriptionRequired =>
      'வரைபடங்களும் செலவுகளும் உருவாக்க சந்தா தேவை.';

  @override
  String get house3dTab => '3D';

  @override
  String get house3dInside => 'உள்ளே';

  @override
  String get house3dOutside => 'வெளியே';

  @override
  String get house3dAllFloors => 'அனைத்தும்';

  @override
  String get house3dHint =>
      'சுழற்ற விரலால் இழுக்கவும் · பெரிதாக்க இரண்டு விரல்களால் விரிக்கவும்';

  @override
  String get house3dLabel => 'வீட்டின் 3D மாதிரி';

  @override
  String get housePackButton => 'வீட்டுத் தொகுப்பை (PDF) பகிர்';

  @override
  String get housePackMaking => 'உங்கள் வீட்டுத் தொகுப்பு தயாராகிறது…';

  @override
  String get housePackFailed =>
      'வீட்டுத் தொகுப்பை உருவாக்க முடியவில்லை. மீண்டும் முயற்சிக்கவும்.';

  @override
  String get housePackTitle => 'வீட்டுத் தொகுப்பு';

  @override
  String get housePackSubtitle =>
      'உங்கள் வீட்டின் வரைபடம், 3D படங்கள் மற்றும் செலவு — உங்கள் கட்டுநர் அல்லது மேஸ்திரியிடம் காட்ட.';

  @override
  String get housePackPincode => 'பின்கோடு';

  @override
  String get housePackPlotSize => 'மனையின் அளவு';

  @override
  String get housePackDate => 'தேதி';

  @override
  String get housePackFront => 'வெளியே, சாலையிலிருந்து';

  @override
  String get housePackMoreSides => 'வெளியே, இன்னும் இரண்டு பக்கங்களிலிருந்து';

  @override
  String get housePackBackLeft => 'பின்புறம், இடது பக்கத்திலிருந்து';

  @override
  String get housePackRight => 'வலது பக்கத்திலிருந்து';

  @override
  String get housePackInside => 'உள்ளே, 3D-இல்';

  @override
  String get housePackRooms => 'அறைகள்';

  @override
  String get housePackRoom => 'அறை';

  @override
  String get housePackSize => 'அளவு';

  @override
  String get housePackArea => 'பரப்பளவு';

  @override
  String get housePackNoCost =>
      'செலவு: இன்னும் கணக்கிடப்படவில்லை. செயலியில் செலவு தாவலைத் திறந்து பெறுங்கள்.';

  @override
  String housePackPage(String n, String total) {
    return 'பக்கம் $n / $total';
  }

  @override
  String get houseChoicesTitle => 'உங்கள் தேர்வுகள்';

  @override
  String get houseChoiceAuto => 'தானாக';

  @override
  String get houseChoiceBedrooms => 'படுக்கையறைகள்';

  @override
  String get houseChoiceToilets => 'கழிவறைகள்';

  @override
  String get houseToiletCommon => 'பொது மட்டும்';

  @override
  String get houseToiletOneAttached => 'ஒன்று இணைந்தது';

  @override
  String get houseToiletAllAttached => 'அனைத்தும் இணைந்தவை';

  @override
  String get houseChoiceParking => 'பார்க்கிங்';

  @override
  String get houseParkingNone => 'வேண்டாம்';

  @override
  String get houseParkingBike => 'பைக்';

  @override
  String get houseParkingCar1 => '1 கார்';

  @override
  String get houseParkingCar2 => '2 கார்கள்';

  @override
  String get houseChoiceFacing => 'சாலை எந்த திசையில் உள்ளது?';

  @override
  String get houseFacingN => 'வடக்கு';

  @override
  String get houseFacingE => 'கிழக்கு';

  @override
  String get houseFacingS => 'தெற்கு';

  @override
  String get houseFacingW => 'மேற்கு';

  @override
  String get houseChoiceAlso => 'மேலும் வேண்டும்';

  @override
  String get houseChoiceVastu => 'வாஸ்து படி';

  @override
  String get houseChangeChoices => 'தேர்வுகளை மாற்று';

  @override
  String get houseChoicesSheetTitle => 'உங்கள் தேர்வுகளை மாற்றுங்கள்';

  @override
  String get houseChoicesSheetConfirm => 'புதிய வரைபடம் உருவாக்கு';

  @override
  String houseDesignOf(String n, String total) {
    return 'வடிவமைப்பு $n / $total';
  }

  @override
  String get houseNoteBedroomsShort =>
      'இந்த மனையில் நீங்கள் கேட்டதைவிட குறைவான படுக்கையறைகளே பொருந்தின.';

  @override
  String houseNoteRoomDropped(String room) {
    return 'இதற்கு இடம் இல்லை: $room';
  }

  @override
  String get houseNoteParkingReduced =>
      'இந்த மனையில் கேட்டதைவிட குறைவான பார்க்கிங்கே பொருந்தியது.';

  @override
  String houseNoteVastu(String rule) {
    return 'இந்த வாஸ்து விதியைப் பின்பற்ற முடியவில்லை: $rule';
  }

  @override
  String get houseVastuKitchenSe => 'தென்கிழக்கில் சமையலறை';

  @override
  String get houseVastuMasterSw => 'தென்மேற்கில் முதன்மைப் படுக்கையறை';

  @override
  String get houseVastuPoojaNe => 'வடகிழக்கில் பூஜை அறை';

  @override
  String get houseVastuNoToiletNe => 'வடகிழக்கில் கழிவறை கூடாது';

  @override
  String get houseVastuStairsSw => 'தெற்கு அல்லது மேற்கில் படிக்கட்டு';

  @override
  String get houseNoteNoPassage =>
      'மனை நடைபாதைக்கு மிகவும் குறுகலாக உள்ளது: அறைகள் ஒன்றுக்குள் ஒன்று திறக்கின்றன.';

  @override
  String get houseNoteUpperUnplanned =>
      'மனை படிக்கட்டுக்கு மிகவும் சிறியது: மேல் தளங்கள் திறந்தபடி விடப்பட்டுள்ளன.';

  @override
  String get houseRoomPassage => 'நடைபாதை';

  @override
  String get houseRoomPorch => 'போர்ட்டிகோ';

  @override
  String get houseRoomDress => 'உடை அறை';

  @override
  String get houseRoomOpenSpace => 'திறந்த வெளி';

  @override
  String get houseRoomGarden => 'தோட்டம்';

  @override
  String get houseRoomTerrace => 'மொட்டை மாடி';

  @override
  String get housePoojaRoom => 'பூஜை அறை';

  @override
  String get otpChange => 'மாற்று';

  @override
  String get otpAutoFill => 'SMS வந்ததும் குறியீடு தானாக நிரப்பப்படும்';

  @override
  String get otpNotReceived => 'குறியீடு வரவில்லையா?';

  @override
  String get signInHeadline => 'உங்கள் வீட்டின் வரைபடம், ஒரு நிமிடத்தில் தயார்';

  @override
  String get signInPitch =>
      'உங்கள் மனைக்கு வரைபடம், 3D மாதிரி மற்றும் கட்டுமானச் செலவு. இந்திய வீடுகளுக்காக.';

  @override
  String get signInTile3d => '3D மாதிரி';

  @override
  String get houseSectionPlot => '1 · உங்கள் மனை';

  @override
  String get houseSectionHome => '2 · உங்கள் வீடு';

  @override
  String get houseMoreOptions => 'மேலும் தேர்வுகள் · கழிப்பறைகள், தரம்';

  @override
  String get houseFewerOptions => 'குறைவான தேர்வுகள்';

  @override
  String get housePackCardTitle => 'உங்கள் கட்டுநருக்கான வீட்டுத் தொகுப்பு';

  @override
  String get housePackCardBody => 'வரைபடம், 3D படங்கள், செலவு, ஒரே PDF-ல்';

  @override
  String get housePackCardSend => 'அனுப்பு';

  @override
  String get paywallPerkPlan => 'உங்கள் மொழியில் வீட்டு வரைபடம்';

  @override
  String get paywallPerk3d => 'பகிர 3D மாதிரி';

  @override
  String get paywallPerkPack => 'செலவு மற்றும் கட்டுநருக்கு PDF';

  @override
  String get profileSignedInWith =>
      'உங்கள் மொபைல் எண்ணில் உள்நுழைந்துள்ளீர்கள்';

  @override
  String get profilePremium => 'பிரீமியம்';

  @override
  String profilePlansLeftLabel(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'இன்று மீதமுள்ள வரைபடங்கள்',
    );
    return '$_temp0';
  }

  @override
  String profilePlotsSavedLabel(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'சேமித்த மனைகள்',
    );
    return '$_temp0';
  }

  @override
  String get profileHelp => 'உதவி: அழைப்பு அல்லது WhatsApp';

  @override
  String get profileWhatsApp => 'WhatsApp';

  @override
  String get profilePolicies => 'விதிமுறைகள் மற்றும் கொள்கைகள்';
}
