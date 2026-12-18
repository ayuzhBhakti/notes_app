// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Marathi (`mr`).
class AppLocalizationsMr extends AppLocalizations {
  AppLocalizationsMr([String locale = 'mr']) : super(locale);

  @override
  String get continueLabel => 'पुढे चला';

  @override
  String get cancel => 'राहू द्या';

  @override
  String get close => 'बंद करा';

  @override
  String get retry => 'पुन्हा प्रयत्न करा';

  @override
  String get languageTitle => 'तुमची भाषा निवडा';

  @override
  String get languageSubtitle => 'Choose your language';

  @override
  String get language => 'भाषा';

  @override
  String bootstrapFailed(String app) {
    return '$app सुरू होऊ शकले नाही';
  }

  @override
  String phoneWelcome(String app) {
    return '$app मध्ये तुमचे स्वागत आहे';
  }

  @override
  String get phoneSubtitle =>
      'साइन इन करण्यासाठी किंवा नवीन अकाउंट तयार करण्यासाठी तुमचा मोबाइल नंबर टाका.';

  @override
  String get phoneLabel => 'मोबाइल नंबर';

  @override
  String get phoneTestMode => 'टेस्ट मोड: कोणताही SMS पाठवला जात नाही.';

  @override
  String get sendCode => 'कोड पाठवा';

  @override
  String get phoneSmsNote => 'आम्ही SMS ने 6 अंकी कोड पाठवू.';

  @override
  String get phoneEmpty => 'तुमचा मोबाइल नंबर टाका.';

  @override
  String get phoneInvalidIndia => 'योग्य 10 अंकी मोबाइल नंबर टाका.';

  @override
  String get phoneInvalidOther => 'योग्य मोबाइल नंबर टाका.';

  @override
  String countryLabel(String country, String code) {
    return 'देश: $country, +$code';
  }

  @override
  String get countryTitle => 'तुमचा देश निवडा';

  @override
  String get countrySearchHint => 'देश किंवा कोड शोधा';

  @override
  String countryNoMatch(String query) {
    return '\"$query\" शी जुळणारा देश नाही.';
  }

  @override
  String get changeNumber => 'नंबर बदला';

  @override
  String get otpTitle => 'कोड टाका';

  @override
  String otpSentTo(String phone) {
    return '$phone वर SMS ने पाठवला';
  }

  @override
  String otpResendIn(String time) {
    return '$time नंतर पुन्हा पाठवा';
  }

  @override
  String get otpResend => 'कोड पुन्हा पाठवा';

  @override
  String otpTestMode(String code) {
    return 'टेस्ट मोड: कोणताही SMS पाठवला जात नाही. कोड $code आहे.';
  }

  @override
  String get verify => 'पुष्टी करा';

  @override
  String get otpFieldLabel => '6 अंकी कोड';

  @override
  String get legalConsentLead => 'पुढे जाऊन तुम्ही आमच्या ';

  @override
  String get termsOfService => 'सेवेच्या अटी';

  @override
  String get legalAnd => ' आणि ';

  @override
  String get privacyPolicy => 'गोपनीयता धोरण';

  @override
  String get legalConsentTail => ' स्वीकारता.';

  @override
  String get refundPolicy => 'परतावा धोरण';

  @override
  String get cancellationPolicy => 'रद्द करण्याचे धोरण';

  @override
  String logoLabel(String app) {
    return '$app चा लोगो';
  }

  @override
  String paywallUnlock(String app) {
    return '$app अनलॉक करा';
  }

  @override
  String get paywallFeaturePlan => 'घराचा नकाशा';

  @override
  String get paywallFeatureCost => 'खर्चाचा अंदाज';

  @override
  String get paywallFeatureShare => 'सेव्ह करा आणि पाठवा';

  @override
  String get paywallFeatureCancel => 'कधीही रद्द करा';

  @override
  String paywallPayNow(String trial) {
    return 'आता $trial भरा';
  }

  @override
  String get paywallUpiSelect => 'UPI ॲप निवडा';

  @override
  String get paywallUpiSheetTitle => 'UPI AutoPay ने पेमेंट करा';

  @override
  String get payingWith => 'पेमेंट याद्वारे';

  @override
  String autoPayMonth(String recurring) {
    return 'नंतर $recurring/महिना UPI AutoPay ने · कधीही रद्द करा';
  }

  @override
  String autoPayWeek(String recurring) {
    return 'नंतर $recurring/आठवडा UPI AutoPay ने · कधीही रद्द करा';
  }

  @override
  String priceLabelMonth(String trial, String recurring) {
    return 'आज $trial, नंतर दर महिन्याला $recurring';
  }

  @override
  String priceLabelWeek(String trial, String recurring) {
    return 'आज $trial, नंतर दर आठवड्याला $recurring';
  }

  @override
  String get paywallTestMode => 'टेस्ट मोड: कोणतेही पैसे कापले जात नाहीत.';

  @override
  String ratingLabel(String value, String caption) {
    return '5 पैकी $value रेटिंग. $caption';
  }

  @override
  String get previewVideoLabel => 'झलक व्हिडिओ';

  @override
  String get payOpeningUpi => 'तुमचे UPI ॲप उघडत आहे';

  @override
  String payOpeningApp(String app) {
    return '$app उघडत आहे';
  }

  @override
  String get payConfirming => 'तुमच्या पेमेंटची पुष्टी होत आहे';

  @override
  String get payPreparing => 'तुमचे पेमेंट तयार होत आहे';

  @override
  String get payKeepOpen => 'याला काही सेकंद लागतात. कृपया ॲप उघडे ठेवा.';

  @override
  String get noUpiApp =>
      'या फोनमध्ये कोणतेही UPI ॲप सापडले नाही. PhonePe, Google Pay, Paytm किंवा BHIM इन्स्टॉल करा, मग परत या.';

  @override
  String get errNetwork => 'सर्व्हरशी जोडता आले नाही.';

  @override
  String get errNetworkHint => 'कनेक्शन तपासून पुन्हा प्रयत्न करा.';

  @override
  String get errTooMany => 'खूप वेळा प्रयत्न झाले.';

  @override
  String get errTooManyHint => 'एक मिनिट थांबून पुन्हा प्रयत्न करा.';

  @override
  String get errWrongCode => 'हा कोड बरोबर नाही, किंवा त्याची मुदत संपली आहे.';

  @override
  String get errWrongCodeHint => 'SMS तपासा, किंवा नवीन कोड मागवा.';

  @override
  String get errSignedOut => 'तुम्ही लॉग आउट झाला आहात. पुन्हा लॉग इन करा.';

  @override
  String get errCountry => 'या देशात आत्ता कोड पाठवता येत नाही.';

  @override
  String get errCountryHint => 'भारताचा मोबाइल नंबर वापरा.';

  @override
  String get errAlreadySubscribed => 'तुमचे सबस्क्रिप्शन आधीच चालू आहे.';

  @override
  String get errPlanChanged =>
      'किंमत बदलली आहे. कृपया तपासून पुन्हा प्रयत्न करा.';

  @override
  String get errServer => 'आमच्याकडून काहीतरी चूक झाली. पुन्हा प्रयत्न करा.';

  @override
  String errCodeHint(String code) {
    return 'एरर कोड: $code';
  }

  @override
  String get errUpiUnavailable => 'ते UPI ॲप उघडता आले नाही.';

  @override
  String get errUpiUnavailableHint => 'दुसरे UPI ॲप निवडा.';

  @override
  String get errDeclined => 'पेमेंट झाले नाही.';

  @override
  String get errDeclinedHint =>
      'कोणतेही पैसे कापले गेले नाहीत. पुन्हा प्रयत्न करा, किंवा दुसरे UPI ॲप वापरा.';

  @override
  String get errPending => 'आम्ही अजून तुमच्या पेमेंटची पुष्टी करत आहोत.';

  @override
  String get errPendingHint =>
      'याला एक मिनिट लागू शकतो. पेमेंट झाले असल्यास तुम्ही आपोआप आत जाल.';

  @override
  String get errSlowNetworkHint =>
      'कनेक्शन तपासून पुन्हा प्रयत्न करा. कोणतेही पैसे कापले गेले नाहीत.';

  @override
  String get errUnsupported => 'या फोनवर पेमेंट उपलब्ध नाही.';

  @override
  String get errGeneric => 'काहीतरी चूक झाली.';

  @override
  String get profileTitle => 'प्रोफाइल';

  @override
  String get account => 'अकाउंट';

  @override
  String aboutApp(String app) {
    return '$app बद्दल';
  }

  @override
  String get aboutSubtitle => 'संपर्क, अटी आणि धोरणे';

  @override
  String get logOut => 'लॉग आउट';

  @override
  String get logOutTitle => 'लॉग आउट करायचे?';

  @override
  String get logOutBody =>
      'तुमचे नकाशे आणि खर्च तुमच्या नंबरसोबत सेव्ह आहेत, पुन्हा लॉग इन केल्यावर इथेच मिळतील.';

  @override
  String get signedIn => 'लॉग इन आहे';

  @override
  String get callUs => 'आम्हाला कॉल करा';

  @override
  String get emailUs => 'आम्हाला ईमेल करा';

  @override
  String appVersion(String version, String build) {
    return 'व्हर्जन $version ($build)';
  }

  @override
  String get houseTabHome => 'होम';

  @override
  String get houseTabHistory => 'हिस्ट्री';

  @override
  String get houseHomeTitle => 'घराचा नकाशा';

  @override
  String get houseHomeSubtitle => 'प्लॉटची माहिती भरा, नकाशा आणि खर्च मिळवा';

  @override
  String get houseSettings => 'सेटिंग्ज';

  @override
  String housePlansLeft(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'आज $n नकाशे बाकी',
      one: 'आज 1 नकाशा बाकी',
    );
    return '$_temp0';
  }

  @override
  String get houseNoPlansLeft => 'आजची मर्यादा पूर्ण';

  @override
  String get houseFieldPincode => 'बांधकामाची जागा (पिनकोड)';

  @override
  String get houseFieldWidth => 'पुढची रुंदी';

  @override
  String get houseFieldWidthHint => 'रस्त्याच्या बाजूला';

  @override
  String get houseFieldLength => 'प्लॉटची खोली';

  @override
  String get houseFieldLengthHint => 'रस्त्यापासून मागेपर्यंत';

  @override
  String get houseFeet => 'ft';

  @override
  String get houseFieldFloors => 'किती मजले';

  @override
  String get houseFieldQuality => 'बांधकामाची क्वालिटी';

  @override
  String get houseQualityBasic => 'बेसिक';

  @override
  String get houseQualityStandard => 'स्टँडर्ड';

  @override
  String get houseQualityPremium => 'प्रीमियम';

  @override
  String get houseFieldScope => 'काय बांधायचे आहे';

  @override
  String get houseScopeFull => 'पूर्ण घर';

  @override
  String get houseScopeStructure => 'फक्त ढाचा';

  @override
  String get houseScopeFinishing => 'फक्त फिनिशिंग';

  @override
  String get houseMakeNaksha => 'घराचा नकाशा बनवा';

  @override
  String get houseGetKharcha => 'बांधकामाचा खर्च जाणून घ्या';

  @override
  String get housePincodeError => 'योग्य 6 अंकी पिनकोड लिहा';

  @override
  String get houseSideError => '10 ते 200 मधील पूर्ण संख्या लिहा';

  @override
  String get houseMakingNakshaTitle => 'तुमच्या घराचा नकाशा तयार होत आहे…';

  @override
  String get houseMakingNakshaStep1 => 'प्लॉटचे माप पाहिले जात आहे';

  @override
  String get houseMakingNakshaStep2 => 'खोल्या निवडल्या जात आहेत';

  @override
  String get houseMakingNakshaStep3 => 'खोल्या प्लॉटमध्ये बसवल्या जात आहेत';

  @override
  String get houseMakingNakshaStep4 => 'दरवाजे लावले जात आहेत';

  @override
  String get houseMakingKharchaTitle => 'खर्च काढला जात आहे…';

  @override
  String get houseMakingKharchaStep1 => 'एकूण क्षेत्रफळ काढले जात आहे';

  @override
  String get houseMakingKharchaStep2 => 'दर लावला जात आहे';

  @override
  String get houseMakingKharchaStep3 => 'हिशोब विभागला जात आहे';

  @override
  String get houseMakingNote =>
      'याला सुमारे एक मिनिट लागू शकतो. स्क्रीन उघडी ठेवा.';

  @override
  String get houseNaksha => 'नकाशा';

  @override
  String get houseKharcha => 'खर्च';

  @override
  String get houseFloor0 => 'तळमजला';

  @override
  String get houseFloor1 => 'पहिला मजला';

  @override
  String get houseFloor2 => 'दुसरा मजला';

  @override
  String get houseFloor3 => 'तिसरा मजला';

  @override
  String houseFloorAbove(String n) {
    return 'मजला $n';
  }

  @override
  String get houseRoad => 'रस्ता';

  @override
  String get houseChange => 'दुसरे डिझाइन';

  @override
  String get houseUsesOnePlan => 'आजचा 1 नकाशा वापरला जाईल';

  @override
  String get houseGetKharchaForThis => 'हे बांधण्याचा खर्च जाणून घ्या';

  @override
  String get houseMakeNakshaForThis => 'याचा नकाशा बनवा';

  @override
  String get houseViewNaksha => 'नकाशा पाहा';

  @override
  String get houseViewKharcha => 'खर्च पाहा';

  @override
  String get houseShare => 'पाठवा';

  @override
  String houseShareCaption(String app) {
    return '$app ने बनवले';
  }

  @override
  String get houseNoNakshaYet => 'या प्लॉटचा नकाशा अजून बनलेला नाही';

  @override
  String get houseNoKharchaYet => 'या प्लॉटचा खर्च अजून काढलेला नाही';

  @override
  String get houseNakshaInProgress => 'बनत आहे…';

  @override
  String get houseNakshaFailed =>
      'नकाशा आत्ता बनू शकला नाही. पुन्हा प्रयत्न करा.';

  @override
  String get houseConceptNote =>
      'हा कल्पनेसाठी बनवलेला सुरुवातीचा नकाशा आहे. बांधकामापूर्वी इंजिनिअर किंवा आर्किटेक्टकडून नक्की तपासून घ्या.';

  @override
  String get houseEstimate => 'अंदाजे खर्च';

  @override
  String houseEstimateRange(String low, String high) {
    return '$low ते $high दरम्यान';
  }

  @override
  String get houseEstimateNote =>
      'हा फक्त अंदाज आहे, कोटेशन नाही. खरा खर्च जागा, साहित्याचे भाव आणि कंत्राटदारानुसार बदलेल.';

  @override
  String get houseStatArea => 'एकूण क्षेत्रफळ';

  @override
  String get houseStatRate => 'दर';

  @override
  String get houseStatFloors => 'मजले';

  @override
  String get houseBreakdown => 'खर्च कुठे-कुठे';

  @override
  String get houseSqft => 'चौ. फूट';

  @override
  String get housePerSqft => 'प्रति चौ. फूट';

  @override
  String get houseLakh => 'लाख';

  @override
  String get houseCrore => 'कोटी';

  @override
  String get houseThousand => 'हजार';

  @override
  String get houseCostCement => 'सिमेंट';

  @override
  String get houseCostSteel => 'सळई (स्टील)';

  @override
  String get houseCostSand => 'वाळू आणि खडी';

  @override
  String get houseCostBricks => 'विटा / ब्लॉक';

  @override
  String get houseCostLabour => 'मजुरी';

  @override
  String get houseCostFlooring => 'फरशी आणि टाइल्स';

  @override
  String get houseCostDoorsWindows => 'दरवाजे आणि खिडक्या';

  @override
  String get houseCostElectrical => 'वीजकाम';

  @override
  String get houseCostPlumbing => 'प्लंबिंग आणि सॅनिटरी';

  @override
  String get houseCostPaint => 'पुट्टी आणि रंग';

  @override
  String get houseRoomLiving => 'दिवाणखाना';

  @override
  String get houseRoomDining => 'जेवणाची खोली';

  @override
  String get houseRoomKitchen => 'स्वयंपाकघर';

  @override
  String get houseRoomBedroom => 'बेडरूम';

  @override
  String get houseRoomMasterBedroom => 'मास्टर बेडरूम';

  @override
  String get houseRoomToilet => 'शौचालय';

  @override
  String get houseRoomPooja => 'देवघर';

  @override
  String get houseRoomParking => 'पार्किंग';

  @override
  String get houseRoomStore => 'स्टोअर';

  @override
  String get houseRoomUtility => 'धुलाई';

  @override
  String get houseRoomBalcony => 'बाल्कनी';

  @override
  String get houseRoomStudy => 'अभ्यासिका';

  @override
  String get houseRoomLounge => 'लाउंज';

  @override
  String get houseRoomShop => 'दुकान';

  @override
  String get houseRoomStairs => 'जिना';

  @override
  String get houseRoomOther => 'खोली';

  @override
  String get houseHistoryTitle => 'हिस्ट्री';

  @override
  String get houseHistorySubtitle => 'तुम्ही बनवलेले नकाशे आणि खर्च';

  @override
  String get houseHistoryEmptyTitle => 'इथे अजून काही नाही';

  @override
  String get houseHistoryEmptyBody =>
      'तुम्ही बनवलेले नकाशे आणि खर्च इथे राहतील.';

  @override
  String get houseHistoryError => 'हिस्ट्री आत्ता उघडता आली नाही';

  @override
  String get houseToday => 'आज';

  @override
  String get houseErrorDailyLimit =>
      'आजची मर्यादा पूर्ण झाली. उद्या पुन्हा बनवा.';

  @override
  String get houseErrorChangesUnavailable => 'डिझाइन बदलणे आत्ता उपलब्ध नाही.';

  @override
  String get houseErrorChangesFailed =>
      'आत्ता बदल होऊ शकला नाही. तुमचा नकाशा परत दिला आहे, थोड्या वेळाने पुन्हा प्रयत्न करा.';

  @override
  String get houseErrorChangesNotApplied =>
      'हा बदल नकाशात करता आला नाही. कोणत्या खोल्या बदलायच्या ते स्पष्ट लिहून पुन्हा सांगा.';

  @override
  String get houseErrorFailed => 'आत्ता बनू शकले नाही. पुन्हा प्रयत्न करा.';

  @override
  String get houseErrorNetwork =>
      'इंटरनेट नाही. कनेक्शन तपासून पुन्हा प्रयत्न करा.';

  @override
  String get houseErrorSignedOut =>
      'तुम्ही लॉग आउट झाला आहात. पुन्हा लॉग इन करा.';

  @override
  String get houseErrorSubscriptionRequired =>
      'नकाशा आणि खर्च बनवण्यासाठी सबस्क्रिप्शन हवे.';

  @override
  String get house3dTab => '3D';

  @override
  String get house3dInside => 'आतून';

  @override
  String get house3dOutside => 'बाहेरून';

  @override
  String get house3dAllFloors => 'सर्व';

  @override
  String get house3dHint =>
      'फिरवण्यासाठी बोटाने ओढा · झूमसाठी दोन बोटांनी पसरवा';

  @override
  String get house3dLabel => 'घराचे 3D मॉडेल';

  @override
  String get housePackButton => 'घराचा पॅक (PDF) पाठवा';

  @override
  String get housePackMaking => 'तुमचा घराचा पॅक तयार होत आहे…';

  @override
  String get housePackFailed =>
      'घराचा पॅक तयार होऊ शकला नाही. कृपया पुन्हा प्रयत्न करा.';

  @override
  String get housePackTitle => 'घराचा पॅक';

  @override
  String get housePackSubtitle =>
      'तुमच्या घराचा नकाशा, 3D चित्रे आणि खर्च — तुमच्या ठेकेदाराला किंवा मिस्त्रीला दाखवण्यासाठी.';

  @override
  String get housePackPincode => 'पिनकोड';

  @override
  String get housePackPlotSize => 'प्लॉटचा आकार';

  @override
  String get housePackDate => 'तारीख';

  @override
  String get housePackFront => 'बाहेरून, रस्त्याकडून';

  @override
  String get housePackMoreSides => 'बाहेरून, आणखी दोन बाजूंनी';

  @override
  String get housePackBackLeft => 'मागून, डावीकडून';

  @override
  String get housePackRight => 'उजवीकडून';

  @override
  String get housePackInside => 'आतून, 3D मध्ये';

  @override
  String get housePackRooms => 'खोल्या';

  @override
  String get housePackRoom => 'खोली';

  @override
  String get housePackSize => 'आकार';

  @override
  String get housePackArea => 'क्षेत्रफळ';

  @override
  String get housePackNoCost =>
      'खर्च: अजून काढलेला नाही. ॲपमध्ये खर्च टॅब उघडून काढा.';

  @override
  String housePackPage(String n, String total) {
    return 'पान $n / $total';
  }

  @override
  String get houseChoicesTitle => 'तुमच्या निवडी';

  @override
  String get houseChoiceAuto => 'आपोआप';

  @override
  String get houseChoiceBedrooms => 'बेडरूम';

  @override
  String get houseChoiceToilets => 'टॉयलेट';

  @override
  String get houseToiletCommon => 'फक्त कॉमन';

  @override
  String get houseToiletOneAttached => 'एक अटॅच्ड';

  @override
  String get houseToiletAllAttached => 'सर्व अटॅच्ड';

  @override
  String get houseChoiceParking => 'पार्किंग';

  @override
  String get houseParkingNone => 'नाही';

  @override
  String get houseParkingBike => 'बाईक';

  @override
  String get houseParkingCar1 => '1 कार';

  @override
  String get houseParkingCar2 => '2 कार';

  @override
  String get houseChoiceFacing => 'रस्ता कोणत्या दिशेला आहे?';

  @override
  String get houseFacingN => 'उत्तर';

  @override
  String get houseFacingE => 'पूर्व';

  @override
  String get houseFacingS => 'दक्षिण';

  @override
  String get houseFacingW => 'पश्चिम';

  @override
  String get houseChoiceAlso => 'आणखी हवे';

  @override
  String get houseChoiceVastu => 'वास्तुनुसार';

  @override
  String get houseChangeChoices => 'निवडी बदला';

  @override
  String get houseChoicesSheetTitle => 'तुमच्या निवडी बदला';

  @override
  String get houseChoicesSheetConfirm => 'नवीन नकाशा बनवा';

  @override
  String houseDesignOf(String n, String total) {
    return 'डिझाइन $n / $total';
  }

  @override
  String get houseNoteBedroomsShort =>
      'या प्लॉटवर तुम्ही मागितल्यापेक्षा कमी बेडरूम बसले.';

  @override
  String houseNoteRoomDropped(String room) {
    return 'यासाठी जागा उरली नाही: $room';
  }

  @override
  String get houseNoteParkingReduced =>
      'या प्लॉटवर मागितल्यापेक्षा कमी पार्किंग बसली.';

  @override
  String houseNoteVastu(String rule) {
    return 'वास्तूचा हा नियम पाळता आला नाही: $rule';
  }

  @override
  String get houseVastuKitchenSe => 'स्वयंपाकघर आग्नेयेला';

  @override
  String get houseVastuMasterSw => 'मास्टर बेडरूम नैऋत्येला';

  @override
  String get houseVastuPoojaNe => 'देवघर ईशान्येला';

  @override
  String get houseVastuNoToiletNe => 'ईशान्येला टॉयलेट नको';

  @override
  String get houseVastuStairsSw => 'जिना दक्षिण किंवा पश्चिमेला';

  @override
  String get houseNoteNoPassage =>
      'प्लॉट पॅसेजसाठी खूप अरुंद आहे: खोल्या एकमेकांत उघडतात.';

  @override
  String get houseNoteUpperUnplanned =>
      'प्लॉट जिन्यासाठी खूप लहान आहे: वरचे मजले मोकळे सोडले आहेत.';

  @override
  String get houseRoomPassage => 'पॅसेज';

  @override
  String get houseRoomPorch => 'पोर्च';

  @override
  String get houseRoomDress => 'ड्रेसिंग';

  @override
  String get houseRoomOpenSpace => 'मोकळी जागा';

  @override
  String get houseRoomGarden => 'बाग';

  @override
  String get houseRoomTerrace => 'गच्ची';

  @override
  String get housePoojaRoom => 'देवघर';

  @override
  String get otpChange => 'बदला';

  @override
  String get otpAutoFill => 'SMS येताच कोड आपोआप भरला जाईल';

  @override
  String get otpNotReceived => 'कोड मिळाला नाही?';

  @override
  String get signInHeadline => 'तुमच्या घराचा नकाशा, एका मिनिटात तयार';

  @override
  String get signInPitch =>
      'तुमच्या प्लॉटचा नकाशा, 3D मॉडेल आणि बांधकामाचा खर्च. भारतीय घरांसाठी.';

  @override
  String get signInTile3d => '3D मॉडेल';

  @override
  String get houseSectionPlot => '1 · तुमचा प्लॉट';

  @override
  String get houseSectionHome => '2 · तुमचे घर';

  @override
  String get houseMoreOptions => 'अधिक पर्याय · टॉयलेट, दर्जा';

  @override
  String get houseFewerOptions => 'कमी पर्याय';

  @override
  String get housePackCardTitle => 'तुमच्या बांधकाम करणाऱ्यासाठी घराचा पॅक';

  @override
  String get housePackCardBody => 'नकाशा, 3D चित्रे आणि खर्च, एका PDF मध्ये';

  @override
  String get housePackCardSend => 'पाठवा';

  @override
  String get paywallPerkPlan => 'तुमच्या भाषेत घराचा नकाशा';

  @override
  String get paywallPerk3d => 'शेअर करण्यासाठी 3D मॉडेल';

  @override
  String get paywallPerkPack => 'खर्च आणि बांधकामासाठी PDF';

  @override
  String get profileSignedInWith => 'तुमच्या मोबाइल नंबरने साइन इन';

  @override
  String get profilePremium => 'प्रीमियम';

  @override
  String profilePlansLeftLabel(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'आज उरलेले नकाशे',
    );
    return '$_temp0';
  }

  @override
  String profilePlotsSavedLabel(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'सेव्ह केलेले प्लॉट',
    );
    return '$_temp0';
  }

  @override
  String get profileHelp => 'मदत: कॉल किंवा WhatsApp';

  @override
  String get profileWhatsApp => 'WhatsApp';

  @override
  String get profilePolicies => 'अटी आणि धोरणे';
}
