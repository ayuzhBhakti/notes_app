// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Kannada (`kn`).
class AppLocalizationsKn extends AppLocalizations {
  AppLocalizationsKn([String locale = 'kn']) : super(locale);

  @override
  String get continueLabel => 'ಮುಂದುವರಿಸಿ';

  @override
  String get cancel => 'ರದ್ದುಮಾಡಿ';

  @override
  String get close => 'ಮುಚ್ಚಿ';

  @override
  String get retry => 'ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ';

  @override
  String get languageTitle => 'ನಿಮ್ಮ ಭಾಷೆ ಆಯ್ಕೆಮಾಡಿ';

  @override
  String get languageSubtitle => 'Choose your language';

  @override
  String get language => 'ಭಾಷೆ';

  @override
  String bootstrapFailed(String app) {
    return '$app ಪ್ರಾರಂಭವಾಗಲಿಲ್ಲ';
  }

  @override
  String phoneWelcome(String app) {
    return '$app ಗೆ ಸ್ವಾಗತ';
  }

  @override
  String get phoneSubtitle =>
      'ಸೈನ್ ಇನ್ ಮಾಡಲು ಅಥವಾ ಹೊಸ ಖಾತೆ ತೆರೆಯಲು ನಿಮ್ಮ ಮೊಬೈಲ್ ನಂಬರ್ ಹಾಕಿ.';

  @override
  String get phoneLabel => 'ಮೊಬೈಲ್ ನಂಬರ್';

  @override
  String get phoneTestMode => 'ಟೆಸ್ಟ್ ಮೋಡ್: SMS ಕಳುಹಿಸುವುದಿಲ್ಲ.';

  @override
  String get sendCode => 'ಕೋಡ್ ಕಳುಹಿಸಿ';

  @override
  String get phoneSmsNote => 'ನಾವು SMS ಮೂಲಕ 6 ಅಂಕಿಯ ಕೋಡ್ ಕಳುಹಿಸುತ್ತೇವೆ.';

  @override
  String get phoneEmpty => 'ನಿಮ್ಮ ಮೊಬೈಲ್ ನಂಬರ್ ಹಾಕಿ.';

  @override
  String get phoneInvalidIndia => 'ಸರಿಯಾದ 10 ಅಂಕಿಯ ಮೊಬೈಲ್ ನಂಬರ್ ಹಾಕಿ.';

  @override
  String get phoneInvalidOther => 'ಸರಿಯಾದ ಮೊಬೈಲ್ ನಂಬರ್ ಹಾಕಿ.';

  @override
  String countryLabel(String country, String code) {
    return 'ದೇಶ: $country, +$code';
  }

  @override
  String get countryTitle => 'ನಿಮ್ಮ ದೇಶ ಆಯ್ಕೆಮಾಡಿ';

  @override
  String get countrySearchHint => 'ದೇಶ ಅಥವಾ ಕೋಡ್ ಹುಡುಕಿ';

  @override
  String countryNoMatch(String query) {
    return '\"$query\" ಗೆ ಹೊಂದುವ ದೇಶವಿಲ್ಲ.';
  }

  @override
  String get changeNumber => 'ನಂಬರ್ ಬದಲಿಸಿ';

  @override
  String get otpTitle => 'ಕೋಡ್ ಹಾಕಿ';

  @override
  String otpSentTo(String phone) {
    return '$phone ಗೆ SMS ಮೂಲಕ ಕಳುಹಿಸಲಾಗಿದೆ';
  }

  @override
  String otpResendIn(String time) {
    return '$time ನಂತರ ಮತ್ತೆ ಕಳುಹಿಸಿ';
  }

  @override
  String get otpResend => 'ಕೋಡ್ ಮತ್ತೆ ಕಳುಹಿಸಿ';

  @override
  String otpTestMode(String code) {
    return 'ಟೆಸ್ಟ್ ಮೋಡ್: SMS ಕಳುಹಿಸುವುದಿಲ್ಲ. ಕೋಡ್ $code.';
  }

  @override
  String get verify => 'ಪರಿಶೀಲಿಸಿ';

  @override
  String get otpFieldLabel => '6 ಅಂಕಿಯ ಕೋಡ್';

  @override
  String get legalConsentLead => 'ಮುಂದುವರಿದರೆ ನೀವು ನಮ್ಮ ';

  @override
  String get termsOfService => 'ಸೇವಾ ನಿಯಮಗಳು';

  @override
  String get legalAnd => ' ಮತ್ತು ';

  @override
  String get privacyPolicy => 'ಗೌಪ್ಯತಾ ನೀತಿ';

  @override
  String get legalConsentTail => ' ಒಪ್ಪುತ್ತೀರಿ.';

  @override
  String get refundPolicy => 'ಮರುಪಾವತಿ ನೀತಿ';

  @override
  String get cancellationPolicy => 'ರದ್ದತಿ ನೀತಿ';

  @override
  String logoLabel(String app) {
    return '$app ಲೋಗೋ';
  }

  @override
  String paywallUnlock(String app) {
    return '$app ಅನ್‌ಲಾಕ್ ಮಾಡಿ';
  }

  @override
  String get paywallFeaturePlan => 'ಮನೆಯ ನಕ್ಷೆ';

  @override
  String get paywallFeatureCost => 'ಖರ್ಚಿನ ಅಂದಾಜು';

  @override
  String get paywallFeatureShare => 'ಸೇವ್ ಮಾಡಿ ಹಂಚಿಕೊಳ್ಳಿ';

  @override
  String get paywallFeatureCancel => 'ಯಾವಾಗ ಬೇಕಾದರೂ ರದ್ದು';

  @override
  String paywallPayNow(String trial) {
    return 'ಈಗ $trial ಪಾವತಿಸಿ';
  }

  @override
  String get paywallUpiSelect => 'UPI ಆ್ಯಪ್ ಆಯ್ಕೆಮಾಡಿ';

  @override
  String get paywallUpiSheetTitle => 'UPI AutoPay ಮೂಲಕ ಪಾವತಿಸಿ';

  @override
  String get payingWith => 'ಪಾವತಿ ಇದರಿಂದ';

  @override
  String autoPayMonth(String recurring) {
    return 'ನಂತರ $recurring/ತಿಂಗಳು UPI AutoPay ಮೂಲಕ · ಯಾವಾಗ ಬೇಕಾದರೂ ರದ್ದುಮಾಡಿ';
  }

  @override
  String autoPayWeek(String recurring) {
    return 'ನಂತರ $recurring/ವಾರ UPI AutoPay ಮೂಲಕ · ಯಾವಾಗ ಬೇಕಾದರೂ ರದ್ದುಮಾಡಿ';
  }

  @override
  String priceLabelMonth(String trial, String recurring) {
    return 'ಇಂದು $trial, ನಂತರ ತಿಂಗಳಿಗೆ $recurring';
  }

  @override
  String priceLabelWeek(String trial, String recurring) {
    return 'ಇಂದು $trial, ನಂತರ ವಾರಕ್ಕೆ $recurring';
  }

  @override
  String get paywallTestMode => 'ಟೆಸ್ಟ್ ಮೋಡ್: ಹಣ ಕಡಿತವಾಗುವುದಿಲ್ಲ.';

  @override
  String ratingLabel(String value, String caption) {
    return '5 ರಲ್ಲಿ $value ರೇಟಿಂಗ್. $caption';
  }

  @override
  String get previewVideoLabel => 'ಮುನ್ನೋಟ ವೀಡಿಯೊ';

  @override
  String get payOpeningUpi => 'ನಿಮ್ಮ UPI ಆ್ಯಪ್ ತೆರೆಯುತ್ತಿದೆ';

  @override
  String payOpeningApp(String app) {
    return '$app ತೆರೆಯುತ್ತಿದೆ';
  }

  @override
  String get payConfirming => 'ನಿಮ್ಮ ಪಾವತಿಯನ್ನು ಖಚಿತಪಡಿಸುತ್ತಿದ್ದೇವೆ';

  @override
  String get payPreparing => 'ನಿಮ್ಮ ಪಾವತಿ ಸಿದ್ಧವಾಗುತ್ತಿದೆ';

  @override
  String get payKeepOpen =>
      'ಇದಕ್ಕೆ ಕೆಲವು ಸೆಕೆಂಡುಗಳು ಬೇಕು. ದಯವಿಟ್ಟು ಆ್ಯಪ್ ತೆರೆದೇ ಇಡಿ.';

  @override
  String get noUpiApp =>
      'ಈ ಫೋನ್‌ನಲ್ಲಿ ಯಾವುದೇ UPI ಆ್ಯಪ್ ಸಿಗಲಿಲ್ಲ. PhonePe, Google Pay, Paytm ಅಥವಾ BHIM ಇನ್‌ಸ್ಟಾಲ್ ಮಾಡಿ, ನಂತರ ಮರಳಿ ಬನ್ನಿ.';

  @override
  String get errNetwork => 'ಸರ್ವರ್ ತಲುಪಲು ಆಗಲಿಲ್ಲ.';

  @override
  String get errNetworkHint => 'ಸಂಪರ್ಕ ಪರಿಶೀಲಿಸಿ ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get errTooMany => 'ತುಂಬಾ ಸಲ ಪ್ರಯತ್ನಿಸಿದ್ದೀರಿ.';

  @override
  String get errTooManyHint => 'ಒಂದು ನಿಮಿಷ ಕಾದು ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get errWrongCode => 'ಈ ಕೋಡ್ ಸರಿಯಿಲ್ಲ, ಅಥವಾ ಅದರ ಅವಧಿ ಮುಗಿದಿದೆ.';

  @override
  String get errWrongCodeHint => 'SMS ನೋಡಿ, ಅಥವಾ ಹೊಸ ಕೋಡ್ ಕೇಳಿ.';

  @override
  String get errSignedOut => 'ನೀವು ಲಾಗ್ ಔಟ್ ಆಗಿದ್ದೀರಿ. ಮತ್ತೆ ಸೈನ್ ಇನ್ ಮಾಡಿ.';

  @override
  String get errCountry => 'ಈ ದೇಶಕ್ಕೆ ಇನ್ನೂ ಕೋಡ್ ಕಳುಹಿಸಲು ಆಗುವುದಿಲ್ಲ.';

  @override
  String get errCountryHint => 'ಭಾರತದ ಮೊಬೈಲ್ ನಂಬರ್ ಬಳಸಿ.';

  @override
  String get errAlreadySubscribed => 'ನಿಮ್ಮ ಚಂದಾದಾರಿಕೆ ಈಗಾಗಲೇ ಸಕ್ರಿಯವಾಗಿದೆ.';

  @override
  String get errPlanChanged => 'ಬೆಲೆ ಬದಲಾಗಿದೆ. ದಯವಿಟ್ಟು ನೋಡಿ ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get errServer => 'ನಮ್ಮ ಕಡೆಯಿಂದ ಏನೋ ತಪ್ಪಾಗಿದೆ. ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String errCodeHint(String code) {
    return 'ದೋಷ ಕೋಡ್: $code';
  }

  @override
  String get errUpiUnavailable => 'ಆ UPI ಆ್ಯಪ್ ತೆರೆಯಲು ಆಗಲಿಲ್ಲ.';

  @override
  String get errUpiUnavailableHint => 'ಬೇರೆ UPI ಆ್ಯಪ್ ಆಯ್ಕೆಮಾಡಿ.';

  @override
  String get errDeclined => 'ಪಾವತಿ ಆಗಲಿಲ್ಲ.';

  @override
  String get errDeclinedHint =>
      'ಯಾವುದೇ ಹಣ ಕಡಿತವಾಗಿಲ್ಲ. ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ, ಅಥವಾ ಬೇರೆ UPI ಆ್ಯಪ್ ಬಳಸಿ.';

  @override
  String get errPending => 'ನಿಮ್ಮ ಪಾವತಿಯನ್ನು ಇನ್ನೂ ಖಚಿತಪಡಿಸುತ್ತಿದ್ದೇವೆ.';

  @override
  String get errPendingHint =>
      'ಇದಕ್ಕೆ ಒಂದು ನಿಮಿಷ ಆಗಬಹುದು. ಪಾವತಿ ಆಗಿದ್ದರೆ, ನೀವು ತಾನಾಗಿಯೇ ಒಳಗೆ ಹೋಗುತ್ತೀರಿ.';

  @override
  String get errSlowNetworkHint =>
      'ಸಂಪರ್ಕ ಪರಿಶೀಲಿಸಿ ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ. ಯಾವುದೇ ಹಣ ಕಡಿತವಾಗಿಲ್ಲ.';

  @override
  String get errUnsupported => 'ಈ ಫೋನ್‌ನಲ್ಲಿ ಪಾವತಿ ಲಭ್ಯವಿಲ್ಲ.';

  @override
  String get errGeneric => 'ಏನೋ ತಪ್ಪಾಗಿದೆ.';

  @override
  String get profileTitle => 'ಪ್ರೊಫೈಲ್';

  @override
  String get account => 'ಖಾತೆ';

  @override
  String aboutApp(String app) {
    return '$app ಬಗ್ಗೆ';
  }

  @override
  String get aboutSubtitle => 'ನಮ್ಮನ್ನು ಸಂಪರ್ಕಿಸಿ, ನಿಯಮಗಳು ಮತ್ತು ನೀತಿಗಳು';

  @override
  String get logOut => 'ಲಾಗ್ ಔಟ್';

  @override
  String get logOutTitle => 'ಲಾಗ್ ಔಟ್ ಮಾಡಬೇಕೇ?';

  @override
  String get logOutBody =>
      'ನಿಮ್ಮ ನಕ್ಷೆಗಳು ಮತ್ತು ಖರ್ಚುಗಳು ನಿಮ್ಮ ನಂಬರ್ ಜೊತೆ ಸೇವ್ ಆಗಿವೆ. ಮತ್ತೆ ಸೈನ್ ಇನ್ ಮಾಡಿದಾಗ ಇಲ್ಲೇ ಇರುತ್ತವೆ.';

  @override
  String get signedIn => 'ಸೈನ್ ಇನ್ ಆಗಿದೆ';

  @override
  String get callUs => 'ನಮಗೆ ಕರೆ ಮಾಡಿ';

  @override
  String get emailUs => 'ನಮಗೆ ಇಮೇಲ್ ಮಾಡಿ';

  @override
  String appVersion(String version, String build) {
    return 'ಆವೃತ್ತಿ $version ($build)';
  }

  @override
  String get houseTabHome => 'ಹೋಮ್';

  @override
  String get houseTabHistory => 'ಇತಿಹಾಸ';

  @override
  String get houseHomeTitle => 'ಮನೆಯ ನಕ್ಷೆ';

  @override
  String get houseHomeSubtitle =>
      'ನಿಮ್ಮ ನಿವೇಶನದ ವಿವರ ತುಂಬಿ, ನಕ್ಷೆ ಮತ್ತು ಖರ್ಚು ಪಡೆಯಿರಿ';

  @override
  String get houseSettings => 'ಸೆಟ್ಟಿಂಗ್‌ಗಳು';

  @override
  String housePlansLeft(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'ಇಂದು $n ನಕ್ಷೆಗಳು ಬಾಕಿ',
      one: 'ಇಂದು 1 ನಕ್ಷೆ ಬಾಕಿ',
    );
    return '$_temp0';
  }

  @override
  String get houseNoPlansLeft => 'ಇಂದಿನ ಮಿತಿ ಮುಗಿದಿದೆ';

  @override
  String get houseFieldPincode => 'ಕಟ್ಟುವ ಸ್ಥಳ (ಪಿನ್‌ಕೋಡ್)';

  @override
  String get houseFieldWidth => 'ಮುಂಭಾಗದ ಅಗಲ';

  @override
  String get houseFieldWidthHint => 'ರಸ್ತೆಯ ಕಡೆ';

  @override
  String get houseFieldLength => 'ನಿವೇಶನದ ಉದ್ದ';

  @override
  String get houseFieldLengthHint => 'ರಸ್ತೆಯಿಂದ ಹಿಂಭಾಗದವರೆಗೆ';

  @override
  String get houseFeet => 'ft';

  @override
  String get houseFieldFloors => 'ಎಷ್ಟು ಮಹಡಿಗಳು';

  @override
  String get houseFieldQuality => 'ನಿರ್ಮಾಣ ಗುಣಮಟ್ಟ';

  @override
  String get houseQualityBasic => 'ಬೇಸಿಕ್';

  @override
  String get houseQualityStandard => 'ಸ್ಟ್ಯಾಂಡರ್ಡ್';

  @override
  String get houseQualityPremium => 'ಪ್ರೀಮಿಯಂ';

  @override
  String get houseFieldScope => 'ಏನು ಕಟ್ಟಿಸುತ್ತಿದ್ದೀರಿ';

  @override
  String get houseScopeFull => 'ಪೂರ್ತಿ ಮನೆ';

  @override
  String get houseScopeStructure => 'ಕಟ್ಟಡ ರಚನೆ ಮಾತ್ರ';

  @override
  String get houseScopeFinishing => 'ಫಿನಿಶಿಂಗ್ ಮಾತ್ರ';

  @override
  String get houseMakeNaksha => 'ಮನೆಯ ನಕ್ಷೆ ಮಾಡಿ';

  @override
  String get houseGetKharcha => 'ಕಟ್ಟುವ ಖರ್ಚು ತಿಳಿಯಿರಿ';

  @override
  String get housePincodeError => 'ಸರಿಯಾದ 6 ಅಂಕಿಯ ಪಿನ್‌ಕೋಡ್ ಬರೆಯಿರಿ';

  @override
  String get houseSideError => '10 ರಿಂದ 200 ರ ನಡುವಿನ ಪೂರ್ಣ ಸಂಖ್ಯೆ ಬರೆಯಿರಿ';

  @override
  String get houseMakingNakshaTitle => 'ನಿಮ್ಮ ಮನೆಯ ನಕ್ಷೆ ತಯಾರಾಗುತ್ತಿದೆ…';

  @override
  String get houseMakingNakshaStep1 => 'ನಿವೇಶನದ ಅಳತೆ ನೋಡಲಾಗುತ್ತಿದೆ';

  @override
  String get houseMakingNakshaStep2 => 'ಕೋಣೆಗಳನ್ನು ಆಯ್ಕೆಮಾಡಲಾಗುತ್ತಿದೆ';

  @override
  String get houseMakingNakshaStep3 =>
      'ಕೋಣೆಗಳನ್ನು ನಿವೇಶನದಲ್ಲಿ ಹೊಂದಿಸಲಾಗುತ್ತಿದೆ';

  @override
  String get houseMakingNakshaStep4 => 'ಬಾಗಿಲುಗಳನ್ನು ಇಡಲಾಗುತ್ತಿದೆ';

  @override
  String get houseMakingKharchaTitle => 'ಖರ್ಚು ಲೆಕ್ಕ ಹಾಕಲಾಗುತ್ತಿದೆ…';

  @override
  String get houseMakingKharchaStep1 => 'ಒಟ್ಟು ವಿಸ್ತೀರ್ಣ ಲೆಕ್ಕ ಹಾಕಲಾಗುತ್ತಿದೆ';

  @override
  String get houseMakingKharchaStep2 => 'ದರ ಅನ್ವಯಿಸಲಾಗುತ್ತಿದೆ';

  @override
  String get houseMakingKharchaStep3 => 'ಖರ್ಚನ್ನು ವಿಭಾಗಿಸಲಾಗುತ್ತಿದೆ';

  @override
  String get houseMakingNote =>
      'ಇದಕ್ಕೆ ಸುಮಾರು ಒಂದು ನಿಮಿಷ ಆಗಬಹುದು. ದಯವಿಟ್ಟು ಸ್ಕ್ರೀನ್ ತೆರೆದೇ ಇಡಿ.';

  @override
  String get houseNaksha => 'ನಕ್ಷೆ';

  @override
  String get houseKharcha => 'ಖರ್ಚು';

  @override
  String get houseFloor0 => 'ನೆಲ ಮಹಡಿ';

  @override
  String get houseFloor1 => 'ಮೊದಲ ಮಹಡಿ';

  @override
  String get houseFloor2 => 'ಎರಡನೇ ಮಹಡಿ';

  @override
  String get houseFloor3 => 'ಮೂರನೇ ಮಹಡಿ';

  @override
  String houseFloorAbove(String n) {
    return 'ಮಹಡಿ $n';
  }

  @override
  String get houseRoad => 'ರಸ್ತೆ';

  @override
  String get houseChange => 'ಬೇರೆ ವಿನ್ಯಾಸ';

  @override
  String get houseUsesOnePlan => 'ಇಂದಿನ ನಕ್ಷೆಗಳಲ್ಲಿ 1 ಬಳಸಲಾಗುತ್ತದೆ';

  @override
  String get houseGetKharchaForThis => 'ಇದನ್ನು ಕಟ್ಟುವ ಖರ್ಚು ತಿಳಿಯಿರಿ';

  @override
  String get houseMakeNakshaForThis => 'ಇದರ ನಕ್ಷೆ ಮಾಡಿ';

  @override
  String get houseViewNaksha => 'ನಕ್ಷೆ ನೋಡಿ';

  @override
  String get houseViewKharcha => 'ಖರ್ಚು ನೋಡಿ';

  @override
  String get houseShare => 'ಹಂಚಿಕೊಳ್ಳಿ';

  @override
  String houseShareCaption(String app) {
    return '$app ಮೂಲಕ ಮಾಡಲಾಗಿದೆ';
  }

  @override
  String get houseNoNakshaYet => 'ಈ ನಿವೇಶನದ ನಕ್ಷೆ ಇನ್ನೂ ಮಾಡಿಲ್ಲ';

  @override
  String get houseNoKharchaYet => 'ಈ ನಿವೇಶನದ ಖರ್ಚು ಇನ್ನೂ ಲೆಕ್ಕ ಹಾಕಿಲ್ಲ';

  @override
  String get houseNakshaInProgress => 'ತಯಾರಾಗುತ್ತಿದೆ…';

  @override
  String get houseNakshaFailed => 'ನಕ್ಷೆ ಮಾಡಲು ಆಗಲಿಲ್ಲ. ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get houseConceptNote =>
      'ಇದು ಆಲೋಚನೆಗಾಗಿ ಮೊದಲ ರೇಖಾಚಿತ್ರ ಮಾತ್ರ. ಕಟ್ಟುವ ಮೊದಲು ಎಂಜಿನಿಯರ್ ಅಥವಾ ಆರ್ಕಿಟೆಕ್ಟ್ ಬಳಿ ಖಂಡಿತ ಪರಿಶೀಲಿಸಿ.';

  @override
  String get houseEstimate => 'ಅಂದಾಜು ಖರ್ಚು';

  @override
  String houseEstimateRange(String low, String high) {
    return '$low ರಿಂದ $high ನಡುವೆ';
  }

  @override
  String get houseEstimateNote =>
      'ಇದು ಅಂದಾಜು ಮಾತ್ರ, ಕೊಟೇಶನ್ ಅಲ್ಲ. ನಿಜವಾದ ಖರ್ಚು ಸ್ಥಳ, ಸಾಮಗ್ರಿ ಬೆಲೆ ಮತ್ತು ನಿಮ್ಮ ಗುತ್ತಿಗೆದಾರರ ಮೇಲೆ ಬದಲಾಗುತ್ತದೆ.';

  @override
  String get houseStatArea => 'ಒಟ್ಟು ವಿಸ್ತೀರ್ಣ';

  @override
  String get houseStatRate => 'ದರ';

  @override
  String get houseStatFloors => 'ಮಹಡಿಗಳು';

  @override
  String get houseBreakdown => 'ಹಣ ಎಲ್ಲೆಲ್ಲಿ';

  @override
  String get houseSqft => 'ಚ. ಅಡಿ';

  @override
  String get housePerSqft => 'ಪ್ರತಿ ಚ. ಅಡಿಗೆ';

  @override
  String get houseLakh => 'ಲಕ್ಷ';

  @override
  String get houseCrore => 'ಕೋಟಿ';

  @override
  String get houseThousand => 'ಸಾವಿರ';

  @override
  String get houseCostCement => 'ಸಿಮೆಂಟ್';

  @override
  String get houseCostSteel => 'ಕಬ್ಬಿಣ (ಸ್ಟೀಲ್)';

  @override
  String get houseCostSand => 'ಮರಳು ಮತ್ತು ಜಲ್ಲಿ';

  @override
  String get houseCostBricks => 'ಇಟ್ಟಿಗೆ / ಬ್ಲಾಕ್';

  @override
  String get houseCostLabour => 'ಕೂಲಿ';

  @override
  String get houseCostFlooring => 'ನೆಲಹಾಸು ಮತ್ತು ಟೈಲ್ಸ್';

  @override
  String get houseCostDoorsWindows => 'ಬಾಗಿಲು ಮತ್ತು ಕಿಟಕಿಗಳು';

  @override
  String get houseCostElectrical => 'ವಿದ್ಯುತ್ ಕೆಲಸ';

  @override
  String get houseCostPlumbing => 'ಪ್ಲಂಬಿಂಗ್ ಮತ್ತು ಸ್ಯಾನಿಟರಿ';

  @override
  String get houseCostPaint => 'ಪುಟ್ಟಿ ಮತ್ತು ಪೇಂಟ್';

  @override
  String get houseRoomLiving => 'ಹಾಲ್';

  @override
  String get houseRoomDining => 'ಊಟದ ಕೋಣೆ';

  @override
  String get houseRoomKitchen => 'ಅಡುಗೆಮನೆ';

  @override
  String get houseRoomBedroom => 'ಬೆಡ್‌ರೂಮ್';

  @override
  String get houseRoomMasterBedroom => 'ಮಾಸ್ಟರ್ ಬೆಡ್‌ರೂಮ್';

  @override
  String get houseRoomToilet => 'ಶೌಚಾಲಯ';

  @override
  String get houseRoomPooja => 'ದೇವರ ಕೋಣೆ';

  @override
  String get houseRoomParking => 'ಪಾರ್ಕಿಂಗ್';

  @override
  String get houseRoomStore => 'ಸ್ಟೋರ್';

  @override
  String get houseRoomUtility => 'ಯುಟಿಲಿಟಿ';

  @override
  String get houseRoomBalcony => 'ಬಾಲ್ಕನಿ';

  @override
  String get houseRoomStudy => 'ಅಧ್ಯಯನ ಕೋಣೆ';

  @override
  String get houseRoomLounge => 'ಲೌಂಜ್';

  @override
  String get houseRoomShop => 'ಅಂಗಡಿ';

  @override
  String get houseRoomStairs => 'ಮೆಟ್ಟಿಲು';

  @override
  String get houseRoomOther => 'ಕೋಣೆ';

  @override
  String get houseHistoryTitle => 'ಇತಿಹಾಸ';

  @override
  String get houseHistorySubtitle => 'ನೀವು ಸೇವ್ ಮಾಡಿದ ನಕ್ಷೆಗಳು ಮತ್ತು ಖರ್ಚುಗಳು';

  @override
  String get houseHistoryEmptyTitle => 'ಇಲ್ಲಿ ಇನ್ನೂ ಏನೂ ಇಲ್ಲ';

  @override
  String get houseHistoryEmptyBody =>
      'ನೀವು ಮಾಡುವ ನಕ್ಷೆಗಳು ಮತ್ತು ಖರ್ಚುಗಳು ಇಲ್ಲಿ ಸೇವ್ ಆಗುತ್ತವೆ.';

  @override
  String get houseHistoryError => 'ಇತಿಹಾಸ ತೆರೆಯಲು ಆಗಲಿಲ್ಲ';

  @override
  String get houseToday => 'ಇಂದು';

  @override
  String get houseErrorDailyLimit => 'ಇಂದಿನ ಮಿತಿ ಮುಗಿದಿದೆ. ನಾಳೆ ಮತ್ತೆ ಬನ್ನಿ.';

  @override
  String get houseErrorChangesUnavailable => 'ವಿನ್ಯಾಸ ಬದಲಿಸುವುದು ಈಗ ಲಭ್ಯವಿಲ್ಲ.';

  @override
  String get houseErrorChangesFailed =>
      'ಈಗ ಬದಲಾವಣೆ ಮಾಡಲು ಆಗಲಿಲ್ಲ. ನಿಮ್ಮ ನಕ್ಷೆಯನ್ನು ಹಿಂತಿರುಗಿಸಲಾಗಿದೆ, ಸ್ವಲ್ಪ ಸಮಯದ ನಂತರ ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get houseErrorChangesNotApplied =>
      'ಆ ಬದಲಾವಣೆಯನ್ನು ನಕ್ಷೆಯಲ್ಲಿ ಮಾಡಲು ಆಗಲಿಲ್ಲ. ಯಾವ ಕೋಣೆಗಳನ್ನು ಬದಲಿಸಬೇಕು ಎಂದು ಸ್ಪಷ್ಟವಾಗಿ ಬರೆದು ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get houseErrorFailed => 'ಈಗ ಮಾಡಲು ಆಗಲಿಲ್ಲ. ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get houseErrorNetwork =>
      'ಇಂಟರ್ನೆಟ್ ಇಲ್ಲ. ಸಂಪರ್ಕ ಪರಿಶೀಲಿಸಿ ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get houseErrorSignedOut =>
      'ನೀವು ಲಾಗ್ ಔಟ್ ಆಗಿದ್ದೀರಿ. ಮತ್ತೆ ಸೈನ್ ಇನ್ ಮಾಡಿ.';

  @override
  String get houseErrorSubscriptionRequired =>
      'ನಕ್ಷೆ ಮತ್ತು ಖರ್ಚು ಮಾಡಲು ಚಂದಾದಾರಿಕೆ ಬೇಕು.';

  @override
  String get house3dTab => '3D';

  @override
  String get house3dInside => 'ಒಳಗೆ';

  @override
  String get house3dOutside => 'ಹೊರಗೆ';

  @override
  String get house3dAllFloors => 'ಎಲ್ಲಾ';

  @override
  String get house3dHint =>
      'ತಿರುಗಿಸಲು ಬೆರಳಿನಿಂದ ಎಳೆಯಿರಿ · ಜೂಮ್‌ಗಾಗಿ ಎರಡು ಬೆರಳುಗಳಿಂದ ಹರಡಿ';

  @override
  String get house3dLabel => 'ಮನೆಯ 3D ಮಾದರಿ';

  @override
  String get housePackButton => 'ಮನೆಯ ಪ್ಯಾಕ್ (PDF) ಹಂಚಿಕೊಳ್ಳಿ';

  @override
  String get housePackMaking => 'ನಿಮ್ಮ ಮನೆಯ ಪ್ಯಾಕ್ ತಯಾರಾಗುತ್ತಿದೆ…';

  @override
  String get housePackFailed =>
      'ಮನೆಯ ಪ್ಯಾಕ್ ಮಾಡಲು ಆಗಲಿಲ್ಲ. ದಯವಿಟ್ಟು ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get housePackTitle => 'ಮನೆಯ ಪ್ಯಾಕ್';

  @override
  String get housePackSubtitle =>
      'ನಿಮ್ಮ ಮನೆಯ ನಕ್ಷೆ, 3D ಚಿತ್ರಗಳು ಮತ್ತು ಖರ್ಚು — ನಿಮ್ಮ ಬಿಲ್ಡರ್ ಅಥವಾ ಮೇಸ್ತ್ರಿಗೆ ತೋರಿಸಲು.';

  @override
  String get housePackPincode => 'ಪಿನ್‌ಕೋಡ್';

  @override
  String get housePackPlotSize => 'ಸೈಟ್ ಅಳತೆ';

  @override
  String get housePackDate => 'ದಿನಾಂಕ';

  @override
  String get housePackFront => 'ಹೊರಗೆ, ರಸ್ತೆಯ ಕಡೆಯಿಂದ';

  @override
  String get housePackMoreSides => 'ಹೊರಗೆ, ಇನ್ನೆರಡು ಕಡೆಗಳಿಂದ';

  @override
  String get housePackBackLeft => 'ಹಿಂದೆ, ಎಡಗಡೆಯಿಂದ';

  @override
  String get housePackRight => 'ಬಲಗಡೆಯಿಂದ';

  @override
  String get housePackInside => 'ಒಳಗೆ, 3D ಯಲ್ಲಿ';

  @override
  String get housePackRooms => 'ಕೋಣೆಗಳು';

  @override
  String get housePackRoom => 'ಕೋಣೆ';

  @override
  String get housePackSize => 'ಅಳತೆ';

  @override
  String get housePackArea => 'ವಿಸ್ತೀರ್ಣ';

  @override
  String get housePackNoCost =>
      'ಖರ್ಚು: ಇನ್ನೂ ಲೆಕ್ಕ ಹಾಕಿಲ್ಲ. ಆ್ಯಪ್‌ನಲ್ಲಿ ಖರ್ಚು ಟ್ಯಾಬ್ ತೆರೆದು ಪಡೆಯಿರಿ.';

  @override
  String housePackPage(String n, String total) {
    return 'ಪುಟ $n / $total';
  }

  @override
  String get houseChoicesTitle => 'ನಿಮ್ಮ ಆಯ್ಕೆಗಳು';

  @override
  String get houseChoiceAuto => 'ಸ್ವಯಂ';

  @override
  String get houseChoiceBedrooms => 'ಬೆಡ್‌ರೂಮ್‌ಗಳು';

  @override
  String get houseChoiceToilets => 'ಶೌಚಾಲಯಗಳು';

  @override
  String get houseToiletCommon => 'ಸಾಮಾನ್ಯ ಮಾತ್ರ';

  @override
  String get houseToiletOneAttached => 'ಒಂದು ಅಟ್ಯಾಚ್ಡ್';

  @override
  String get houseToiletAllAttached => 'ಎಲ್ಲವೂ ಅಟ್ಯಾಚ್ಡ್';

  @override
  String get houseChoiceParking => 'ಪಾರ್ಕಿಂಗ್';

  @override
  String get houseParkingNone => 'ಬೇಡ';

  @override
  String get houseParkingBike => 'ಬೈಕ್';

  @override
  String get houseParkingCar1 => '1 ಕಾರು';

  @override
  String get houseParkingCar2 => '2 ಕಾರುಗಳು';

  @override
  String get houseChoiceFacing => 'ರಸ್ತೆ ಯಾವ ದಿಕ್ಕಿನಲ್ಲಿದೆ?';

  @override
  String get houseFacingN => 'ಉತ್ತರ';

  @override
  String get houseFacingE => 'ಪೂರ್ವ';

  @override
  String get houseFacingS => 'ದಕ್ಷಿಣ';

  @override
  String get houseFacingW => 'ಪಶ್ಚಿಮ';

  @override
  String get houseChoiceAlso => 'ಇನ್ನೂ ಬೇಕು';

  @override
  String get houseChoiceVastu => 'ವಾಸ್ತು ಪ್ರಕಾರ';

  @override
  String get houseChangeChoices => 'ಆಯ್ಕೆಗಳನ್ನು ಬದಲಿಸಿ';

  @override
  String get houseChoicesSheetTitle => 'ನಿಮ್ಮ ಆಯ್ಕೆಗಳನ್ನು ಬದಲಿಸಿ';

  @override
  String get houseChoicesSheetConfirm => 'ಹೊಸ ನಕ್ಷೆ ಮಾಡಿ';

  @override
  String houseDesignOf(String n, String total) {
    return 'ವಿನ್ಯಾಸ $n / $total';
  }

  @override
  String get houseNoteBedroomsShort =>
      'ಈ ಪ್ಲಾಟ್‌ನಲ್ಲಿ ನೀವು ಕೇಳಿದ್ದಕ್ಕಿಂತ ಕಡಿಮೆ ಬೆಡ್‌ರೂಮ್‌ಗಳು ಸರಿಹೊಂದಿದವು.';

  @override
  String houseNoteRoomDropped(String room) {
    return 'ಇದಕ್ಕೆ ಜಾಗ ಸಾಲಲಿಲ್ಲ: $room';
  }

  @override
  String get houseNoteParkingReduced =>
      'ಈ ಪ್ಲಾಟ್‌ನಲ್ಲಿ ಕೇಳಿದ್ದಕ್ಕಿಂತ ಕಡಿಮೆ ಪಾರ್ಕಿಂಗ್ ಸರಿಹೊಂದಿತು.';

  @override
  String houseNoteVastu(String rule) {
    return 'ಈ ವಾಸ್ತು ನಿಯಮ ಪಾಲಿಸಲಾಗಲಿಲ್ಲ: $rule';
  }

  @override
  String get houseVastuKitchenSe => 'ಆಗ್ನೇಯದಲ್ಲಿ ಅಡುಗೆಮನೆ';

  @override
  String get houseVastuMasterSw => 'ನೈಋತ್ಯದಲ್ಲಿ ಮಾಸ್ಟರ್ ಬೆಡ್‌ರೂಮ್';

  @override
  String get houseVastuPoojaNe => 'ಈಶಾನ್ಯದಲ್ಲಿ ಪೂಜಾ ಕೋಣೆ';

  @override
  String get houseVastuNoToiletNe => 'ಈಶಾನ್ಯದಲ್ಲಿ ಶೌಚಾಲಯ ಬೇಡ';

  @override
  String get houseVastuStairsSw => 'ದಕ್ಷಿಣ ಅಥವಾ ಪಶ್ಚಿಮದಲ್ಲಿ ಮೆಟ್ಟಿಲು';

  @override
  String get houseNoteNoPassage =>
      'ಪ್ಲಾಟ್ ಪ್ಯಾಸೇಜ್‌ಗೆ ತುಂಬಾ ಕಿರಿದಾಗಿದೆ: ಕೋಣೆಗಳು ಒಂದರೊಳಗೊಂದು ತೆರೆಯುತ್ತವೆ.';

  @override
  String get houseNoteUpperUnplanned =>
      'ಪ್ಲಾಟ್ ಮೆಟ್ಟಿಲಿಗೆ ತುಂಬಾ ಚಿಕ್ಕದು: ಮೇಲಿನ ಮಹಡಿಗಳನ್ನು ಖಾಲಿ ಬಿಡಲಾಗಿದೆ.';

  @override
  String get houseRoomPassage => 'ಪ್ಯಾಸೇಜ್';

  @override
  String get houseRoomPorch => 'ಪೋರ್ಟಿಕೋ';

  @override
  String get houseRoomDress => 'ಡ್ರೆಸ್ಸಿಂಗ್';

  @override
  String get houseRoomOpenSpace => 'ಖಾಲಿ ಜಾಗ';

  @override
  String get houseRoomGarden => 'ಉದ್ಯಾನ';

  @override
  String get houseRoomTerrace => 'ಟೆರೇಸ್';

  @override
  String get housePoojaRoom => 'ಪೂಜಾ ಕೋಣೆ';

  @override
  String get otpChange => 'ಬದಲಿಸಿ';

  @override
  String get otpAutoFill => 'SMS ಬಂದ ತಕ್ಷಣ ಕೋಡ್ ತಾನಾಗಿಯೇ ತುಂಬುತ್ತದೆ';

  @override
  String get otpNotReceived => 'ಕೋಡ್ ಬರಲಿಲ್ಲವೇ?';

  @override
  String get signInHeadline => 'ನಿಮ್ಮ ಮನೆಯ ನಕ್ಷೆ, ಒಂದು ನಿಮಿಷದಲ್ಲಿ ಸಿದ್ಧ';

  @override
  String get signInPitch =>
      'ನಿಮ್ಮ ನಿವೇಶನಕ್ಕೆ ನಕ್ಷೆ, 3D ಮಾದರಿ ಮತ್ತು ಕಟ್ಟಡದ ವೆಚ್ಚ. ಭಾರತೀಯ ಮನೆಗಳಿಗಾಗಿ.';

  @override
  String get signInTile3d => '3D ಮಾದರಿ';

  @override
  String get houseSectionPlot => '1 · ನಿಮ್ಮ ನಿವೇಶನ';

  @override
  String get houseSectionHome => '2 · ನಿಮ್ಮ ಮನೆ';

  @override
  String get houseMoreOptions => 'ಇನ್ನಷ್ಟು ಆಯ್ಕೆಗಳು · ಶೌಚಾಲಯ, ಗುಣಮಟ್ಟ';

  @override
  String get houseFewerOptions => 'ಕಡಿಮೆ ಆಯ್ಕೆಗಳು';

  @override
  String get housePackCardTitle => 'ನಿಮ್ಮ ಬಿಲ್ಡರ್‌ಗಾಗಿ ಮನೆಯ ಪ್ಯಾಕ್';

  @override
  String get housePackCardBody =>
      'ನಕ್ಷೆ, 3D ಚಿತ್ರಗಳು ಮತ್ತು ವೆಚ್ಚ, ಒಂದೇ PDF ನಲ್ಲಿ';

  @override
  String get housePackCardSend => 'ಕಳುಹಿಸಿ';

  @override
  String get paywallPerkPlan => 'ನಿಮ್ಮ ಭಾಷೆಯಲ್ಲಿ ಮನೆಯ ನಕ್ಷೆ';

  @override
  String get paywallPerk3d => 'ಹಂಚಿಕೊಳ್ಳಲು 3D ಮಾದರಿ';

  @override
  String get paywallPerkPack => 'ವೆಚ್ಚ ಮತ್ತು ಬಿಲ್ಡರ್‌ಗೆ PDF';

  @override
  String get profileSignedInWith => 'ನಿಮ್ಮ ಮೊಬೈಲ್ ನಂಬರ್‌ನಿಂದ ಸೈನ್ ಇನ್';

  @override
  String get profilePremium => 'ಪ್ರೀಮಿಯಂ';

  @override
  String profilePlansLeftLabel(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'ಇಂದು ಉಳಿದ ನಕ್ಷೆಗಳು',
    );
    return '$_temp0';
  }

  @override
  String profilePlotsSavedLabel(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'ಉಳಿಸಿದ ನಿವೇಶನಗಳು',
    );
    return '$_temp0';
  }

  @override
  String get profileHelp => 'ಸಹಾಯ: ಕರೆ ಅಥವಾ WhatsApp';

  @override
  String get profileWhatsApp => 'WhatsApp';

  @override
  String get profilePolicies => 'ನಿಯಮಗಳು ಮತ್ತು ನೀತಿಗಳು';
}
