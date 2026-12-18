// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hindi (`hi`).
class AppLocalizationsHi extends AppLocalizations {
  AppLocalizationsHi([String locale = 'hi']) : super(locale);

  @override
  String get continueLabel => 'आगे बढ़ें';

  @override
  String get cancel => 'रहने दें';

  @override
  String get close => 'बंद करें';

  @override
  String get retry => 'दोबारा कोशिश करें';

  @override
  String get languageTitle => 'अपनी भाषा चुनें';

  @override
  String get languageSubtitle => 'Choose your language';

  @override
  String get language => 'भाषा';

  @override
  String bootstrapFailed(String app) {
    return '$app शुरू नहीं हो पाया';
  }

  @override
  String phoneWelcome(String app) {
    return '$app में आपका स्वागत है';
  }

  @override
  String get phoneSubtitle =>
      'साइन इन करने या नया अकाउंट बनाने के लिए अपना मोबाइल नंबर डालें।';

  @override
  String get phoneLabel => 'मोबाइल नंबर';

  @override
  String get phoneTestMode => 'टेस्ट मोड: कोई SMS नहीं भेजा जाता।';

  @override
  String get sendCode => 'कोड भेजें';

  @override
  String get phoneSmsNote => 'हम SMS से 6 अंकों का कोड भेजेंगे।';

  @override
  String get phoneEmpty => 'अपना मोबाइल नंबर डालें।';

  @override
  String get phoneInvalidIndia => 'सही 10 अंकों का मोबाइल नंबर डालें।';

  @override
  String get phoneInvalidOther => 'सही मोबाइल नंबर डालें।';

  @override
  String countryLabel(String country, String code) {
    return 'देश: $country, +$code';
  }

  @override
  String get countryTitle => 'अपना देश चुनें';

  @override
  String get countrySearchHint => 'देश या कोड खोजें';

  @override
  String countryNoMatch(String query) {
    return '\"$query\" से कोई देश नहीं मिला।';
  }

  @override
  String get changeNumber => 'नंबर बदलें';

  @override
  String get otpTitle => 'कोड डालें';

  @override
  String otpSentTo(String phone) {
    return '$phone पर SMS से भेजा गया';
  }

  @override
  String otpResendIn(String time) {
    return '$time में दोबारा भेजें';
  }

  @override
  String get otpResend => 'कोड दोबारा भेजें';

  @override
  String otpTestMode(String code) {
    return 'टेस्ट मोड: कोई SMS नहीं भेजा जाता। कोड $code है।';
  }

  @override
  String get verify => 'पुष्टि करें';

  @override
  String get otpFieldLabel => '6 अंकों का कोड';

  @override
  String get legalConsentLead => 'आगे बढ़कर आप हमारी ';

  @override
  String get termsOfService => 'सेवा की शर्तें';

  @override
  String get legalAnd => ' और ';

  @override
  String get privacyPolicy => 'गोपनीयता नीति';

  @override
  String get legalConsentTail => ' स्वीकार करते हैं।';

  @override
  String get refundPolicy => 'रिफ़ंड नीति';

  @override
  String get cancellationPolicy => 'रद्द करने की नीति';

  @override
  String logoLabel(String app) {
    return '$app का लोगो';
  }

  @override
  String paywallUnlock(String app) {
    return '$app अनलॉक करें';
  }

  @override
  String get paywallFeaturePlan => 'घर का नक्शा';

  @override
  String get paywallFeatureCost => 'खर्चे का अंदाज़ा';

  @override
  String get paywallFeatureShare => 'सेव करें और भेजें';

  @override
  String get paywallFeatureCancel => 'कभी भी रद्द करें';

  @override
  String paywallPayNow(String trial) {
    return 'अभी $trial का भुगतान करें';
  }

  @override
  String get paywallUpiSelect => 'UPI ऐप चुनें';

  @override
  String get paywallUpiSheetTitle => 'UPI AutoPay से भुगतान करें';

  @override
  String get payingWith => 'पेमेंट इससे';

  @override
  String autoPayMonth(String recurring) {
    return 'फिर $recurring/महीना UPI AutoPay से · कभी भी रद्द करें';
  }

  @override
  String autoPayWeek(String recurring) {
    return 'फिर $recurring/हफ़्ता UPI AutoPay से · कभी भी रद्द करें';
  }

  @override
  String priceLabelMonth(String trial, String recurring) {
    return 'आज $trial, फिर हर महीने $recurring';
  }

  @override
  String priceLabelWeek(String trial, String recurring) {
    return 'आज $trial, फिर हर हफ़्ते $recurring';
  }

  @override
  String get paywallTestMode => 'टेस्ट मोड: कोई पैसा नहीं कटता।';

  @override
  String ratingLabel(String value, String caption) {
    return '5 में से $value रेटिंग। $caption';
  }

  @override
  String get previewVideoLabel => 'झलक वीडियो';

  @override
  String get payOpeningUpi => 'आपका UPI ऐप खुल रहा है';

  @override
  String payOpeningApp(String app) {
    return '$app खुल रहा है';
  }

  @override
  String get payConfirming => 'आपके भुगतान की पुष्टि हो रही है';

  @override
  String get payPreparing => 'आपका भुगतान तैयार हो रहा है';

  @override
  String get payKeepOpen => 'इसमें कुछ सेकंड लगते हैं। कृपया ऐप खुला रखें।';

  @override
  String get noUpiApp =>
      'इस फ़ोन में कोई UPI ऐप नहीं मिला। PhonePe, Google Pay, Paytm या BHIM डालें, फिर वापस आएं।';

  @override
  String get errNetwork => 'सर्वर से जुड़ नहीं पाए।';

  @override
  String get errNetworkHint => 'कनेक्शन देखकर दोबारा कोशिश करें।';

  @override
  String get errTooMany => 'बहुत बार कोशिश हो गई।';

  @override
  String get errTooManyHint => 'एक मिनट रुककर दोबारा कोशिश करें।';

  @override
  String get errWrongCode =>
      'यह कोड सही नहीं है, या इसकी समय-सीमा खत्म हो गई है।';

  @override
  String get errWrongCodeHint => 'SMS देखें, या नया कोड मंगाएं।';

  @override
  String get errSignedOut => 'आप लॉग आउट हो गए हैं। दोबारा लॉग इन करें।';

  @override
  String get errCountry => 'इस देश में अभी कोड नहीं भेज सकते।';

  @override
  String get errCountryHint => 'भारत का मोबाइल नंबर डालें।';

  @override
  String get errAlreadySubscribed => 'आपका सब्सक्रिप्शन पहले से चालू है।';

  @override
  String get errPlanChanged => 'कीमत बदल गई है। कृपया देखकर दोबारा कोशिश करें।';

  @override
  String get errServer => 'हमारी तरफ़ से कुछ गड़बड़ हो गई। दोबारा कोशिश करें।';

  @override
  String errCodeHint(String code) {
    return 'एरर कोड: $code';
  }

  @override
  String get errUpiUnavailable => 'वह UPI ऐप नहीं खुल पाया।';

  @override
  String get errUpiUnavailableHint => 'कोई दूसरा UPI ऐप चुनें।';

  @override
  String get errDeclined => 'भुगतान नहीं हो पाया।';

  @override
  String get errDeclinedHint =>
      'कोई पैसा नहीं कटा। दोबारा कोशिश करें, या दूसरा UPI ऐप इस्तेमाल करें।';

  @override
  String get errPending => 'हम अभी भी आपके भुगतान की पुष्टि कर रहे हैं।';

  @override
  String get errPendingHint =>
      'इसमें एक मिनट लग सकता है। अगर भुगतान हो गया है, तो आप अपने-आप अंदर पहुंच जाएंगे।';

  @override
  String get errSlowNetworkHint =>
      'कनेक्शन देखकर दोबारा कोशिश करें। कोई पैसा नहीं कटा।';

  @override
  String get errUnsupported => 'इस फ़ोन पर भुगतान उपलब्ध नहीं है।';

  @override
  String get errGeneric => 'कुछ गड़बड़ हो गई।';

  @override
  String get profileTitle => 'प्रोफ़ाइल';

  @override
  String get account => 'अकाउंट';

  @override
  String aboutApp(String app) {
    return '$app के बारे में';
  }

  @override
  String get aboutSubtitle => 'संपर्क करें, शर्तें और नीतियां';

  @override
  String get logOut => 'लॉग आउट';

  @override
  String get logOutTitle => 'लॉग आउट करें?';

  @override
  String get logOutBody =>
      'आपके नक्शे और खर्चे आपके नंबर के साथ सेव हैं, दोबारा लॉग इन करने पर यहीं मिलेंगे।';

  @override
  String get signedIn => 'लॉग इन है';

  @override
  String get callUs => 'हमें कॉल करें';

  @override
  String get emailUs => 'हमें ईमेल करें';

  @override
  String appVersion(String version, String build) {
    return 'वर्शन $version ($build)';
  }

  @override
  String get houseTabHome => 'होम';

  @override
  String get houseTabHistory => 'हिस्ट्री';

  @override
  String get houseHomeTitle => 'घर का नक्शा';

  @override
  String get houseHomeSubtitle => 'प्लॉट की जानकारी भरें, नक्शा और खर्चा पाएं';

  @override
  String get houseSettings => 'सेटिंग्स';

  @override
  String housePlansLeft(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'आज $n नक्शे बाकी',
      one: 'आज 1 नक्शा बाकी',
    );
    return '$_temp0';
  }

  @override
  String get houseNoPlansLeft => 'आज की सीमा पूरी';

  @override
  String get houseFieldPincode => 'निर्माण की जगह (पिनकोड)';

  @override
  String get houseFieldWidth => 'आगे की चौड़ाई';

  @override
  String get houseFieldWidthHint => 'सड़क की तरफ़';

  @override
  String get houseFieldLength => 'प्लॉट की गहराई';

  @override
  String get houseFieldLengthHint => 'सड़क से पीछे तक';

  @override
  String get houseFeet => 'ft';

  @override
  String get houseFieldFloors => 'कितनी मंज़िल';

  @override
  String get houseFieldQuality => 'निर्माण की क्वालिटी';

  @override
  String get houseQualityBasic => 'बेसिक';

  @override
  String get houseQualityStandard => 'स्टैंडर्ड';

  @override
  String get houseQualityPremium => 'प्रीमियम';

  @override
  String get houseFieldScope => 'क्या बनवाना है';

  @override
  String get houseScopeFull => 'पूरा घर';

  @override
  String get houseScopeStructure => 'सिर्फ़ ढांचा';

  @override
  String get houseScopeFinishing => 'सिर्फ़ फ़िनिशिंग';

  @override
  String get houseMakeNaksha => 'घर का नक्शा बनाएं';

  @override
  String get houseGetKharcha => 'बनाने का खर्चा जानें';

  @override
  String get housePincodeError => '6 अंकों का सही पिनकोड लिखें';

  @override
  String get houseSideError => '10 से 200 के बीच पूरा नंबर लिखें';

  @override
  String get houseMakingNakshaTitle => 'आपके घर का नक्शा बन रहा है…';

  @override
  String get houseMakingNakshaStep1 => 'प्लॉट का नाप देखा जा रहा है';

  @override
  String get houseMakingNakshaStep2 => 'कमरे चुने जा रहे हैं';

  @override
  String get houseMakingNakshaStep3 => 'कमरे प्लॉट में बिठाए जा रहे हैं';

  @override
  String get houseMakingNakshaStep4 => 'दरवाज़े लगाए जा रहे हैं';

  @override
  String get houseMakingKharchaTitle => 'खर्चा निकाला जा रहा है…';

  @override
  String get houseMakingKharchaStep1 => 'कुल एरिया निकाला जा रहा है';

  @override
  String get houseMakingKharchaStep2 => 'रेट लगाया जा रहा है';

  @override
  String get houseMakingKharchaStep3 => 'हिसाब बांटा जा रहा है';

  @override
  String get houseMakingNote =>
      'इसमें करीब एक मिनट लग सकता है। स्क्रीन खुली रखें।';

  @override
  String get houseNaksha => 'नक्शा';

  @override
  String get houseKharcha => 'खर्चा';

  @override
  String get houseFloor0 => 'ग्राउंड फ़्लोर';

  @override
  String get houseFloor1 => 'पहली मंज़िल';

  @override
  String get houseFloor2 => 'दूसरी मंज़िल';

  @override
  String get houseFloor3 => 'तीसरी मंज़िल';

  @override
  String houseFloorAbove(String n) {
    return 'मंज़िल $n';
  }

  @override
  String get houseRoad => 'सड़क';

  @override
  String get houseChange => 'दूसरा डिज़ाइन';

  @override
  String get houseUsesOnePlan => 'आज का 1 नक्शा लगेगा';

  @override
  String get houseGetKharchaForThis => 'इसे बनाने का खर्चा जानें';

  @override
  String get houseMakeNakshaForThis => 'इसका नक्शा बनाएं';

  @override
  String get houseViewNaksha => 'नक्शा देखें';

  @override
  String get houseViewKharcha => 'खर्चा देखें';

  @override
  String get houseShare => 'भेजें';

  @override
  String houseShareCaption(String app) {
    return '$app से बनाया गया';
  }

  @override
  String get houseNoNakshaYet => 'इस प्लॉट का नक्शा अभी नहीं बना';

  @override
  String get houseNoKharchaYet => 'इस प्लॉट का खर्चा अभी नहीं निकला';

  @override
  String get houseNakshaInProgress => 'बन रहा है…';

  @override
  String get houseNakshaFailed => 'नक्शा अभी नहीं बन पाया। दोबारा कोशिश करें।';

  @override
  String get houseConceptNote =>
      'यह एक शुरुआती नक्शा है, आइडिया के लिए। बनवाने से पहले इंजीनियर या आर्किटेक्ट से ज़रूर पास कराएं।';

  @override
  String get houseEstimate => 'अंदाज़न खर्चा';

  @override
  String houseEstimateRange(String low, String high) {
    return '$low से $high के बीच';
  }

  @override
  String get houseEstimateNote =>
      'यह सिर्फ़ अंदाज़ा है, कोटेशन नहीं। असली खर्चा जगह, सामान के भाव और ठेकेदार के हिसाब से बदलेगा।';

  @override
  String get houseStatArea => 'कुल एरिया';

  @override
  String get houseStatRate => 'रेट';

  @override
  String get houseStatFloors => 'मंज़िलें';

  @override
  String get houseBreakdown => 'खर्चा कहां-कहां';

  @override
  String get houseSqft => 'वर्ग फ़ुट';

  @override
  String get housePerSqft => 'प्रति वर्ग फ़ुट';

  @override
  String get houseLakh => 'लाख';

  @override
  String get houseCrore => 'करोड़';

  @override
  String get houseThousand => 'हज़ार';

  @override
  String get houseCostCement => 'सीमेंट';

  @override
  String get houseCostSteel => 'सरिया (स्टील)';

  @override
  String get houseCostSand => 'रेत और गिट्टी';

  @override
  String get houseCostBricks => 'ईंट / ब्लॉक';

  @override
  String get houseCostLabour => 'मज़दूरी';

  @override
  String get houseCostFlooring => 'फ़र्श और टाइल्स';

  @override
  String get houseCostDoorsWindows => 'दरवाज़े और खिड़कियां';

  @override
  String get houseCostElectrical => 'बिजली का काम';

  @override
  String get houseCostPlumbing => 'प्लंबिंग और सैनिटरी';

  @override
  String get houseCostPaint => 'पुट्टी और पेंट';

  @override
  String get houseRoomLiving => 'बैठक';

  @override
  String get houseRoomDining => 'भोजन कक्ष';

  @override
  String get houseRoomKitchen => 'रसोई';

  @override
  String get houseRoomBedroom => 'बेडरूम';

  @override
  String get houseRoomMasterBedroom => 'मास्टर बेडरूम';

  @override
  String get houseRoomToilet => 'शौचालय';

  @override
  String get houseRoomPooja => 'पूजा';

  @override
  String get houseRoomParking => 'पार्किंग';

  @override
  String get houseRoomStore => 'स्टोर';

  @override
  String get houseRoomUtility => 'धुलाई';

  @override
  String get houseRoomBalcony => 'बालकनी';

  @override
  String get houseRoomStudy => 'स्टडी';

  @override
  String get houseRoomLounge => 'लाउंज';

  @override
  String get houseRoomShop => 'दुकान';

  @override
  String get houseRoomStairs => 'सीढ़ी';

  @override
  String get houseRoomOther => 'कमरा';

  @override
  String get houseHistoryTitle => 'हिस्ट्री';

  @override
  String get houseHistorySubtitle => 'आपके बनाए नक्शे और खर्चे';

  @override
  String get houseHistoryEmptyTitle => 'अभी यहां कुछ नहीं है';

  @override
  String get houseHistoryEmptyBody =>
      'आप जो नक्शे और खर्चे बनाएंगे, वे यहां रहेंगे।';

  @override
  String get houseHistoryError => 'हिस्ट्री अभी नहीं खुल पाई';

  @override
  String get houseToday => 'आज';

  @override
  String get houseErrorDailyLimit => 'आज की सीमा पूरी हो गई। कल फिर बनाएं।';

  @override
  String get houseErrorChangesUnavailable =>
      'डिज़ाइन बदलना अभी उपलब्ध नहीं है।';

  @override
  String get houseErrorChangesFailed =>
      'अभी बदलाव नहीं हो पाया। आपका नक्शा वापस कर दिया गया है, थोड़ी देर में फिर कोशिश करें।';

  @override
  String get houseErrorChangesNotApplied =>
      'यह बदलाव नक्शे में नहीं हो पाया। कमरों के बारे में साफ़ लिखकर दोबारा बताएं।';

  @override
  String get houseErrorFailed => 'अभी नहीं बन पाया। दोबारा कोशिश करें।';

  @override
  String get houseErrorNetwork =>
      'इंटरनेट नहीं मिल रहा। कनेक्शन देखकर दोबारा कोशिश करें।';

  @override
  String get houseErrorSignedOut => 'आप लॉग आउट हो गए हैं। दोबारा लॉग इन करें।';

  @override
  String get houseErrorSubscriptionRequired =>
      'नक्शा और खर्चा बनाने के लिए सब्सक्रिप्शन चाहिए।';

  @override
  String get house3dTab => '3D';

  @override
  String get house3dInside => 'अंदर से';

  @override
  String get house3dOutside => 'बाहर से';

  @override
  String get house3dAllFloors => 'सभी';

  @override
  String get house3dHint =>
      'घुमाने के लिए उंगली से खींचें · ज़ूम के लिए दो उंगलियों से फैलाएं';

  @override
  String get house3dLabel => 'घर का 3D मॉडल';

  @override
  String get housePackButton => 'घर का पैक (PDF) भेजें';

  @override
  String get housePackMaking => 'आपके घर का पैक बन रहा है…';

  @override
  String get housePackFailed => 'घर का पैक नहीं बन पाया। कृपया फिर कोशिश करें।';

  @override
  String get housePackTitle => 'घर का पैक';

  @override
  String get housePackSubtitle =>
      'आपके घर का नक्शा, 3D तस्वीरें और खर्चा — अपने ठेकेदार या मिस्त्री को दिखाने के लिए।';

  @override
  String get housePackPincode => 'पिनकोड';

  @override
  String get housePackPlotSize => 'प्लॉट का साइज़';

  @override
  String get housePackDate => 'तारीख';

  @override
  String get housePackFront => 'बाहर से, सड़क की तरफ़ से';

  @override
  String get housePackMoreSides => 'बाहर से, दो और तरफ़ से';

  @override
  String get housePackBackLeft => 'पीछे, बाईं ओर से';

  @override
  String get housePackRight => 'दाईं ओर से';

  @override
  String get housePackInside => 'अंदर से, 3D में';

  @override
  String get housePackRooms => 'कमरे';

  @override
  String get housePackRoom => 'कमरा';

  @override
  String get housePackSize => 'साइज़';

  @override
  String get housePackArea => 'क्षेत्रफल';

  @override
  String get housePackNoCost =>
      'खर्चा: अभी नहीं निकाला गया। ऐप में खर्चा टैब खोलकर निकालें।';

  @override
  String housePackPage(String n, String total) {
    return 'पेज $n / $total';
  }

  @override
  String get houseChoicesTitle => 'आपकी पसंद';

  @override
  String get houseChoiceAuto => 'अपने-आप';

  @override
  String get houseChoiceBedrooms => 'बेडरूम';

  @override
  String get houseChoiceToilets => 'टॉयलेट';

  @override
  String get houseToiletCommon => 'सिर्फ़ कॉमन';

  @override
  String get houseToiletOneAttached => 'एक अटैच्ड';

  @override
  String get houseToiletAllAttached => 'सभी अटैच्ड';

  @override
  String get houseChoiceParking => 'पार्किंग';

  @override
  String get houseParkingNone => 'नहीं';

  @override
  String get houseParkingBike => 'बाइक';

  @override
  String get houseParkingCar1 => '1 कार';

  @override
  String get houseParkingCar2 => '2 कार';

  @override
  String get houseChoiceFacing => 'सड़क किस दिशा में है?';

  @override
  String get houseFacingN => 'उत्तर';

  @override
  String get houseFacingE => 'पूर्व';

  @override
  String get houseFacingS => 'दक्षिण';

  @override
  String get houseFacingW => 'पश्चिम';

  @override
  String get houseChoiceAlso => 'और चाहिए';

  @override
  String get houseChoiceVastu => 'वास्तु के अनुसार';

  @override
  String get houseChangeChoices => 'पसंद बदलें';

  @override
  String get houseChoicesSheetTitle => 'अपनी पसंद बदलें';

  @override
  String get houseChoicesSheetConfirm => 'नया नक्शा बनाएं';

  @override
  String houseDesignOf(String n, String total) {
    return 'डिज़ाइन $n / $total';
  }

  @override
  String get houseNoteBedroomsShort =>
      'इस प्लॉट पर आपके मांगे से कम बेडरूम बन पाए।';

  @override
  String houseNoteRoomDropped(String room) {
    return 'इसके लिए जगह नहीं बची: $room';
  }

  @override
  String get houseNoteParkingReduced =>
      'इस प्लॉट पर मांगी से कम पार्किंग बन पाई।';

  @override
  String houseNoteVastu(String rule) {
    return 'वास्तु का यह नियम नहीं माना जा सका: $rule';
  }

  @override
  String get houseVastuKitchenSe => 'रसोई दक्षिण-पूर्व में';

  @override
  String get houseVastuMasterSw => 'मास्टर बेडरूम दक्षिण-पश्चिम में';

  @override
  String get houseVastuPoojaNe => 'पूजा घर उत्तर-पूर्व में';

  @override
  String get houseVastuNoToiletNe => 'उत्तर-पूर्व में टॉयलेट नहीं';

  @override
  String get houseVastuStairsSw => 'सीढ़ी दक्षिण या पश्चिम में';

  @override
  String get houseNoteNoPassage =>
      'प्लॉट गलियारे के लिए बहुत संकरा है: कमरे एक-दूसरे में खुलते हैं।';

  @override
  String get houseNoteUpperUnplanned =>
      'प्लॉट सीढ़ी के लिए बहुत छोटा है: ऊपर की मंज़िलें खुली छोड़ी गई हैं।';

  @override
  String get houseRoomPassage => 'गलियारा';

  @override
  String get houseRoomPorch => 'पोर्च';

  @override
  String get houseRoomDress => 'ड्रेसिंग';

  @override
  String get houseRoomOpenSpace => 'खुली जगह';

  @override
  String get houseRoomGarden => 'बगीचा';

  @override
  String get houseRoomTerrace => 'छत';

  @override
  String get housePoojaRoom => 'पूजा घर';

  @override
  String get otpChange => 'बदलें';

  @override
  String get otpAutoFill => 'SMS आते ही कोड अपने-आप भर जाएगा';

  @override
  String get otpNotReceived => 'कोड नहीं मिला?';

  @override
  String get signInHeadline => 'आपके घर का नक्शा, एक मिनट में तैयार';

  @override
  String get signInPitch =>
      'आपके प्लॉट का नक्शा, 3D मॉडल और बनाने का खर्च। भारतीय घरों के लिए।';

  @override
  String get signInTile3d => '3D मॉडल';

  @override
  String get houseSectionPlot => '1 · आपका प्लॉट';

  @override
  String get houseSectionHome => '2 · आपका घर';

  @override
  String get houseMoreOptions => 'और विकल्प · टॉयलेट, क्वालिटी';

  @override
  String get houseFewerOptions => 'कम विकल्प';

  @override
  String get housePackCardTitle => 'आपके मिस्त्री/ठेकेदार के लिए घर का पैक';

  @override
  String get housePackCardBody => 'नक्शा, 3D तस्वीरें और खर्चा, एक PDF में';

  @override
  String get housePackCardSend => 'भेजें';

  @override
  String get paywallPerkPlan => 'आपकी भाषा में घर का नक्शा';

  @override
  String get paywallPerk3d => 'शेयर करने के लिए 3D मॉडल';

  @override
  String get paywallPerkPack => 'खर्चा और ठेकेदार के लिए PDF';

  @override
  String get profileSignedInWith => 'आपके मोबाइल नंबर से साइन इन';

  @override
  String get profilePremium => 'प्रीमियम';

  @override
  String profilePlansLeftLabel(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'आज बचे नक्शे',
    );
    return '$_temp0';
  }

  @override
  String profilePlotsSavedLabel(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'सेव किए प्लॉट',
    );
    return '$_temp0';
  }

  @override
  String get profileHelp => 'मदद: कॉल या WhatsApp';

  @override
  String get profileWhatsApp => 'WhatsApp';

  @override
  String get profilePolicies => 'नियम और नीतियाँ';
}

/// The translations for Hindi, using the Latin script (`hi_Latn`).
class AppLocalizationsHiLatn extends AppLocalizationsHi {
  AppLocalizationsHiLatn() : super('hi_Latn');

  @override
  String get continueLabel => 'Aage badhein';

  @override
  String get cancel => 'Rehne dein';

  @override
  String get close => 'Band karein';

  @override
  String get retry => 'Dobara koshish karein';

  @override
  String get languageTitle => 'Apni bhasha chunein';

  @override
  String get languageSubtitle => 'Choose your language';

  @override
  String get language => 'Bhasha';

  @override
  String bootstrapFailed(String app) {
    return '$app shuru nahi ho paya';
  }

  @override
  String phoneWelcome(String app) {
    return '$app mein aapka swagat hai';
  }

  @override
  String get phoneSubtitle =>
      'Sign in karne ya naya account banane ke liye apna mobile number daalein.';

  @override
  String get phoneLabel => 'Mobile number';

  @override
  String get phoneTestMode => 'Test mode: koi SMS nahi bheja jaata.';

  @override
  String get sendCode => 'Code bhejein';

  @override
  String get phoneSmsNote => 'Hum SMS se 6 digit ka code bhejenge.';

  @override
  String get phoneEmpty => 'Apna mobile number daalein.';

  @override
  String get phoneInvalidIndia => 'Sahi 10 digit ka mobile number daalein.';

  @override
  String get phoneInvalidOther => 'Sahi mobile number daalein.';

  @override
  String countryLabel(String country, String code) {
    return 'Desh: $country, +$code';
  }

  @override
  String get countryTitle => 'Apna desh chunein';

  @override
  String get countrySearchHint => 'Desh ya code dhoondhein';

  @override
  String countryNoMatch(String query) {
    return '\"$query\" se koi desh nahi mila.';
  }

  @override
  String get changeNumber => 'Number badlein';

  @override
  String get otpTitle => 'Code daalein';

  @override
  String otpSentTo(String phone) {
    return '$phone par SMS se bheja gaya';
  }

  @override
  String otpResendIn(String time) {
    return '$time mein dobara bhejein';
  }

  @override
  String get otpResend => 'Code dobara bhejein';

  @override
  String otpTestMode(String code) {
    return 'Test mode: koi SMS nahi bheja jaata. Code $code hai.';
  }

  @override
  String get verify => 'Verify karein';

  @override
  String get otpFieldLabel => '6 digit ka code';

  @override
  String get legalConsentLead => 'Aage badhkar aap hamari ';

  @override
  String get termsOfService => 'Terms of Service';

  @override
  String get legalAnd => ' aur ';

  @override
  String get privacyPolicy => 'Privacy Policy';

  @override
  String get legalConsentTail => ' sweekar karte hain.';

  @override
  String get refundPolicy => 'Refund Policy';

  @override
  String get cancellationPolicy => 'Cancellation Policy';

  @override
  String logoLabel(String app) {
    return '$app ka logo';
  }

  @override
  String paywallUnlock(String app) {
    return '$app unlock karein';
  }

  @override
  String get paywallFeaturePlan => 'Ghar ka naksha';

  @override
  String get paywallFeatureCost => 'Kharche ka andaza';

  @override
  String get paywallFeatureShare => 'Save karein aur bhejein';

  @override
  String get paywallFeatureCancel => 'Kabhi bhi cancel karein';

  @override
  String paywallPayNow(String trial) {
    return 'Abhi $trial pay karein';
  }

  @override
  String get paywallUpiSelect => 'UPI app chunein';

  @override
  String get paywallUpiSheetTitle => 'UPI AutoPay se payment karein';

  @override
  String get payingWith => 'Payment isse';

  @override
  String autoPayMonth(String recurring) {
    return 'Phir $recurring/mahina UPI AutoPay se · Kabhi bhi cancel karein';
  }

  @override
  String autoPayWeek(String recurring) {
    return 'Phir $recurring/hafta UPI AutoPay se · Kabhi bhi cancel karein';
  }

  @override
  String priceLabelMonth(String trial, String recurring) {
    return 'Aaj $trial, phir har mahine $recurring';
  }

  @override
  String priceLabelWeek(String trial, String recurring) {
    return 'Aaj $trial, phir har hafte $recurring';
  }

  @override
  String get paywallTestMode => 'Test mode: koi paisa nahi katta.';

  @override
  String ratingLabel(String value, String caption) {
    return '5 mein se $value rating. $caption';
  }

  @override
  String get previewVideoLabel => 'Preview video';

  @override
  String get payOpeningUpi => 'Aapka UPI app khul raha hai';

  @override
  String payOpeningApp(String app) {
    return '$app khul raha hai';
  }

  @override
  String get payConfirming => 'Aapke payment ki pushti ho rahi hai';

  @override
  String get payPreparing => 'Aapka payment taiyaar ho raha hai';

  @override
  String get payKeepOpen =>
      'Ismein kuch second lagte hain. Kripya app khula rakhein.';

  @override
  String get noUpiApp =>
      'Is phone mein koi UPI app nahi mila. PhonePe, Google Pay, Paytm ya BHIM daalein, phir wapas aayein.';

  @override
  String get errNetwork => 'Server se jud nahi paaye.';

  @override
  String get errNetworkHint => 'Connection check karke dobara koshish karein.';

  @override
  String get errTooMany => 'Bahut baar koshish ho gayi.';

  @override
  String get errTooManyHint => 'Ek minute rukkar dobara koshish karein.';

  @override
  String get errWrongCode =>
      'Yeh code sahi nahi hai, ya iski samay-seema khatam ho gayi hai.';

  @override
  String get errWrongCodeHint => 'SMS dekhein, ya naya code mangaayein.';

  @override
  String get errSignedOut => 'Aap log out ho gaye hain. Dobara log in karein.';

  @override
  String get errCountry => 'Is desh mein abhi code nahi bhej sakte.';

  @override
  String get errCountryHint => 'Bharat ka mobile number daalein.';

  @override
  String get errAlreadySubscribed => 'Aapka subscription pehle se chalu hai.';

  @override
  String get errPlanChanged =>
      'Keemat badal gayi hai. Kripya dekhkar dobara koshish karein.';

  @override
  String get errServer =>
      'Hamari taraf se kuch gadbad ho gayi. Dobara koshish karein.';

  @override
  String errCodeHint(String code) {
    return 'Error code: $code';
  }

  @override
  String get errUpiUnavailable => 'Woh UPI app nahi khul paya.';

  @override
  String get errUpiUnavailableHint => 'Koi doosra UPI app chunein.';

  @override
  String get errDeclined => 'Payment nahi ho paya.';

  @override
  String get errDeclinedHint =>
      'Koi paisa nahi kata. Dobara koshish karein, ya doosra UPI app use karein.';

  @override
  String get errPending =>
      'Hum abhi bhi aapke payment ki pushti kar rahe hain.';

  @override
  String get errPendingHint =>
      'Ismein ek minute lag sakta hai. Agar payment ho gaya hai, to aap apne-aap andar pahunch jaayenge.';

  @override
  String get errSlowNetworkHint =>
      'Connection check karke dobara koshish karein. Koi paisa nahi kata.';

  @override
  String get errUnsupported => 'Is phone par payment uplabdh nahi hai.';

  @override
  String get errGeneric => 'Kuch gadbad ho gayi.';

  @override
  String get profileTitle => 'Profile';

  @override
  String get account => 'Account';

  @override
  String aboutApp(String app) {
    return '$app ke baare mein';
  }

  @override
  String get aboutSubtitle => 'Sampark karein, terms aur policies';

  @override
  String get logOut => 'Log out';

  @override
  String get logOutTitle => 'Log out karein?';

  @override
  String get logOutBody =>
      'Aapke naksha aur kharche aapke number ke saath save hain, dobara log in karne par yahin milenge.';

  @override
  String get signedIn => 'Log in hai';

  @override
  String get callUs => 'Humein call karein';

  @override
  String get emailUs => 'Humein email karein';

  @override
  String appVersion(String version, String build) {
    return 'Version $version ($build)';
  }

  @override
  String get houseTabHome => 'Home';

  @override
  String get houseTabHistory => 'History';

  @override
  String get houseHomeTitle => 'Ghar ka naksha';

  @override
  String get houseHomeSubtitle =>
      'Plot ki jaankari bharein, naksha aur kharcha paayein';

  @override
  String get houseSettings => 'Settings';

  @override
  String housePlansLeft(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Aaj $n naksha baaki',
      one: 'Aaj 1 naksha baaki',
    );
    return '$_temp0';
  }

  @override
  String get houseNoPlansLeft => 'Aaj ki seema poori';

  @override
  String get houseFieldPincode => 'Nirmaan ki jagah (pincode)';

  @override
  String get houseFieldWidth => 'Aage ki chaudai';

  @override
  String get houseFieldWidthHint => 'Sadak ki taraf';

  @override
  String get houseFieldLength => 'Plot ki gehraai';

  @override
  String get houseFieldLengthHint => 'Sadak se peeche tak';

  @override
  String get houseFeet => 'ft';

  @override
  String get houseFieldFloors => 'Kitni manzil';

  @override
  String get houseFieldQuality => 'Nirmaan ki quality';

  @override
  String get houseQualityBasic => 'Basic';

  @override
  String get houseQualityStandard => 'Standard';

  @override
  String get houseQualityPremium => 'Premium';

  @override
  String get houseFieldScope => 'Kya banwana hai';

  @override
  String get houseScopeFull => 'Poora ghar';

  @override
  String get houseScopeStructure => 'Sirf dhaancha';

  @override
  String get houseScopeFinishing => 'Sirf finishing';

  @override
  String get houseMakeNaksha => 'Ghar ka naksha banayein';

  @override
  String get houseGetKharcha => 'Banane ka kharcha jaanein';

  @override
  String get housePincodeError => '6 digit ka sahi pincode likhein';

  @override
  String get houseSideError => '10 se 200 ke beech poora number likhein';

  @override
  String get houseMakingNakshaTitle => 'Aapke ghar ka naksha ban raha hai…';

  @override
  String get houseMakingNakshaStep1 => 'Plot ka naap dekha ja raha hai';

  @override
  String get houseMakingNakshaStep2 => 'Kamre chune ja rahe hain';

  @override
  String get houseMakingNakshaStep3 => 'Kamre plot mein bithaaye ja rahe hain';

  @override
  String get houseMakingNakshaStep4 => 'Darwaze lagaaye ja rahe hain';

  @override
  String get houseMakingKharchaTitle => 'Kharcha nikaala ja raha hai…';

  @override
  String get houseMakingKharchaStep1 => 'Kul area nikaala ja raha hai';

  @override
  String get houseMakingKharchaStep2 => 'Rate lagaaya ja raha hai';

  @override
  String get houseMakingKharchaStep3 => 'Hisaab baanta ja raha hai';

  @override
  String get houseMakingNote =>
      'Ismein kareeb ek minute lag sakta hai. Screen khuli rakhein.';

  @override
  String get houseNaksha => 'Naksha';

  @override
  String get houseKharcha => 'Kharcha';

  @override
  String get houseFloor0 => 'Ground floor';

  @override
  String get houseFloor1 => 'Pehli manzil';

  @override
  String get houseFloor2 => 'Doosri manzil';

  @override
  String get houseFloor3 => 'Teesri manzil';

  @override
  String houseFloorAbove(String n) {
    return 'Manzil $n';
  }

  @override
  String get houseRoad => 'SADAK';

  @override
  String get houseChange => 'Doosra design';

  @override
  String get houseUsesOnePlan => 'Aaj ka 1 naksha lagega';

  @override
  String get houseGetKharchaForThis => 'Ise banane ka kharcha jaanein';

  @override
  String get houseMakeNakshaForThis => 'Iska naksha banayein';

  @override
  String get houseViewNaksha => 'Naksha dekhein';

  @override
  String get houseViewKharcha => 'Kharcha dekhein';

  @override
  String get houseShare => 'Bhejein';

  @override
  String houseShareCaption(String app) {
    return '$app se banaya gaya';
  }

  @override
  String get houseNoNakshaYet => 'Is plot ka naksha abhi nahi bana';

  @override
  String get houseNoKharchaYet => 'Is plot ka kharcha abhi nahi nikla';

  @override
  String get houseNakshaInProgress => 'Ban raha hai…';

  @override
  String get houseNakshaFailed =>
      'Naksha abhi nahi ban paya. Dobara koshish karein.';

  @override
  String get houseConceptNote =>
      'Yeh ek shuruaati naksha hai, idea ke liye. Banwane se pehle engineer ya architect se zaroor pass karaayein.';

  @override
  String get houseEstimate => 'Andazan kharcha';

  @override
  String houseEstimateRange(String low, String high) {
    return '$low se $high ke beech';
  }

  @override
  String get houseEstimateNote =>
      'Yeh sirf andaza hai, quotation nahi. Asli kharcha jagah, saamaan ke bhaav aur thekedaar ke hisaab se badlega.';

  @override
  String get houseStatArea => 'Kul area';

  @override
  String get houseStatRate => 'Rate';

  @override
  String get houseStatFloors => 'Manzilein';

  @override
  String get houseBreakdown => 'Kharcha kahan-kahan';

  @override
  String get houseSqft => 'sq ft';

  @override
  String get housePerSqft => 'prati sq ft';

  @override
  String get houseLakh => 'lakh';

  @override
  String get houseCrore => 'crore';

  @override
  String get houseThousand => 'hazaar';

  @override
  String get houseCostCement => 'Cement';

  @override
  String get houseCostSteel => 'Sariya (steel)';

  @override
  String get houseCostSand => 'Ret aur gitti';

  @override
  String get houseCostBricks => 'Eent / block';

  @override
  String get houseCostLabour => 'Mazdoori';

  @override
  String get houseCostFlooring => 'Farsh aur tiles';

  @override
  String get houseCostDoorsWindows => 'Darwaze aur khidkiyan';

  @override
  String get houseCostElectrical => 'Bijli ka kaam';

  @override
  String get houseCostPlumbing => 'Plumbing aur sanitary';

  @override
  String get houseCostPaint => 'Putty aur paint';

  @override
  String get houseRoomLiving => 'Baithak';

  @override
  String get houseRoomDining => 'Dining';

  @override
  String get houseRoomKitchen => 'Rasoi';

  @override
  String get houseRoomBedroom => 'Bedroom';

  @override
  String get houseRoomMasterBedroom => 'Master bedroom';

  @override
  String get houseRoomToilet => 'Toilet';

  @override
  String get houseRoomPooja => 'Pooja';

  @override
  String get houseRoomParking => 'Parking';

  @override
  String get houseRoomStore => 'Store';

  @override
  String get houseRoomUtility => 'Dhulai';

  @override
  String get houseRoomBalcony => 'Balcony';

  @override
  String get houseRoomStudy => 'Study';

  @override
  String get houseRoomLounge => 'Lounge';

  @override
  String get houseRoomShop => 'Dukaan';

  @override
  String get houseRoomStairs => 'Seedhi';

  @override
  String get houseRoomOther => 'Kamra';

  @override
  String get houseHistoryTitle => 'History';

  @override
  String get houseHistorySubtitle => 'Aapke banaaye naksha aur kharche';

  @override
  String get houseHistoryEmptyTitle => 'Abhi yahan kuch nahi hai';

  @override
  String get houseHistoryEmptyBody =>
      'Aap jo naksha aur kharche banayenge, woh yahan rahenge.';

  @override
  String get houseHistoryError => 'History abhi nahi khul paayi';

  @override
  String get houseToday => 'Aaj';

  @override
  String get houseErrorDailyLimit =>
      'Aaj ki seema poori ho gayi. Kal phir banayein.';

  @override
  String get houseErrorChangesUnavailable =>
      'Design badalna abhi uplabdh nahi hai.';

  @override
  String get houseErrorChangesFailed =>
      'Abhi badlaav nahi ho paya. Aapka naksha wapas kar diya gaya hai, thodi der mein phir koshish karein.';

  @override
  String get houseErrorChangesNotApplied =>
      'Yeh badlaav nakshe mein nahi ho paya. Kamron ke baare mein saaf likhkar dobara bataayein.';

  @override
  String get houseErrorFailed => 'Abhi nahi ban paya. Dobara koshish karein.';

  @override
  String get houseErrorNetwork =>
      'Internet nahi mil raha. Connection check karke dobara koshish karein.';

  @override
  String get houseErrorSignedOut =>
      'Aap log out ho gaye hain. Dobara log in karein.';

  @override
  String get houseErrorSubscriptionRequired =>
      'Naksha aur kharcha banane ke liye subscription chahiye.';

  @override
  String get house3dTab => '3D';

  @override
  String get house3dInside => 'Andar se';

  @override
  String get house3dOutside => 'Bahar se';

  @override
  String get house3dAllFloors => 'Sab';

  @override
  String get house3dHint =>
      'Ghumane ke liye ungli se kheenchein · zoom ke liye do ungliyon se failayein';

  @override
  String get house3dLabel => 'Ghar ka 3D model';

  @override
  String get housePackButton => 'House pack (PDF) bhejein';

  @override
  String get housePackMaking => 'Aapka house pack ban raha hai…';

  @override
  String get housePackFailed =>
      'House pack nahi ban paaya. Kripya phir koshish karein.';

  @override
  String get housePackTitle => 'House pack';

  @override
  String get housePackSubtitle =>
      'Aapke ghar ka naksha, 3D photos aur kharcha — apne thekedar ya mistri ko dikhane ke liye.';

  @override
  String get housePackPincode => 'Pincode';

  @override
  String get housePackPlotSize => 'Plot ka size';

  @override
  String get housePackDate => 'Tareekh';

  @override
  String get housePackFront => 'Bahar se, sadak ki taraf se';

  @override
  String get housePackMoreSides => 'Bahar se, do aur taraf se';

  @override
  String get housePackBackLeft => 'Peeche, baayein se';

  @override
  String get housePackRight => 'Daayein se';

  @override
  String get housePackInside => 'Andar se, 3D mein';

  @override
  String get housePackRooms => 'Kamre';

  @override
  String get housePackRoom => 'Kamra';

  @override
  String get housePackSize => 'Size';

  @override
  String get housePackArea => 'Area';

  @override
  String get housePackNoCost =>
      'Kharcha: abhi nahi nikala gaya. App mein Kharcha tab kholkar nikalein.';

  @override
  String housePackPage(String n, String total) {
    return 'Page $n / $total';
  }

  @override
  String get houseChoicesTitle => 'Aapki pasand';

  @override
  String get houseChoiceAuto => 'Auto';

  @override
  String get houseChoiceBedrooms => 'Bedroom';

  @override
  String get houseChoiceToilets => 'Toilet';

  @override
  String get houseToiletCommon => 'Sirf common';

  @override
  String get houseToiletOneAttached => 'Ek attached';

  @override
  String get houseToiletAllAttached => 'Sab attached';

  @override
  String get houseChoiceParking => 'Parking';

  @override
  String get houseParkingNone => 'Nahi';

  @override
  String get houseParkingBike => 'Bike';

  @override
  String get houseParkingCar1 => '1 car';

  @override
  String get houseParkingCar2 => '2 car';

  @override
  String get houseChoiceFacing => 'Road kis disha mein hai?';

  @override
  String get houseFacingN => 'North';

  @override
  String get houseFacingE => 'East';

  @override
  String get houseFacingS => 'South';

  @override
  String get houseFacingW => 'West';

  @override
  String get houseChoiceAlso => 'Aur chahiye';

  @override
  String get houseChoiceVastu => 'Vastu ke hisaab se';

  @override
  String get houseChangeChoices => 'Pasand badlein';

  @override
  String get houseChoicesSheetTitle => 'Apni pasand badlein';

  @override
  String get houseChoicesSheetConfirm => 'Naya naksha banayein';

  @override
  String houseDesignOf(String n, String total) {
    return 'Design $n / $total';
  }

  @override
  String get houseNoteBedroomsShort =>
      'Is plot par aapke maange se kam bedroom ban paaye.';

  @override
  String houseNoteRoomDropped(String room) {
    return 'Iske liye jagah nahi bachi: $room';
  }

  @override
  String get houseNoteParkingReduced =>
      'Is plot par maangi se kam parking ban paayi.';

  @override
  String houseNoteVastu(String rule) {
    return 'Vastu ka yeh niyam nahi maana ja saka: $rule';
  }

  @override
  String get houseVastuKitchenSe => 'kitchen south-east mein';

  @override
  String get houseVastuMasterSw => 'master bedroom south-west mein';

  @override
  String get houseVastuPoojaNe => 'pooja room north-east mein';

  @override
  String get houseVastuNoToiletNe => 'north-east mein toilet nahi';

  @override
  String get houseVastuStairsSw => 'stairs south ya west mein';

  @override
  String get houseNoteNoPassage =>
      'Plot passage ke liye bahut patla hai: kamre ek-doosre mein khulte hain.';

  @override
  String get houseNoteUpperUnplanned =>
      'Plot stairs ke liye bahut chhota hai: upar ki manzilein khuli chhodi gayi hain.';

  @override
  String get houseRoomPassage => 'Passage';

  @override
  String get houseRoomPorch => 'Porch';

  @override
  String get houseRoomDress => 'Dressing';

  @override
  String get houseRoomOpenSpace => 'Khuli jagah';

  @override
  String get houseRoomGarden => 'Garden';

  @override
  String get houseRoomTerrace => 'Chhat';

  @override
  String get housePoojaRoom => 'Pooja room';

  @override
  String get otpChange => 'Badlein';

  @override
  String get otpAutoFill => 'SMS aate hi code apne-aap bhar jayega';

  @override
  String get otpNotReceived => 'Code nahi mila?';

  @override
  String get signInHeadline => 'Aapke ghar ka naksha, ek minute mein taiyaar';

  @override
  String get signInPitch =>
      'Aapke plot ka naksha, 3D model aur banane ka kharcha. Bharatiya gharon ke liye.';

  @override
  String get signInTile3d => '3D model';

  @override
  String get houseSectionPlot => '1 · Aapka plot';

  @override
  String get houseSectionHome => '2 · Aapka ghar';

  @override
  String get houseMoreOptions => 'Aur options · toilet, quality';

  @override
  String get houseFewerOptions => 'Kam options';

  @override
  String get housePackCardTitle => 'Aapke mistri/thekedar ke liye ghar ka pack';

  @override
  String get housePackCardBody =>
      'Naksha, 3D tasveerein aur kharcha, ek PDF mein';

  @override
  String get housePackCardSend => 'Bhejein';

  @override
  String get paywallPerkPlan => 'Aapki bhasha mein ghar ka naksha';

  @override
  String get paywallPerk3d => 'Share karne ke liye 3D model';

  @override
  String get paywallPerkPack => 'Kharcha aur thekedar ke liye PDF';

  @override
  String get profileSignedInWith => 'Aapke mobile number se sign in';

  @override
  String get profilePremium => 'Premium';

  @override
  String profilePlansLeftLabel(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'aaj bache naksha',
    );
    return '$_temp0';
  }

  @override
  String profilePlotsSavedLabel(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'save kiye plot',
    );
    return '$_temp0';
  }

  @override
  String get profileHelp => 'Madad: call ya WhatsApp';

  @override
  String get profileWhatsApp => 'WhatsApp';

  @override
  String get profilePolicies => 'Niyam aur policies';
}
