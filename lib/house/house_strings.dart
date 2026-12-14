import 'house_models.dart';

/// The languages of the house screens. Hindi first: it is the language the
/// people this is made for read. The sign-in and paywall screens are worded
/// by the backend and are not covered by this.
enum HouseLanguage {
  hindi('hi', 'हिंदी'),
  english('en', 'English');

  const HouseLanguage(this.code, this.ownName);

  /// What is saved on the device and sent to analytics.
  final String code;

  /// The language's name in itself, for the chooser.
  final String ownName;

  static HouseLanguage fromCode(String? code) => HouseLanguage.values
      .firstWhere((HouseLanguage l) => l.code == code, orElse: () => hindi);
}

/// Every word on the house screens, in one language.
class HouseStrings {
  const HouseStrings._({
    required this.tabHome,
    required this.tabHistory,
    required this.homeTitle,
    required this.homeSubtitle,
    required this.settings,
    required this.plansLeft,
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
    required this.fieldNotes,
    required this.notesHint,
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
    required this.floorNames,
    required this.floorAbove,
    required this.road,
    required this.change,
    required this.changeTitle,
    required this.changeSubtitle,
    required this.changeHint,
    required this.changeConfirm,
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
    required this.notesNotUsed,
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
  });

  final String tabHome;
  final String tabHistory;
  final String homeTitle;
  final String homeSubtitle;
  final String settings;

  /// `{n}` is how many.
  final String plansLeft;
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
  final String fieldNotes;
  final String notesHint;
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

  /// The ground floor and the floors above it, by level.
  final List<String> floorNames;

  /// For a level past [floorNames]. `{n}` is the level.
  final String floorAbove;
  final String road;
  final String change;
  final String changeTitle;
  final String changeSubtitle;
  final String changeHint;
  final String changeConfirm;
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
  final String notesNotUsed;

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

  static HouseStrings of(HouseLanguage language) => switch (language) {
        HouseLanguage.hindi => _hindi,
        HouseLanguage.english => _english,
      };

  /// The name of a floor, by level.
  String floorName(int level) => level < floorNames.length
      ? floorNames[level]
      : floorAbove.replaceFirst('{n}', '$level');

  /// A room's label: its own name, the kind's name in this language, or, for
  /// a kind this version does not know, the server's word made readable.
  String roomName(PlanRoom room) =>
      room.name ?? rooms[room.type] ?? room.type.replaceAll('_', ' ');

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

  static const HouseStrings _hindi = HouseStrings._(
    tabHome: 'होम',
    tabHistory: 'हिस्ट्री',
    homeTitle: 'घर का नक्शा',
    homeSubtitle: 'प्लॉट की जानकारी भरें, नक्शा और खर्चा पाएं',
    settings: 'सेटिंग्स',
    plansLeft: 'आज {n} नक्शे बाकी',
    noPlansLeft: 'आज की सीमा पूरी',
    fieldPincode: 'निर्माण की जगह (पिनकोड)',
    fieldWidth: 'आगे की चौड़ाई',
    fieldWidthHint: 'सड़क की तरफ़',
    fieldLength: 'प्लॉट की गहराई',
    fieldLengthHint: 'सड़क से पीछे तक',
    feet: 'ft',
    fieldFloors: 'कितनी मंज़िल',
    fieldQuality: 'निर्माण की क्वालिटी',
    qualities: <HouseQuality, String>{
      HouseQuality.basic: 'बेसिक',
      HouseQuality.standard: 'स्टैंडर्ड',
      HouseQuality.premium: 'प्रीमियम',
    },
    fieldScope: 'क्या बनवाना है',
    scopes: <HouseScope, String>{
      HouseScope.full: 'पूरा घर',
      HouseScope.structure: 'सिर्फ़ ढांचा',
      HouseScope.finishing: 'सिर्फ़ फ़िनिशिंग',
    },
    fieldNotes: 'और कुछ बताना चाहें (ज़रूरी नहीं)',
    notesHint: 'जैसे: 3 बेडरूम चाहिए, आगे पार्किंग, पूजा घर…',
    makeNaksha: 'घर का नक्शा बनाएं',
    getKharcha: 'बनाने का खर्चा जानें',
    pincodeError: '6 अंकों का सही पिनकोड लिखें',
    sideError: '10 से 200 के बीच पूरा नंबर लिखें',
    makingNakshaTitle: 'आपके घर का नक्शा बन रहा है…',
    makingNakshaSteps: <String>[
      'प्लॉट का नाप देखा जा रहा है',
      'कमरे चुने जा रहे हैं',
      'कमरे प्लॉट में बिठाए जा रहे हैं',
      'दरवाज़े लगाए जा रहे हैं',
    ],
    makingKharchaTitle: 'खर्चा निकाला जा रहा है…',
    makingKharchaSteps: <String>[
      'कुल एरिया निकाला जा रहा है',
      'रेट लगाया जा रहा है',
      'हिसाब बांटा जा रहा है',
    ],
    makingNote: 'इसमें करीब एक मिनट लग सकता है। स्क्रीन खुली रखें।',
    naksha: 'नक्शा',
    kharcha: 'खर्चा',
    floorNames: <String>['ग्राउंड फ़्लोर', 'पहली मंज़िल', 'दूसरी मंज़िल', 'तीसरी मंज़िल'],
    floorAbove: 'मंज़िल {n}',
    road: 'सड़क',
    change: 'दूसरा डिज़ाइन',
    changeTitle: 'क्या बदलना है?',
    changeSubtitle: 'बताएं क्या बदलना है। इसी प्लॉट का नया नक्शा बनेगा।',
    changeHint: 'जैसे: "किचन बड़ा करें" या "दरवाज़े के पास पूजा घर बनाएं"',
    changeConfirm: 'बनाएं',
    cancel: 'रहने दें',
    usesOnePlan: 'आज का 1 नक्शा लगेगा',
    getKharchaForThis: 'इसे बनाने का खर्चा जानें',
    makeNakshaForThis: 'इसका नक्शा बनाएं',
    viewNaksha: 'नक्शा देखें',
    viewKharcha: 'खर्चा देखें',
    share: 'भेजें',
    shareCaption: '{app} से बनाया गया',
    noNakshaYet: 'इस प्लॉट का नक्शा अभी नहीं बना',
    noKharchaYet: 'इस प्लॉट का खर्चा अभी नहीं निकला',
    nakshaInProgress: 'बन रहा है…',
    nakshaFailed: 'नक्शा अभी नहीं बन पाया। दोबारा कोशिश करें।',
    notesNotUsed:
        'आपकी लिखी बातें अभी इस नक्शे में नहीं जुड़ पाईं। यह नक्शा प्लॉट के नाप के हिसाब से बना है।',
    conceptNote:
        'यह एक शुरुआती नक्शा है, आइडिया के लिए। बनवाने से पहले इंजीनियर या आर्किटेक्ट से ज़रूर पास कराएं।',
    estimate: 'अंदाज़न खर्चा',
    estimateRange: '{low} से {high} के बीच',
    estimateNote:
        'यह सिर्फ़ अंदाज़ा है, कोटेशन नहीं। असली खर्चा जगह, सामान के भाव और ठेकेदार के हिसाब से बदलेगा।',
    statArea: 'कुल एरिया',
    statRate: 'रेट',
    statFloors: 'मंज़िलें',
    breakdown: 'खर्चा कहां-कहां',
    sqft: 'वर्ग फ़ुट',
    perSqft: 'प्रति वर्ग फ़ुट',
    lakh: 'लाख',
    crore: 'करोड़',
    thousand: 'हज़ार',
    costHeads: <String, String>{
      'cement': 'सीमेंट',
      'steel': 'सरिया (स्टील)',
      'sand': 'रेत और गिट्टी',
      'bricks': 'ईंट / ब्लॉक',
      'labour': 'मज़दूरी',
      'flooring': 'फ़र्श और टाइल्स',
      'doors_windows': 'दरवाज़े और खिड़कियां',
      'electrical': 'बिजली का काम',
      'plumbing': 'प्लंबिंग और सैनिटरी',
      'paint': 'पुट्टी और पेंट',
    },
    rooms: <String, String>{
      'living': 'बैठक',
      'dining': 'भोजन कक्ष',
      'kitchen': 'रसोई',
      'bedroom': 'बेडरूम',
      'master_bedroom': 'मास्टर बेडरूम',
      'toilet': 'शौचालय',
      'pooja': 'पूजा',
      'parking': 'पार्किंग',
      'store': 'स्टोर',
      'utility': 'धुलाई',
      'balcony': 'बालकनी',
      'study': 'स्टडी',
      'lounge': 'लाउंज',
      'shop': 'दुकान',
      'stairs': 'सीढ़ी',
      'other': 'कमरा',
    },
    historyTitle: 'हिस्ट्री',
    historySubtitle: 'आपके बनाए नक्शे और खर्चे',
    historyEmptyTitle: 'अभी यहां कुछ नहीं है',
    historyEmptyBody: 'आप जो नक्शे और खर्चे बनाएंगे, वे यहां रहेंगे।',
    historyError: 'हिस्ट्री अभी नहीं खुल पाई',
    retry: 'दोबारा कोशिश करें',
    today: 'आज',
    errorDailyLimit: 'आज की सीमा पूरी हो गई। कल फिर बनाएं।',
    errorChangesUnavailable: 'डिज़ाइन बदलना अभी उपलब्ध नहीं है।',
    errorChangesFailed:
        'अभी बदलाव नहीं हो पाया। आपका नक्शा वापस कर दिया गया है, थोड़ी देर में फिर कोशिश करें।',
    errorChangesNotApplied:
        'यह बदलाव नक्शे में नहीं हो पाया। कमरों के बारे में साफ़ लिखकर दोबारा बताएं।',
    errorFailed: 'अभी नहीं बन पाया। दोबारा कोशिश करें।',
    errorNetwork: 'इंटरनेट नहीं मिल रहा। कनेक्शन देखकर दोबारा कोशिश करें।',
    errorSignedOut: 'आप लॉग आउट हो गए हैं। दोबारा लॉग इन करें।',
    errorSubscriptionRequired: 'नक्शा और खर्चा बनाने के लिए सब्सक्रिप्शन चाहिए।',
    language: 'भाषा',
  );

  static const HouseStrings _english = HouseStrings._(
    tabHome: 'Home',
    tabHistory: 'History',
    homeTitle: 'House plan',
    homeSubtitle: 'Fill in your plot to get a plan and what it will cost',
    settings: 'Settings',
    plansLeft: '{n} plans left today',
    noPlansLeft: "Today's limit reached",
    fieldPincode: 'Where you are building (pincode)',
    fieldWidth: 'Width at the front',
    fieldWidthHint: 'Along the road',
    fieldLength: 'Depth of the plot',
    fieldLengthHint: 'From the road to the back',
    feet: 'ft',
    fieldFloors: 'How many floors',
    fieldQuality: 'Build quality',
    qualities: <HouseQuality, String>{
      HouseQuality.basic: 'Basic',
      HouseQuality.standard: 'Standard',
      HouseQuality.premium: 'Premium',
    },
    fieldScope: 'What you are building',
    scopes: <HouseScope, String>{
      HouseScope.full: 'Whole house',
      HouseScope.structure: 'Structure only',
      HouseScope.finishing: 'Finishing only',
    },
    fieldNotes: 'Anything else you want (optional)',
    notesHint: 'For example: 3 bedrooms, parking in front, a pooja room…',
    makeNaksha: 'Make the house plan',
    getKharcha: 'Get the building cost',
    pincodeError: 'Enter a valid 6-digit pincode',
    sideError: 'Enter a whole number from 10 to 200',
    makingNakshaTitle: 'Your house plan is being made…',
    makingNakshaSteps: <String>[
      'Reading the size of the plot',
      'Choosing the rooms',
      'Fitting the rooms to the plot',
      'Placing the doors',
    ],
    makingKharchaTitle: 'Working out the cost…',
    makingKharchaSteps: <String>[
      'Working out the built-up area',
      'Applying the rate',
      'Splitting the cost into heads',
    ],
    makingNote: 'This can take about a minute. Please keep the screen open.',
    naksha: 'Plan',
    kharcha: 'Cost',
    floorNames: <String>['Ground floor', 'First floor', 'Second floor', 'Third floor'],
    floorAbove: 'Floor {n}',
    road: 'ROAD',
    change: 'Another design',
    changeTitle: 'What should change?',
    changeSubtitle: 'Say what to change. A new plan is made for the same plot.',
    changeHint:
        'For example: "Make the kitchen bigger" or "Add a pooja room near the entrance"',
    changeConfirm: 'Make it',
    cancel: 'Cancel',
    usesOnePlan: "Uses 1 of today's plans",
    getKharchaForThis: 'Get the cost of building this',
    makeNakshaForThis: 'Make the plan for this',
    viewNaksha: 'View plan',
    viewKharcha: 'View cost',
    share: 'Share',
    shareCaption: 'Made with {app}',
    noNakshaYet: 'The plan for this plot has not been made yet',
    noKharchaYet: 'The cost for this plot has not been worked out yet',
    nakshaInProgress: 'In progress…',
    nakshaFailed: 'The plan could not be made. Please try again.',
    notesNotUsed:
        'What you wrote could not be added to this plan yet. It was made from the size of the plot.',
    conceptNote:
        'This is a first sketch, to get ideas from. Have an engineer or architect check it before you build.',
    estimate: 'Estimated cost',
    estimateRange: 'Between {low} and {high}',
    estimateNote:
        'This is an estimate, not a quotation. The real cost depends on the place, material prices and your contractor.',
    statArea: 'Built-up area',
    statRate: 'Rate',
    statFloors: 'Floors',
    breakdown: 'Where the money goes',
    sqft: 'sq ft',
    perSqft: 'per sq ft',
    lakh: 'lakh',
    crore: 'crore',
    thousand: 'thousand',
    costHeads: <String, String>{
      'cement': 'Cement',
      'steel': 'Steel',
      'sand': 'Sand and aggregate',
      'bricks': 'Bricks / blocks',
      'labour': 'Labour',
      'flooring': 'Flooring and tiles',
      'doors_windows': 'Doors and windows',
      'electrical': 'Electrical',
      'plumbing': 'Plumbing and sanitary',
      'paint': 'Putty and paint',
    },
    rooms: <String, String>{
      'living': 'Living',
      'dining': 'Dining',
      'kitchen': 'Kitchen',
      'bedroom': 'Bedroom',
      'master_bedroom': 'Master bedroom',
      'toilet': 'Toilet',
      'pooja': 'Pooja',
      'parking': 'Parking',
      'store': 'Store',
      'utility': 'Utility',
      'balcony': 'Balcony',
      'study': 'Study',
      'lounge': 'Lounge',
      'shop': 'Shop',
      'stairs': 'Stairs',
      'other': 'Room',
    },
    historyTitle: 'History',
    historySubtitle: 'Your saved plans and costs',
    historyEmptyTitle: 'Nothing here yet',
    historyEmptyBody: 'Plans and costs you make will be saved here.',
    historyError: 'Your history could not be opened',
    retry: 'Try again',
    today: 'Today',
    errorDailyLimit: "You have reached today's limit. Come back tomorrow.",
    errorChangesUnavailable: 'Changing a design is not available right now.',
    errorChangesFailed:
        'The change could not be made just now. Your plan was given back; try again in a little while.',
    errorChangesNotApplied:
        'That change could not be made to the plan. Say plainly which rooms to change and try again.',
    errorFailed: 'It could not be made right now. Please try again.',
    errorNetwork: 'No internet. Check your connection and try again.',
    errorSignedOut: 'You have been signed out. Sign in again.',
    errorSubscriptionRequired: 'You need a subscription to make plans and costs.',
    language: 'Language',
  );
}
