// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get continueLabel => 'Continue';

  @override
  String get cancel => 'Cancel';

  @override
  String get close => 'Close';

  @override
  String get retry => 'Try again';

  @override
  String get languageTitle => 'Choose your language';

  @override
  String get languageSubtitle => 'अपनी भाषा चुनें';

  @override
  String get language => 'Language';

  @override
  String bootstrapFailed(String app) {
    return '$app couldn\'t start';
  }

  @override
  String phoneWelcome(String app) {
    return 'Welcome to $app';
  }

  @override
  String get phoneSubtitle =>
      'Enter your mobile number to sign in or create your account.';

  @override
  String get phoneLabel => 'Mobile number';

  @override
  String get phoneTestMode => 'Test mode: no SMS is sent.';

  @override
  String get sendCode => 'Send code';

  @override
  String get phoneSmsNote => 'We\'ll send a 6-digit code by SMS.';

  @override
  String get phoneEmpty => 'Enter your mobile number.';

  @override
  String get phoneInvalidIndia => 'Enter a valid 10-digit mobile number.';

  @override
  String get phoneInvalidOther => 'Enter a valid mobile number.';

  @override
  String countryLabel(String country, String code) {
    return 'Country: $country, +$code';
  }

  @override
  String get countryTitle => 'Choose your country';

  @override
  String get countrySearchHint => 'Search country or code';

  @override
  String countryNoMatch(String query) {
    return 'No country matches \"$query\".';
  }

  @override
  String get changeNumber => 'Change number';

  @override
  String get otpTitle => 'Enter the code';

  @override
  String otpSentTo(String phone) {
    return 'Sent by SMS to $phone';
  }

  @override
  String otpResendIn(String time) {
    return 'Resend code in $time';
  }

  @override
  String get otpResend => 'Resend code';

  @override
  String otpTestMode(String code) {
    return 'Test mode: no SMS is sent. The code is $code.';
  }

  @override
  String get verify => 'Verify';

  @override
  String get otpFieldLabel => '6-digit code';

  @override
  String get legalConsentLead => 'By continuing, you agree to our ';

  @override
  String get termsOfService => 'Terms of Service';

  @override
  String get legalAnd => ' and ';

  @override
  String get privacyPolicy => 'Privacy Policy';

  @override
  String get legalConsentTail => '.';

  @override
  String get refundPolicy => 'Refund Policy';

  @override
  String get cancellationPolicy => 'Cancellation Policy';

  @override
  String logoLabel(String app) {
    return '$app logo';
  }

  @override
  String paywallUnlock(String app) {
    return 'Unlock $app';
  }

  @override
  String get paywallFeaturePlan => 'House floor plan';

  @override
  String get paywallFeatureCost => 'Cost estimate';

  @override
  String get paywallFeatureShare => 'Save and share';

  @override
  String get paywallFeatureCancel => 'Cancel anytime';

  @override
  String paywallPayNow(String trial) {
    return 'Pay Now $trial';
  }

  @override
  String get paywallUpiSelect => 'Select UPI App';

  @override
  String get paywallUpiSheetTitle => 'Pay with UPI AutoPay';

  @override
  String get payingWith => 'Paying with';

  @override
  String autoPayMonth(String recurring) {
    return 'then $recurring/month by UPI AutoPay · Cancel anytime';
  }

  @override
  String autoPayWeek(String recurring) {
    return 'then $recurring/week by UPI AutoPay · Cancel anytime';
  }

  @override
  String priceLabelMonth(String trial, String recurring) {
    return '$trial today, then $recurring a month';
  }

  @override
  String priceLabelWeek(String trial, String recurring) {
    return '$trial today, then $recurring a week';
  }

  @override
  String get paywallTestMode => 'Test mode: no payment is taken.';

  @override
  String ratingLabel(String value, String caption) {
    return 'Rated $value out of 5. $caption';
  }

  @override
  String get previewVideoLabel => 'Preview video';

  @override
  String get payOpeningUpi => 'Opening your UPI app';

  @override
  String payOpeningApp(String app) {
    return 'Opening $app';
  }

  @override
  String get payConfirming => 'Confirming your payment';

  @override
  String get payPreparing => 'Getting your payment ready';

  @override
  String get payKeepOpen =>
      'This takes a few seconds. Please keep the app open.';

  @override
  String get noUpiApp =>
      'No UPI app was found on this phone. Install PhonePe, Google Pay, Paytm or BHIM, then come back.';

  @override
  String get errNetwork => 'We couldn\'t reach the server.';

  @override
  String get errNetworkHint => 'Check your connection and try again.';

  @override
  String get errTooMany => 'Too many attempts.';

  @override
  String get errTooManyHint => 'Wait a minute, then try again.';

  @override
  String get errWrongCode => 'That code isn\'t right, or it has expired.';

  @override
  String get errWrongCodeHint => 'Check the SMS, or ask for a new code.';

  @override
  String get errSignedOut => 'You have been signed out. Sign in again.';

  @override
  String get errCountry => 'We can\'t send codes to this country yet.';

  @override
  String get errCountryHint => 'Use an Indian mobile number.';

  @override
  String get errAlreadySubscribed => 'Your subscription is already active.';

  @override
  String get errPlanChanged =>
      'The price has changed. Please check it and try again.';

  @override
  String get errServer => 'Something went wrong on our side. Try again.';

  @override
  String errCodeHint(String code) {
    return 'Error code: $code';
  }

  @override
  String get errUpiUnavailable => 'That UPI app couldn\'t be opened.';

  @override
  String get errUpiUnavailableHint => 'Choose another UPI app.';

  @override
  String get errDeclined => 'The payment didn\'t go through.';

  @override
  String get errDeclinedHint =>
      'Nothing was charged. Try again, or use another UPI app.';

  @override
  String get errPending => 'We\'re still confirming your payment.';

  @override
  String get errPendingHint =>
      'This can take a minute. If the payment went through, you will be let in on your own.';

  @override
  String get errSlowNetworkHint =>
      'Check your connection and try again. Nothing was charged.';

  @override
  String get errUnsupported => 'Payments are not available on this device.';

  @override
  String get errGeneric => 'Something went wrong.';

  @override
  String get profileTitle => 'Profile';

  @override
  String get account => 'Account';

  @override
  String aboutApp(String app) {
    return 'About $app';
  }

  @override
  String get aboutSubtitle => 'Contact us, terms and policies';

  @override
  String get logOut => 'Log out';

  @override
  String get logOutTitle => 'Log out?';

  @override
  String get logOutBody =>
      'Your plans and costs are saved with your number and will be here when you sign back in.';

  @override
  String get signedIn => 'Signed in';

  @override
  String get callUs => 'Call us';

  @override
  String get emailUs => 'Email us';

  @override
  String appVersion(String version, String build) {
    return 'Version $version ($build)';
  }

  @override
  String get houseTabHome => 'Home';

  @override
  String get houseTabHistory => 'History';

  @override
  String get houseHomeTitle => 'House plan';

  @override
  String get houseHomeSubtitle =>
      'Fill in your plot to get a plan and what it will cost';

  @override
  String get houseSettings => 'Settings';

  @override
  String housePlansLeft(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n plans left today',
      one: '1 plan left today',
    );
    return '$_temp0';
  }

  @override
  String get houseNoPlansLeft => 'Today\'s limit reached';

  @override
  String get houseFieldPincode => 'Where you are building (pincode)';

  @override
  String get houseFieldWidth => 'Width at the front';

  @override
  String get houseFieldWidthHint => 'Along the road';

  @override
  String get houseFieldLength => 'Depth of the plot';

  @override
  String get houseFieldLengthHint => 'From the road to the back';

  @override
  String get houseFeet => 'ft';

  @override
  String get houseFieldFloors => 'How many floors';

  @override
  String get houseFieldQuality => 'Build quality';

  @override
  String get houseQualityBasic => 'Basic';

  @override
  String get houseQualityStandard => 'Standard';

  @override
  String get houseQualityPremium => 'Premium';

  @override
  String get houseFieldScope => 'What you are building';

  @override
  String get houseScopeFull => 'Whole house';

  @override
  String get houseScopeStructure => 'Structure only';

  @override
  String get houseScopeFinishing => 'Finishing only';

  @override
  String get houseMakeNaksha => 'Make the house plan';

  @override
  String get houseGetKharcha => 'Get the building cost';

  @override
  String get housePincodeError => 'Enter a valid 6-digit pincode';

  @override
  String get houseSideError => 'Enter a whole number from 10 to 200';

  @override
  String get houseMakingNakshaTitle => 'Your house plan is being made…';

  @override
  String get houseMakingNakshaStep1 => 'Reading the size of the plot';

  @override
  String get houseMakingNakshaStep2 => 'Choosing the rooms';

  @override
  String get houseMakingNakshaStep3 => 'Fitting the rooms to the plot';

  @override
  String get houseMakingNakshaStep4 => 'Placing the doors';

  @override
  String get houseMakingKharchaTitle => 'Working out the cost…';

  @override
  String get houseMakingKharchaStep1 => 'Working out the built-up area';

  @override
  String get houseMakingKharchaStep2 => 'Applying the rate';

  @override
  String get houseMakingKharchaStep3 => 'Splitting the cost into heads';

  @override
  String get houseMakingNote =>
      'This can take about a minute. Please keep the screen open.';

  @override
  String get houseNaksha => 'Plan';

  @override
  String get houseKharcha => 'Cost';

  @override
  String get houseFloor0 => 'Ground floor';

  @override
  String get houseFloor1 => 'First floor';

  @override
  String get houseFloor2 => 'Second floor';

  @override
  String get houseFloor3 => 'Third floor';

  @override
  String houseFloorAbove(String n) {
    return 'Floor $n';
  }

  @override
  String get houseRoad => 'ROAD';

  @override
  String get houseChange => 'Another design';

  @override
  String get houseUsesOnePlan => 'Uses 1 of today\'s plans';

  @override
  String get houseGetKharchaForThis => 'Get the cost of building this';

  @override
  String get houseMakeNakshaForThis => 'Make the plan for this';

  @override
  String get houseViewNaksha => 'View plan';

  @override
  String get houseViewKharcha => 'View cost';

  @override
  String get houseShare => 'Share';

  @override
  String houseShareCaption(String app) {
    return 'Made with $app';
  }

  @override
  String get houseNoNakshaYet => 'The plan for this plot has not been made yet';

  @override
  String get houseNoKharchaYet =>
      'The cost for this plot has not been worked out yet';

  @override
  String get houseNakshaInProgress => 'In progress…';

  @override
  String get houseNakshaFailed =>
      'The plan could not be made. Please try again.';

  @override
  String get houseConceptNote =>
      'This is a first sketch, to get ideas from. Have an engineer or architect check it before you build.';

  @override
  String get houseEstimate => 'Estimated cost';

  @override
  String houseEstimateRange(String low, String high) {
    return 'Between $low and $high';
  }

  @override
  String get houseEstimateNote =>
      'This is an estimate, not a quotation. The real cost depends on the place, material prices and your contractor.';

  @override
  String get houseStatArea => 'Built-up area';

  @override
  String get houseStatRate => 'Rate';

  @override
  String get houseStatFloors => 'Floors';

  @override
  String get houseBreakdown => 'Where the money goes';

  @override
  String get houseSqft => 'sq ft';

  @override
  String get housePerSqft => 'per sq ft';

  @override
  String get houseLakh => 'lakh';

  @override
  String get houseCrore => 'crore';

  @override
  String get houseThousand => 'thousand';

  @override
  String get houseCostCement => 'Cement';

  @override
  String get houseCostSteel => 'Steel';

  @override
  String get houseCostSand => 'Sand and aggregate';

  @override
  String get houseCostBricks => 'Bricks / blocks';

  @override
  String get houseCostLabour => 'Labour';

  @override
  String get houseCostFlooring => 'Flooring and tiles';

  @override
  String get houseCostDoorsWindows => 'Doors and windows';

  @override
  String get houseCostElectrical => 'Electrical';

  @override
  String get houseCostPlumbing => 'Plumbing and sanitary';

  @override
  String get houseCostPaint => 'Putty and paint';

  @override
  String get houseRoomLiving => 'Living';

  @override
  String get houseRoomDining => 'Dining';

  @override
  String get houseRoomKitchen => 'Kitchen';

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
  String get houseRoomUtility => 'Utility';

  @override
  String get houseRoomBalcony => 'Balcony';

  @override
  String get houseRoomStudy => 'Study';

  @override
  String get houseRoomLounge => 'Lounge';

  @override
  String get houseRoomShop => 'Shop';

  @override
  String get houseRoomStairs => 'Stairs';

  @override
  String get houseRoomOther => 'Room';

  @override
  String get houseHistoryTitle => 'History';

  @override
  String get houseHistorySubtitle => 'Your saved plans and costs';

  @override
  String get houseHistoryEmptyTitle => 'Nothing here yet';

  @override
  String get houseHistoryEmptyBody =>
      'Plans and costs you make will be saved here.';

  @override
  String get houseHistoryError => 'Your history could not be opened';

  @override
  String get houseToday => 'Today';

  @override
  String get houseErrorDailyLimit =>
      'You have reached today\'s limit. Come back tomorrow.';

  @override
  String get houseErrorChangesUnavailable =>
      'Changing a design is not available right now.';

  @override
  String get houseErrorChangesFailed =>
      'The change could not be made just now. Your plan was given back; try again in a little while.';

  @override
  String get houseErrorChangesNotApplied =>
      'That change could not be made to the plan. Say plainly which rooms to change and try again.';

  @override
  String get houseErrorFailed =>
      'It could not be made right now. Please try again.';

  @override
  String get houseErrorNetwork =>
      'No internet. Check your connection and try again.';

  @override
  String get houseErrorSignedOut => 'You have been signed out. Sign in again.';

  @override
  String get houseErrorSubscriptionRequired =>
      'You need a subscription to make plans and costs.';

  @override
  String get house3dTab => '3D';

  @override
  String get house3dInside => 'Inside';

  @override
  String get house3dOutside => 'Outside';

  @override
  String get house3dAllFloors => 'All';

  @override
  String get house3dHint => 'Drag to turn · pinch to zoom';

  @override
  String get house3dLabel => '3D model of the house';

  @override
  String get housePackButton => 'Share house pack (PDF)';

  @override
  String get housePackMaking => 'Making your house pack…';

  @override
  String get housePackFailed =>
      'The house pack could not be made. Please try again.';

  @override
  String get housePackTitle => 'House pack';

  @override
  String get housePackSubtitle =>
      'Plan, 3D views and cost of your house, to show your builder or mistri.';

  @override
  String get housePackPincode => 'Pincode';

  @override
  String get housePackPlotSize => 'Plot size';

  @override
  String get housePackDate => 'Date';

  @override
  String get housePackFront => 'Outside, from the road';

  @override
  String get housePackMoreSides => 'Outside, from two more sides';

  @override
  String get housePackBackLeft => 'From the back, left';

  @override
  String get housePackRight => 'From the right';

  @override
  String get housePackInside => 'Inside, in 3D';

  @override
  String get housePackRooms => 'Rooms';

  @override
  String get housePackRoom => 'Room';

  @override
  String get housePackSize => 'Size';

  @override
  String get housePackArea => 'Area';

  @override
  String get housePackNoCost =>
      'Cost: not worked out yet. Open the Cost tab in the app to get it.';

  @override
  String housePackPage(String n, String total) {
    return 'Page $n of $total';
  }

  @override
  String get houseChoicesTitle => 'Your choices';

  @override
  String get houseChoiceAuto => 'Auto';

  @override
  String get houseChoiceBedrooms => 'Bedrooms';

  @override
  String get houseChoiceToilets => 'Toilets';

  @override
  String get houseToiletCommon => 'Common only';

  @override
  String get houseToiletOneAttached => 'One attached';

  @override
  String get houseToiletAllAttached => 'All attached';

  @override
  String get houseChoiceParking => 'Parking';

  @override
  String get houseParkingNone => 'None';

  @override
  String get houseParkingBike => 'Bike';

  @override
  String get houseParkingCar1 => '1 car';

  @override
  String get houseParkingCar2 => '2 cars';

  @override
  String get houseChoiceFacing => 'Which side is the road?';

  @override
  String get houseFacingN => 'North';

  @override
  String get houseFacingE => 'East';

  @override
  String get houseFacingS => 'South';

  @override
  String get houseFacingW => 'West';

  @override
  String get houseChoiceAlso => 'Also want';

  @override
  String get houseChoiceVastu => 'Follow Vastu';

  @override
  String get houseChangeChoices => 'Change choices';

  @override
  String get houseChoicesSheetTitle => 'Change your choices';

  @override
  String get houseChoicesSheetConfirm => 'Make new plan';

  @override
  String houseDesignOf(String n, String total) {
    return 'Design $n of $total';
  }

  @override
  String get houseNoteBedroomsShort =>
      'Fewer bedrooms than you asked for fit on this plot.';

  @override
  String houseNoteRoomDropped(String room) {
    return 'There was no room for: $room';
  }

  @override
  String get houseNoteParkingReduced =>
      'Less parking than you asked for fits on this plot.';

  @override
  String houseNoteVastu(String rule) {
    return 'Vastu could not be followed for: $rule';
  }

  @override
  String get houseVastuKitchenSe => 'kitchen in the south-east';

  @override
  String get houseVastuMasterSw => 'master bedroom in the south-west';

  @override
  String get houseVastuPoojaNe => 'pooja room in the north-east';

  @override
  String get houseVastuNoToiletNe => 'no toilet in the north-east';

  @override
  String get houseVastuStairsSw => 'stairs in the south or west';

  @override
  String get houseNoteNoPassage =>
      'The plot is too narrow for a passage: the rooms open into each other.';

  @override
  String get houseNoteUpperUnplanned =>
      'The plot is too small for stairs: the floors above are left open.';

  @override
  String get houseRoomPassage => 'Passage';

  @override
  String get houseRoomPorch => 'Porch';

  @override
  String get houseRoomDress => 'Dressing';

  @override
  String get houseRoomOpenSpace => 'Open space';

  @override
  String get houseRoomGarden => 'Garden';

  @override
  String get houseRoomTerrace => 'Terrace';

  @override
  String get housePoojaRoom => 'Pooja room';

  @override
  String get otpChange => 'Change';

  @override
  String get otpAutoFill => 'We fill it in for you when the SMS arrives';

  @override
  String get otpNotReceived => 'Didn’t get it?';

  @override
  String get signInHeadline => 'Your house plan, ready in a minute';

  @override
  String get signInPitch =>
      'Plan, 3D model and building cost for your plot. Made for Indian homes.';

  @override
  String get signInTile3d => '3D model';

  @override
  String get houseSectionPlot => '1 · Your plot';

  @override
  String get houseSectionHome => '2 · Your home';

  @override
  String get houseMoreOptions => 'More options · toilets, quality';

  @override
  String get houseFewerOptions => 'Fewer options';

  @override
  String get housePackCardTitle => 'House pack for your builder';

  @override
  String get housePackCardBody => 'Plan, 3D views and cost in one PDF';

  @override
  String get housePackCardSend => 'Send';

  @override
  String get paywallPerkPlan => 'Floor plan in your language';

  @override
  String get paywallPerk3d => '3D model to share';

  @override
  String get paywallPerkPack => 'Cost and a PDF for your builder';

  @override
  String get profileSignedInWith => 'Signed in with your mobile number';

  @override
  String get profilePremium => 'Premium';

  @override
  String profilePlansLeftLabel(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'plans left today',
      one: 'plan left today',
    );
    return '$_temp0';
  }

  @override
  String profilePlotsSavedLabel(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'plots saved',
      one: 'plot saved',
    );
    return '$_temp0';
  }

  @override
  String get profileHelp => 'Help: call or WhatsApp';

  @override
  String get profileWhatsApp => 'WhatsApp';

  @override
  String get profilePolicies => 'Terms and policies';
}
