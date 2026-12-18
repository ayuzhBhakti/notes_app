// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Malayalam (`ml`).
class AppLocalizationsMl extends AppLocalizations {
  AppLocalizationsMl([String locale = 'ml']) : super(locale);

  @override
  String get continueLabel => 'തുടരുക';

  @override
  String get cancel => 'റദ്ദാക്കുക';

  @override
  String get close => 'അടയ്ക്കുക';

  @override
  String get retry => 'വീണ്ടും ശ്രമിക്കുക';

  @override
  String get languageTitle => 'നിങ്ങളുടെ ഭാഷ തിരഞ്ഞെടുക്കൂ';

  @override
  String get languageSubtitle => 'Choose your language';

  @override
  String get language => 'ഭാഷ';

  @override
  String bootstrapFailed(String app) {
    return '$app തുറക്കാൻ കഴിഞ്ഞില്ല';
  }

  @override
  String phoneWelcome(String app) {
    return '$app-ലേക്ക് സ്വാഗതം';
  }

  @override
  String get phoneSubtitle =>
      'സൈൻ ഇൻ ചെയ്യാനോ പുതിയ അക്കൗണ്ട് തുടങ്ങാനോ നിങ്ങളുടെ മൊബൈൽ നമ്പർ നൽകൂ.';

  @override
  String get phoneLabel => 'മൊബൈൽ നമ്പർ';

  @override
  String get phoneTestMode => 'ടെസ്റ്റ് മോഡ്: SMS അയയ്ക്കില്ല.';

  @override
  String get sendCode => 'കോഡ് അയയ്ക്കുക';

  @override
  String get phoneSmsNote => 'ഞങ്ങൾ SMS വഴി 6 അക്ക കോഡ് അയയ്ക്കും.';

  @override
  String get phoneEmpty => 'നിങ്ങളുടെ മൊബൈൽ നമ്പർ നൽകൂ.';

  @override
  String get phoneInvalidIndia => 'ശരിയായ 10 അക്ക മൊബൈൽ നമ്പർ നൽകൂ.';

  @override
  String get phoneInvalidOther => 'ശരിയായ മൊബൈൽ നമ്പർ നൽകൂ.';

  @override
  String countryLabel(String country, String code) {
    return 'രാജ്യം: $country, +$code';
  }

  @override
  String get countryTitle => 'നിങ്ങളുടെ രാജ്യം തിരഞ്ഞെടുക്കൂ';

  @override
  String get countrySearchHint => 'രാജ്യമോ കോഡോ തിരയൂ';

  @override
  String countryNoMatch(String query) {
    return '\"$query\" എന്നതിന് യോജിക്കുന്ന രാജ്യമില്ല.';
  }

  @override
  String get changeNumber => 'നമ്പർ മാറ്റുക';

  @override
  String get otpTitle => 'കോഡ് നൽകൂ';

  @override
  String otpSentTo(String phone) {
    return '$phone എന്ന നമ്പറിലേക്ക് SMS വഴി അയച്ചു';
  }

  @override
  String otpResendIn(String time) {
    return '$time കഴിഞ്ഞ് വീണ്ടും അയയ്ക്കാം';
  }

  @override
  String get otpResend => 'കോഡ് വീണ്ടും അയയ്ക്കുക';

  @override
  String otpTestMode(String code) {
    return 'ടെസ്റ്റ് മോഡ്: SMS അയയ്ക്കില്ല. കോഡ് $code ആണ്.';
  }

  @override
  String get verify => 'സ്ഥിരീകരിക്കുക';

  @override
  String get otpFieldLabel => '6 അക്ക കോഡ്';

  @override
  String get legalConsentLead => 'തുടരുന്നതിലൂടെ നിങ്ങൾ ഞങ്ങളുടെ ';

  @override
  String get termsOfService => 'സേവന നിബന്ധനകൾ';

  @override
  String get legalAnd => ', ';

  @override
  String get privacyPolicy => 'സ്വകാര്യതാ നയം';

  @override
  String get legalConsentTail => ' എന്നിവ അംഗീകരിക്കുന്നു.';

  @override
  String get refundPolicy => 'റീഫണ്ട് നയം';

  @override
  String get cancellationPolicy => 'റദ്ദാക്കൽ നയം';

  @override
  String logoLabel(String app) {
    return '$app ലോഗോ';
  }

  @override
  String paywallUnlock(String app) {
    return '$app അൺലോക്ക് ചെയ്യൂ';
  }

  @override
  String get paywallFeaturePlan => 'വീടിന്റെ പ്ലാൻ';

  @override
  String get paywallFeatureCost => 'ചെലവ് കണക്ക്';

  @override
  String get paywallFeatureShare => 'സേവ് ചെയ്ത് പങ്കിടൂ';

  @override
  String get paywallFeatureCancel => 'എപ്പോൾ വേണമെങ്കിലും റദ്ദാക്കാം';

  @override
  String paywallPayNow(String trial) {
    return 'ഇപ്പോൾ $trial അടയ്ക്കൂ';
  }

  @override
  String get paywallUpiSelect => 'UPI ആപ്പ് തിരഞ്ഞെടുക്കൂ';

  @override
  String get paywallUpiSheetTitle => 'UPI AutoPay വഴി പണമടയ്ക്കൂ';

  @override
  String get payingWith => 'പേയ്‌മെന്റ് ഇതിലൂടെ';

  @override
  String autoPayMonth(String recurring) {
    return 'തുടർന്ന് $recurring/മാസം UPI AutoPay വഴി · എപ്പോൾ വേണമെങ്കിലും റദ്ദാക്കാം';
  }

  @override
  String autoPayWeek(String recurring) {
    return 'തുടർന്ന് $recurring/ആഴ്ച UPI AutoPay വഴി · എപ്പോൾ വേണമെങ്കിലും റദ്ദാക്കാം';
  }

  @override
  String priceLabelMonth(String trial, String recurring) {
    return 'ഇന്ന് $trial, തുടർന്ന് മാസം $recurring';
  }

  @override
  String priceLabelWeek(String trial, String recurring) {
    return 'ഇന്ന് $trial, തുടർന്ന് ആഴ്ചയിൽ $recurring';
  }

  @override
  String get paywallTestMode => 'ടെസ്റ്റ് മോഡ്: പണം ഈടാക്കില്ല.';

  @override
  String ratingLabel(String value, String caption) {
    return '5-ൽ $value റേറ്റിംഗ്. $caption';
  }

  @override
  String get previewVideoLabel => 'പ്രിവ്യൂ വീഡിയോ';

  @override
  String get payOpeningUpi => 'നിങ്ങളുടെ UPI ആപ്പ് തുറക്കുന്നു';

  @override
  String payOpeningApp(String app) {
    return '$app തുറക്കുന്നു';
  }

  @override
  String get payConfirming => 'നിങ്ങളുടെ പേയ്‌മെന്റ് സ്ഥിരീകരിക്കുന്നു';

  @override
  String get payPreparing => 'നിങ്ങളുടെ പേയ്‌മെന്റ് തയ്യാറാക്കുന്നു';

  @override
  String get payKeepOpen =>
      'ഇതിന് കുറച്ച് സെക്കൻഡുകൾ എടുക്കും. ദയവായി ആപ്പ് തുറന്നുവെക്കൂ.';

  @override
  String get noUpiApp =>
      'ഈ ഫോണിൽ UPI ആപ്പ് ഒന്നും കണ്ടില്ല. PhonePe, Google Pay, Paytm അല്ലെങ്കിൽ BHIM ഇൻസ്റ്റാൾ ചെയ്ത് തിരികെ വരൂ.';

  @override
  String get errNetwork => 'സെർവറിലേക്ക് എത്താനായില്ല.';

  @override
  String get errNetworkHint => 'കണക്ഷൻ പരിശോധിച്ച് വീണ്ടും ശ്രമിക്കൂ.';

  @override
  String get errTooMany => 'വളരെയധികം ശ്രമങ്ങൾ.';

  @override
  String get errTooManyHint => 'ഒരു മിനിറ്റ് കാത്തിരുന്ന് വീണ്ടും ശ്രമിക്കൂ.';

  @override
  String get errWrongCode => 'ഈ കോഡ് ശരിയല്ല, അല്ലെങ്കിൽ അതിന്റെ സമയം കഴിഞ്ഞു.';

  @override
  String get errWrongCodeHint =>
      'SMS പരിശോധിക്കൂ, അല്ലെങ്കിൽ പുതിയ കോഡ് ചോദിക്കൂ.';

  @override
  String get errSignedOut => 'നിങ്ങൾ ലോഗ് ഔട്ട് ആയി. വീണ്ടും സൈൻ ഇൻ ചെയ്യൂ.';

  @override
  String get errCountry => 'ഈ രാജ്യത്തേക്ക് ഇപ്പോൾ കോഡ് അയയ്ക്കാനാവില്ല.';

  @override
  String get errCountryHint => 'ഇന്ത്യൻ മൊബൈൽ നമ്പർ ഉപയോഗിക്കൂ.';

  @override
  String get errAlreadySubscribed =>
      'നിങ്ങളുടെ സബ്‌സ്‌ക്രിപ്‌ഷൻ ഇതിനകം സജീവമാണ്.';

  @override
  String get errPlanChanged =>
      'വില മാറി. ദയവായി പരിശോധിച്ച് വീണ്ടും ശ്രമിക്കൂ.';

  @override
  String get errServer =>
      'ഞങ്ങളുടെ ഭാഗത്ത് എന്തോ പിശക് സംഭവിച്ചു. വീണ്ടും ശ്രമിക്കൂ.';

  @override
  String errCodeHint(String code) {
    return 'പിശക് കോഡ്: $code';
  }

  @override
  String get errUpiUnavailable => 'ആ UPI ആപ്പ് തുറക്കാനായില്ല.';

  @override
  String get errUpiUnavailableHint => 'മറ്റൊരു UPI ആപ്പ് തിരഞ്ഞെടുക്കൂ.';

  @override
  String get errDeclined => 'പേയ്‌മെന്റ് നടന്നില്ല.';

  @override
  String get errDeclinedHint =>
      'പണം ഒന്നും ഈടാക്കിയിട്ടില്ല. വീണ്ടും ശ്രമിക്കൂ, അല്ലെങ്കിൽ മറ്റൊരു UPI ആപ്പ് ഉപയോഗിക്കൂ.';

  @override
  String get errPending =>
      'ഞങ്ങൾ ഇപ്പോഴും നിങ്ങളുടെ പേയ്‌മെന്റ് സ്ഥിരീകരിക്കുകയാണ്.';

  @override
  String get errPendingHint =>
      'ഇതിന് ഒരു മിനിറ്റ് എടുത്തേക്കാം. പേയ്‌മെന്റ് നടന്നിട്ടുണ്ടെങ്കിൽ, നിങ്ങൾ സ്വയം അകത്ത് കയറും.';

  @override
  String get errSlowNetworkHint =>
      'കണക്ഷൻ പരിശോധിച്ച് വീണ്ടും ശ്രമിക്കൂ. പണം ഒന്നും ഈടാക്കിയിട്ടില്ല.';

  @override
  String get errUnsupported => 'ഈ ഫോണിൽ പേയ്‌മെന്റ് ലഭ്യമല്ല.';

  @override
  String get errGeneric => 'എന്തോ പിശക് സംഭവിച്ചു.';

  @override
  String get profileTitle => 'പ്രൊഫൈൽ';

  @override
  String get account => 'അക്കൗണ്ട്';

  @override
  String aboutApp(String app) {
    return '$app-നെക്കുറിച്ച്';
  }

  @override
  String get aboutSubtitle => 'ഞങ്ങളെ ബന്ധപ്പെടാൻ, നിബന്ധനകളും നയങ്ങളും';

  @override
  String get logOut => 'ലോഗ് ഔട്ട്';

  @override
  String get logOutTitle => 'ലോഗ് ഔട്ട് ചെയ്യണോ?';

  @override
  String get logOutBody =>
      'നിങ്ങളുടെ പ്ലാനുകളും ചെലവുകളും നിങ്ങളുടെ നമ്പറിനൊപ്പം സേവ് ചെയ്തിട്ടുണ്ട്. വീണ്ടും സൈൻ ഇൻ ചെയ്യുമ്പോൾ ഇവിടെത്തന്നെ ഉണ്ടാകും.';

  @override
  String get signedIn => 'സൈൻ ഇൻ ചെയ്തു';

  @override
  String get callUs => 'ഞങ്ങളെ വിളിക്കൂ';

  @override
  String get emailUs => 'ഞങ്ങൾക്ക് ഇമെയിൽ ചെയ്യൂ';

  @override
  String appVersion(String version, String build) {
    return 'പതിപ്പ് $version ($build)';
  }

  @override
  String get houseTabHome => 'ഹോം';

  @override
  String get houseTabHistory => 'ചരിത്രം';

  @override
  String get houseHomeTitle => 'വീടിന്റെ പ്ലാൻ';

  @override
  String get houseHomeSubtitle =>
      'നിങ്ങളുടെ പ്ലോട്ടിന്റെ വിവരങ്ങൾ നൽകി പ്ലാനും ചെലവും നേടൂ';

  @override
  String get houseSettings => 'ക്രമീകരണങ്ങൾ';

  @override
  String housePlansLeft(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'ഇന്ന് $n പ്ലാനുകൾ ബാക്കി',
      one: 'ഇന്ന് 1 പ്ലാൻ ബാക്കി',
    );
    return '$_temp0';
  }

  @override
  String get houseNoPlansLeft => 'ഇന്നത്തെ പരിധി കഴിഞ്ഞു';

  @override
  String get houseFieldPincode => 'നിർമ്മിക്കുന്ന സ്ഥലം (പിൻകോഡ്)';

  @override
  String get houseFieldWidth => 'മുൻവശത്തെ വീതി';

  @override
  String get houseFieldWidthHint => 'റോഡിനോട് ചേർന്ന്';

  @override
  String get houseFieldLength => 'പ്ലോട്ടിന്റെ നീളം';

  @override
  String get houseFieldLengthHint => 'റോഡ് മുതൽ പിൻവശം വരെ';

  @override
  String get houseFeet => 'ft';

  @override
  String get houseFieldFloors => 'എത്ര നിലകൾ';

  @override
  String get houseFieldQuality => 'നിർമ്മാണ നിലവാരം';

  @override
  String get houseQualityBasic => 'ബേസിക്';

  @override
  String get houseQualityStandard => 'സ്റ്റാൻഡേർഡ്';

  @override
  String get houseQualityPremium => 'പ്രീമിയം';

  @override
  String get houseFieldScope => 'എന്താണ് നിർമ്മിക്കുന്നത്';

  @override
  String get houseScopeFull => 'മുഴുവൻ വീട്';

  @override
  String get houseScopeStructure => 'ഘടന മാത്രം';

  @override
  String get houseScopeFinishing => 'ഫിനിഷിംഗ് മാത്രം';

  @override
  String get houseMakeNaksha => 'വീടിന്റെ പ്ലാൻ ഉണ്ടാക്കൂ';

  @override
  String get houseGetKharcha => 'നിർമ്മാണ ചെലവ് അറിയൂ';

  @override
  String get housePincodeError => 'ശരിയായ 6 അക്ക പിൻകോഡ് എഴുതൂ';

  @override
  String get houseSideError => '10 മുതൽ 200 വരെയുള്ള ഒരു പൂർണ്ണസംഖ്യ എഴുതൂ';

  @override
  String get houseMakingNakshaTitle =>
      'നിങ്ങളുടെ വീടിന്റെ പ്ലാൻ തയ്യാറാകുന്നു…';

  @override
  String get houseMakingNakshaStep1 => 'പ്ലോട്ടിന്റെ അളവ് നോക്കുന്നു';

  @override
  String get houseMakingNakshaStep2 => 'മുറികൾ തിരഞ്ഞെടുക്കുന്നു';

  @override
  String get houseMakingNakshaStep3 => 'മുറികൾ പ്ലോട്ടിൽ ക്രമീകരിക്കുന്നു';

  @override
  String get houseMakingNakshaStep4 => 'വാതിലുകൾ വെക്കുന്നു';

  @override
  String get houseMakingKharchaTitle => 'ചെലവ് കണക്കാക്കുന്നു…';

  @override
  String get houseMakingKharchaStep1 => 'ആകെ വിസ്തീർണ്ണം കണക്കാക്കുന്നു';

  @override
  String get houseMakingKharchaStep2 => 'നിരക്ക് ചേർക്കുന്നു';

  @override
  String get houseMakingKharchaStep3 => 'ചെലവ് ഇനം തിരിക്കുന്നു';

  @override
  String get houseMakingNote =>
      'ഇതിന് ഏകദേശം ഒരു മിനിറ്റ് എടുത്തേക്കാം. ദയവായി സ്ക്രീൻ തുറന്നുവെക്കൂ.';

  @override
  String get houseNaksha => 'പ്ലാൻ';

  @override
  String get houseKharcha => 'ചെലവ്';

  @override
  String get houseFloor0 => 'താഴത്തെ നില';

  @override
  String get houseFloor1 => 'ഒന്നാം നില';

  @override
  String get houseFloor2 => 'രണ്ടാം നില';

  @override
  String get houseFloor3 => 'മൂന്നാം നില';

  @override
  String houseFloorAbove(String n) {
    return 'നില $n';
  }

  @override
  String get houseRoad => 'റോഡ്';

  @override
  String get houseChange => 'മറ്റൊരു ഡിസൈൻ';

  @override
  String get houseUsesOnePlan => 'ഇന്നത്തെ പ്ലാനുകളിൽ 1 ഉപയോഗിക്കും';

  @override
  String get houseGetKharchaForThis => 'ഇത് നിർമ്മിക്കാനുള്ള ചെലവ് അറിയൂ';

  @override
  String get houseMakeNakshaForThis => 'ഇതിന്റെ പ്ലാൻ ഉണ്ടാക്കൂ';

  @override
  String get houseViewNaksha => 'പ്ലാൻ കാണൂ';

  @override
  String get houseViewKharcha => 'ചെലവ് കാണൂ';

  @override
  String get houseShare => 'പങ്കിടൂ';

  @override
  String houseShareCaption(String app) {
    return '$app ഉപയോഗിച്ച് ഉണ്ടാക്കിയത്';
  }

  @override
  String get houseNoNakshaYet =>
      'ഈ പ്ലോട്ടിന്റെ പ്ലാൻ ഇതുവരെ ഉണ്ടാക്കിയിട്ടില്ല';

  @override
  String get houseNoKharchaYet =>
      'ഈ പ്ലോട്ടിന്റെ ചെലവ് ഇതുവരെ കണക്കാക്കിയിട്ടില്ല';

  @override
  String get houseNakshaInProgress => 'തയ്യാറാകുന്നു…';

  @override
  String get houseNakshaFailed => 'പ്ലാൻ ഉണ്ടാക്കാനായില്ല. വീണ്ടും ശ്രമിക്കൂ.';

  @override
  String get houseConceptNote =>
      'ഇത് ആശയങ്ങൾക്കായുള്ള ആദ്യ രൂപരേഖ മാത്രമാണ്. നിർമ്മിക്കുന്നതിന് മുമ്പ് ഒരു എഞ്ചിനീയറെയോ ആർക്കിടെക്റ്റിനെയോ കൊണ്ട് നിർബന്ധമായും പരിശോധിപ്പിക്കൂ.';

  @override
  String get houseEstimate => 'കണക്കാക്കിയ ചെലവ്';

  @override
  String houseEstimateRange(String low, String high) {
    return '$low മുതൽ $high വരെ';
  }

  @override
  String get houseEstimateNote =>
      'ഇത് ഒരു ഏകദേശ കണക്ക് മാത്രമാണ്, ക്വട്ടേഷൻ അല്ല. യഥാർത്ഥ ചെലവ് സ്ഥലം, സാധനങ്ങളുടെ വില, നിങ്ങളുടെ കരാറുകാരൻ എന്നിവ അനുസരിച്ച് മാറും.';

  @override
  String get houseStatArea => 'ആകെ വിസ്തീർണ്ണം';

  @override
  String get houseStatRate => 'നിരക്ക്';

  @override
  String get houseStatFloors => 'നിലകൾ';

  @override
  String get houseBreakdown => 'പണം എവിടെയെല്ലാം';

  @override
  String get houseSqft => 'ച. അടി';

  @override
  String get housePerSqft => 'ഒരു ച. അടിക്ക്';

  @override
  String get houseLakh => 'ലക്ഷം';

  @override
  String get houseCrore => 'കോടി';

  @override
  String get houseThousand => 'ആയിരം';

  @override
  String get houseCostCement => 'സിമന്റ്';

  @override
  String get houseCostSteel => 'കമ്പി (സ്റ്റീൽ)';

  @override
  String get houseCostSand => 'മണലും മെറ്റലും';

  @override
  String get houseCostBricks => 'ഇഷ്ടിക / ബ്ലോക്ക്';

  @override
  String get houseCostLabour => 'കൂലി';

  @override
  String get houseCostFlooring => 'തറയും ടൈൽസും';

  @override
  String get houseCostDoorsWindows => 'വാതിലുകളും ജനലുകളും';

  @override
  String get houseCostElectrical => 'ഇലക്ട്രിക്കൽ പണി';

  @override
  String get houseCostPlumbing => 'പ്ലംബിംഗും സാനിറ്ററിയും';

  @override
  String get houseCostPaint => 'പുട്ടിയും പെയിന്റും';

  @override
  String get houseRoomLiving => 'സ്വീകരണമുറി';

  @override
  String get houseRoomDining => 'ഊണുമുറി';

  @override
  String get houseRoomKitchen => 'അടുക്കള';

  @override
  String get houseRoomBedroom => 'കിടപ്പുമുറി';

  @override
  String get houseRoomMasterBedroom => 'മാസ്റ്റർ കിടപ്പുമുറി';

  @override
  String get houseRoomToilet => 'ശുചിമുറി';

  @override
  String get houseRoomPooja => 'പൂജാമുറി';

  @override
  String get houseRoomParking => 'പാർക്കിംഗ്';

  @override
  String get houseRoomStore => 'സ്റ്റോർ';

  @override
  String get houseRoomUtility => 'യൂട്ടിലിറ്റി';

  @override
  String get houseRoomBalcony => 'ബാൽക്കണി';

  @override
  String get houseRoomStudy => 'പഠനമുറി';

  @override
  String get houseRoomLounge => 'ലൗഞ്ച്';

  @override
  String get houseRoomShop => 'കട';

  @override
  String get houseRoomStairs => 'കോണിപ്പടി';

  @override
  String get houseRoomOther => 'മുറി';

  @override
  String get houseHistoryTitle => 'ചരിത്രം';

  @override
  String get houseHistorySubtitle => 'നിങ്ങൾ സേവ് ചെയ്ത പ്ലാനുകളും ചെലവുകളും';

  @override
  String get houseHistoryEmptyTitle => 'ഇവിടെ ഇതുവരെ ഒന്നുമില്ല';

  @override
  String get houseHistoryEmptyBody =>
      'നിങ്ങൾ ഉണ്ടാക്കുന്ന പ്ലാനുകളും ചെലവുകളും ഇവിടെ സേവ് ആകും.';

  @override
  String get houseHistoryError => 'ചരിത്രം തുറക്കാനായില്ല';

  @override
  String get houseToday => 'ഇന്ന്';

  @override
  String get houseErrorDailyLimit =>
      'ഇന്നത്തെ പരിധി കഴിഞ്ഞു. നാളെ വീണ്ടും വരൂ.';

  @override
  String get houseErrorChangesUnavailable =>
      'ഡിസൈൻ മാറ്റുന്നത് ഇപ്പോൾ ലഭ്യമല്ല.';

  @override
  String get houseErrorChangesFailed =>
      'ഇപ്പോൾ മാറ്റം വരുത്താനായില്ല. നിങ്ങളുടെ പ്ലാൻ തിരികെ നൽകി, കുറച്ച് കഴിഞ്ഞ് വീണ്ടും ശ്രമിക്കൂ.';

  @override
  String get houseErrorChangesNotApplied =>
      'ആ മാറ്റം പ്ലാനിൽ വരുത്താനായില്ല. ഏത് മുറികൾ മാറ്റണമെന്ന് വ്യക്തമായി എഴുതി വീണ്ടും ശ്രമിക്കൂ.';

  @override
  String get houseErrorFailed => 'ഇപ്പോൾ ഉണ്ടാക്കാനായില്ല. വീണ്ടും ശ്രമിക്കൂ.';

  @override
  String get houseErrorNetwork =>
      'ഇന്റർനെറ്റ് ഇല്ല. കണക്ഷൻ പരിശോധിച്ച് വീണ്ടും ശ്രമിക്കൂ.';

  @override
  String get houseErrorSignedOut =>
      'നിങ്ങൾ ലോഗ് ഔട്ട് ആയി. വീണ്ടും സൈൻ ഇൻ ചെയ്യൂ.';

  @override
  String get houseErrorSubscriptionRequired =>
      'പ്ലാനുകളും ചെലവുകളും ഉണ്ടാക്കാൻ സബ്‌സ്‌ക്രിപ്‌ഷൻ വേണം.';

  @override
  String get house3dTab => '3D';

  @override
  String get house3dInside => 'അകം';

  @override
  String get house3dOutside => 'പുറം';

  @override
  String get house3dAllFloors => 'എല്ലാം';

  @override
  String get house3dHint =>
      'തിരിക്കാൻ വിരൽ കൊണ്ട് വലിക്കുക · സൂം ചെയ്യാൻ രണ്ടു വിരലുകൾ അകറ്റുക';

  @override
  String get house3dLabel => 'വീടിന്റെ 3D മോഡൽ';

  @override
  String get housePackButton => 'വീടിന്റെ പാക്ക് (PDF) പങ്കിടൂ';

  @override
  String get housePackMaking => 'നിങ്ങളുടെ വീടിന്റെ പാക്ക് തയ്യാറാകുന്നു…';

  @override
  String get housePackFailed =>
      'വീടിന്റെ പാക്ക് ഉണ്ടാക്കാൻ കഴിഞ്ഞില്ല. ദയവായി വീണ്ടും ശ്രമിക്കൂ.';

  @override
  String get housePackTitle => 'വീടിന്റെ പാക്ക്';

  @override
  String get housePackSubtitle =>
      'നിങ്ങളുടെ വീടിന്റെ പ്ലാൻ, 3D ചിത്രങ്ങൾ, ചെലവ് — നിങ്ങളുടെ ബിൽഡറെയോ മേസ്തിരിയെയോ കാണിക്കാൻ.';

  @override
  String get housePackPincode => 'പിൻകോഡ്';

  @override
  String get housePackPlotSize => 'പ്ലോട്ടിന്റെ വലുപ്പം';

  @override
  String get housePackDate => 'തീയതി';

  @override
  String get housePackFront => 'പുറത്ത്, റോഡിന്റെ ഭാഗത്തുനിന്ന്';

  @override
  String get housePackMoreSides => 'പുറത്ത്, മറ്റു രണ്ടു വശങ്ങളിൽനിന്ന്';

  @override
  String get housePackBackLeft => 'പിന്നിൽ, ഇടതുവശത്തുനിന്ന്';

  @override
  String get housePackRight => 'വലതുവശത്തുനിന്ന്';

  @override
  String get housePackInside => 'അകത്ത്, 3D-യിൽ';

  @override
  String get housePackRooms => 'മുറികൾ';

  @override
  String get housePackRoom => 'മുറി';

  @override
  String get housePackSize => 'വലുപ്പം';

  @override
  String get housePackArea => 'വിസ്തീർണ്ണം';

  @override
  String get housePackNoCost =>
      'ചെലവ്: ഇതുവരെ കണക്കാക്കിയിട്ടില്ല. ആപ്പിൽ ചെലവ് ടാബ് തുറന്ന് നേടൂ.';

  @override
  String housePackPage(String n, String total) {
    return 'പേജ് $n / $total';
  }

  @override
  String get houseChoicesTitle => 'നിങ്ങളുടെ തിരഞ്ഞെടുപ്പുകൾ';

  @override
  String get houseChoiceAuto => 'സ്വയം';

  @override
  String get houseChoiceBedrooms => 'കിടപ്പുമുറികൾ';

  @override
  String get houseChoiceToilets => 'ശുചിമുറികൾ';

  @override
  String get houseToiletCommon => 'പൊതുവായത് മാത്രം';

  @override
  String get houseToiletOneAttached => 'ഒന്ന് അറ്റാച്ച്ഡ്';

  @override
  String get houseToiletAllAttached => 'എല്ലാം അറ്റാച്ച്ഡ്';

  @override
  String get houseChoiceParking => 'പാർക്കിംഗ്';

  @override
  String get houseParkingNone => 'വേണ്ട';

  @override
  String get houseParkingBike => 'ബൈക്ക്';

  @override
  String get houseParkingCar1 => '1 കാർ';

  @override
  String get houseParkingCar2 => '2 കാറുകൾ';

  @override
  String get houseChoiceFacing => 'റോഡ് ഏത് ദിശയിലാണ്?';

  @override
  String get houseFacingN => 'വടക്ക്';

  @override
  String get houseFacingE => 'കിഴക്ക്';

  @override
  String get houseFacingS => 'തെക്ക്';

  @override
  String get houseFacingW => 'പടിഞ്ഞാറ്';

  @override
  String get houseChoiceAlso => 'കൂടി വേണം';

  @override
  String get houseChoiceVastu => 'വാസ്തു പ്രകാരം';

  @override
  String get houseChangeChoices => 'തിരഞ്ഞെടുപ്പുകൾ മാറ്റുക';

  @override
  String get houseChoicesSheetTitle => 'നിങ്ങളുടെ തിരഞ്ഞെടുപ്പുകൾ മാറ്റുക';

  @override
  String get houseChoicesSheetConfirm => 'പുതിയ പ്ലാൻ ഉണ്ടാക്കുക';

  @override
  String houseDesignOf(String n, String total) {
    return 'ഡിസൈൻ $n / $total';
  }

  @override
  String get houseNoteBedroomsShort =>
      'ഈ പ്ലോട്ടിൽ നിങ്ങൾ ചോദിച്ചതിലും കുറവ് കിടപ്പുമുറികളേ ഉൾക്കൊണ്ടുള്ളൂ.';

  @override
  String houseNoteRoomDropped(String room) {
    return 'ഇതിന് സ്ഥലം കിട്ടിയില്ല: $room';
  }

  @override
  String get houseNoteParkingReduced =>
      'ഈ പ്ലോട്ടിൽ ചോദിച്ചതിലും കുറവ് പാർക്കിംഗേ ഉൾക്കൊണ്ടുള്ളൂ.';

  @override
  String houseNoteVastu(String rule) {
    return 'ഈ വാസ്തു നിയമം പാലിക്കാനായില്ല: $rule';
  }

  @override
  String get houseVastuKitchenSe => 'തെക്കുകിഴക്ക് അടുക്കള';

  @override
  String get houseVastuMasterSw => 'തെക്കുപടിഞ്ഞാറ് മാസ്റ്റർ കിടപ്പുമുറി';

  @override
  String get houseVastuPoojaNe => 'വടക്കുകിഴക്ക് പൂജാമുറി';

  @override
  String get houseVastuNoToiletNe => 'വടക്കുകിഴക്ക് ശുചിമുറി പാടില്ല';

  @override
  String get houseVastuStairsSw => 'തെക്കോ പടിഞ്ഞാറോ കോണിപ്പടി';

  @override
  String get houseNoteNoPassage =>
      'പ്ലോട്ട് ഇടനാഴിക്ക് വളരെ ഇടുങ്ങിയതാണ്: മുറികൾ ഒന്നിലേക്കൊന്ന് തുറക്കുന്നു.';

  @override
  String get houseNoteUpperUnplanned =>
      'പ്ലോട്ട് കോണിപ്പടിക്ക് വളരെ ചെറുതാണ്: മുകളിലെ നിലകൾ തുറന്നിട്ടിരിക്കുന്നു.';

  @override
  String get houseRoomPassage => 'ഇടനാഴി';

  @override
  String get houseRoomPorch => 'പോർച്ച്';

  @override
  String get houseRoomDress => 'ഡ്രസ്സിംഗ്';

  @override
  String get houseRoomOpenSpace => 'തുറസ്സായ സ്ഥലം';

  @override
  String get houseRoomGarden => 'പൂന്തോട്ടം';

  @override
  String get houseRoomTerrace => 'ടെറസ്';

  @override
  String get housePoojaRoom => 'പൂജാമുറി';

  @override
  String get otpChange => 'മാറ്റുക';

  @override
  String get otpAutoFill => 'SMS വന്നാലുടൻ കോഡ് സ്വയം നിറയും';

  @override
  String get otpNotReceived => 'കോഡ് കിട്ടിയില്ലേ?';

  @override
  String get signInHeadline => 'നിങ്ങളുടെ വീടിന്റെ പ്ലാൻ, ഒരു മിനിറ്റിൽ തയ്യാർ';

  @override
  String get signInPitch =>
      'നിങ്ങളുടെ പ്ലോട്ടിന് പ്ലാൻ, 3D മോഡൽ, നിർമ്മാണ ചെലവ്. ഇന്ത്യൻ വീടുകൾക്കായി.';

  @override
  String get signInTile3d => '3D മോഡൽ';

  @override
  String get houseSectionPlot => '1 · നിങ്ങളുടെ പ്ലോട്ട്';

  @override
  String get houseSectionHome => '2 · നിങ്ങളുടെ വീട്';

  @override
  String get houseMoreOptions => 'കൂടുതൽ ഓപ്ഷനുകൾ · ടോയ്‌ലറ്റ്, ഗുണനിലവാരം';

  @override
  String get houseFewerOptions => 'കുറച്ച് ഓപ്ഷനുകൾ';

  @override
  String get housePackCardTitle => 'നിങ്ങളുടെ ബിൽഡർക്കുള്ള വീടിന്റെ പാക്ക്';

  @override
  String get housePackCardBody => 'പ്ലാൻ, 3D ചിത്രങ്ങൾ, ചെലവ്, ഒരു PDF-ൽ';

  @override
  String get housePackCardSend => 'അയയ്ക്കുക';

  @override
  String get paywallPerkPlan => 'നിങ്ങളുടെ ഭാഷയിൽ വീടിന്റെ പ്ലാൻ';

  @override
  String get paywallPerk3d => 'പങ്കിടാൻ 3D മോഡൽ';

  @override
  String get paywallPerkPack => 'ചെലവും ബിൽഡർക്കുള്ള PDF-ഉം';

  @override
  String get profileSignedInWith =>
      'നിങ്ങളുടെ മൊബൈൽ നമ്പർ ഉപയോഗിച്ച് സൈൻ ഇൻ ചെയ്തു';

  @override
  String get profilePremium => 'പ്രീമിയം';

  @override
  String profilePlansLeftLabel(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'ഇന്ന് ബാക്കിയുള്ള പ്ലാനുകൾ',
    );
    return '$_temp0';
  }

  @override
  String profilePlotsSavedLabel(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'സേവ് ചെയ്ത പ്ലോട്ടുകൾ',
    );
    return '$_temp0';
  }

  @override
  String get profileHelp => 'സഹായം: കോൾ അല്ലെങ്കിൽ WhatsApp';

  @override
  String get profileWhatsApp => 'WhatsApp';

  @override
  String get profilePolicies => 'നിബന്ധനകളും നയങ്ങളും';
}
