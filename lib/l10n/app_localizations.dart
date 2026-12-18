import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_hi.dart';
import 'app_localizations_kn.dart';
import 'app_localizations_ml.dart';
import 'app_localizations_mr.dart';
import 'app_localizations_ta.dart';
import 'app_localizations_te.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('hi'),
    Locale.fromSubtags(languageCode: 'hi', scriptCode: 'Latn'),
    Locale('kn'),
    Locale('ml'),
    Locale('mr'),
    Locale('ta'),
    Locale('te'),
  ];

  /// No description provided for @continueLabel.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueLabel;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get retry;

  /// Language screen title, in the current language.
  ///
  /// In en, this message translates to:
  /// **'Choose your language'**
  String get languageTitle;

  /// Under the title: English everywhere, Hindi in the English file, so any reader finds the screen.
  ///
  /// In en, this message translates to:
  /// **'अपनी भाषा चुनें'**
  String get languageSubtitle;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @bootstrapFailed.
  ///
  /// In en, this message translates to:
  /// **'{app} couldn\'t start'**
  String bootstrapFailed(String app);

  /// No description provided for @phoneWelcome.
  ///
  /// In en, this message translates to:
  /// **'Welcome to {app}'**
  String phoneWelcome(String app);

  /// No description provided for @phoneSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Enter your mobile number to sign in or create your account.'**
  String get phoneSubtitle;

  /// No description provided for @phoneLabel.
  ///
  /// In en, this message translates to:
  /// **'Mobile number'**
  String get phoneLabel;

  /// No description provided for @phoneTestMode.
  ///
  /// In en, this message translates to:
  /// **'Test mode: no SMS is sent.'**
  String get phoneTestMode;

  /// No description provided for @sendCode.
  ///
  /// In en, this message translates to:
  /// **'Send code'**
  String get sendCode;

  /// No description provided for @phoneSmsNote.
  ///
  /// In en, this message translates to:
  /// **'We\'ll send a 6-digit code by SMS.'**
  String get phoneSmsNote;

  /// No description provided for @phoneEmpty.
  ///
  /// In en, this message translates to:
  /// **'Enter your mobile number.'**
  String get phoneEmpty;

  /// No description provided for @phoneInvalidIndia.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid 10-digit mobile number.'**
  String get phoneInvalidIndia;

  /// No description provided for @phoneInvalidOther.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid mobile number.'**
  String get phoneInvalidOther;

  /// No description provided for @countryLabel.
  ///
  /// In en, this message translates to:
  /// **'Country: {country}, +{code}'**
  String countryLabel(String country, String code);

  /// No description provided for @countryTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose your country'**
  String get countryTitle;

  /// No description provided for @countrySearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search country or code'**
  String get countrySearchHint;

  /// No description provided for @countryNoMatch.
  ///
  /// In en, this message translates to:
  /// **'No country matches \"{query}\".'**
  String countryNoMatch(String query);

  /// No description provided for @changeNumber.
  ///
  /// In en, this message translates to:
  /// **'Change number'**
  String get changeNumber;

  /// No description provided for @otpTitle.
  ///
  /// In en, this message translates to:
  /// **'Enter the code'**
  String get otpTitle;

  /// No description provided for @otpSentTo.
  ///
  /// In en, this message translates to:
  /// **'Sent by SMS to {phone}'**
  String otpSentTo(String phone);

  /// No description provided for @otpResendIn.
  ///
  /// In en, this message translates to:
  /// **'Resend code in {time}'**
  String otpResendIn(String time);

  /// No description provided for @otpResend.
  ///
  /// In en, this message translates to:
  /// **'Resend code'**
  String get otpResend;

  /// No description provided for @otpTestMode.
  ///
  /// In en, this message translates to:
  /// **'Test mode: no SMS is sent. The code is {code}.'**
  String otpTestMode(String code);

  /// No description provided for @verify.
  ///
  /// In en, this message translates to:
  /// **'Verify'**
  String get verify;

  /// No description provided for @otpFieldLabel.
  ///
  /// In en, this message translates to:
  /// **'6-digit code'**
  String get otpFieldLabel;

  /// Consent line = lead + Terms + and + Privacy + tail. Keep the spaces.
  ///
  /// In en, this message translates to:
  /// **'By continuing, you agree to our '**
  String get legalConsentLead;

  /// No description provided for @termsOfService.
  ///
  /// In en, this message translates to:
  /// **'Terms of Service'**
  String get termsOfService;

  /// No description provided for @legalAnd.
  ///
  /// In en, this message translates to:
  /// **' and '**
  String get legalAnd;

  /// No description provided for @privacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get privacyPolicy;

  /// No description provided for @legalConsentTail.
  ///
  /// In en, this message translates to:
  /// **'.'**
  String get legalConsentTail;

  /// No description provided for @refundPolicy.
  ///
  /// In en, this message translates to:
  /// **'Refund Policy'**
  String get refundPolicy;

  /// No description provided for @cancellationPolicy.
  ///
  /// In en, this message translates to:
  /// **'Cancellation Policy'**
  String get cancellationPolicy;

  /// No description provided for @logoLabel.
  ///
  /// In en, this message translates to:
  /// **'{app} logo'**
  String logoLabel(String app);

  /// Paywall title. The app's name is filled in.
  ///
  /// In en, this message translates to:
  /// **'Unlock {app}'**
  String paywallUnlock(String app);

  /// No description provided for @paywallFeaturePlan.
  ///
  /// In en, this message translates to:
  /// **'House floor plan'**
  String get paywallFeaturePlan;

  /// No description provided for @paywallFeatureCost.
  ///
  /// In en, this message translates to:
  /// **'Cost estimate'**
  String get paywallFeatureCost;

  /// No description provided for @paywallFeatureShare.
  ///
  /// In en, this message translates to:
  /// **'Save and share'**
  String get paywallFeatureShare;

  /// No description provided for @paywallFeatureCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel anytime'**
  String get paywallFeatureCancel;

  /// MONEY: the one pay button. {trial} is the amount paid today, such as ₹3.
  ///
  /// In en, this message translates to:
  /// **'Pay Now {trial}'**
  String paywallPayNow(String trial);

  /// No description provided for @paywallUpiSelect.
  ///
  /// In en, this message translates to:
  /// **'Select UPI App'**
  String get paywallUpiSelect;

  /// No description provided for @paywallUpiSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Pay with UPI AutoPay'**
  String get paywallUpiSheetTitle;

  /// Small muted label over the chosen UPI app's name in the paywall's pay row: "Paying with / PhonePe". The app name follows on its own line.
  ///
  /// In en, this message translates to:
  /// **'Paying with'**
  String get payingWith;

  /// MONEY / AutoPay: the line under the pay button that says money is taken every month, and by UPI AutoPay. Must keep the price and the period.
  ///
  /// In en, this message translates to:
  /// **'then {recurring}/month by UPI AutoPay · Cancel anytime'**
  String autoPayMonth(String recurring);

  /// MONEY / AutoPay: the line under the pay button that says money is taken every week, and by UPI AutoPay. Must keep the price and the period.
  ///
  /// In en, this message translates to:
  /// **'then {recurring}/week by UPI AutoPay · Cancel anytime'**
  String autoPayWeek(String recurring);

  /// MONEY: screen-reader label of the price.
  ///
  /// In en, this message translates to:
  /// **'{trial} today, then {recurring} a month'**
  String priceLabelMonth(String trial, String recurring);

  /// MONEY: screen-reader label of the price.
  ///
  /// In en, this message translates to:
  /// **'{trial} today, then {recurring} a week'**
  String priceLabelWeek(String trial, String recurring);

  /// No description provided for @paywallTestMode.
  ///
  /// In en, this message translates to:
  /// **'Test mode: no payment is taken.'**
  String get paywallTestMode;

  /// No description provided for @ratingLabel.
  ///
  /// In en, this message translates to:
  /// **'Rated {value} out of 5. {caption}'**
  String ratingLabel(String value, String caption);

  /// No description provided for @previewVideoLabel.
  ///
  /// In en, this message translates to:
  /// **'Preview video'**
  String get previewVideoLabel;

  /// No description provided for @payOpeningUpi.
  ///
  /// In en, this message translates to:
  /// **'Opening your UPI app'**
  String get payOpeningUpi;

  /// No description provided for @payOpeningApp.
  ///
  /// In en, this message translates to:
  /// **'Opening {app}'**
  String payOpeningApp(String app);

  /// No description provided for @payConfirming.
  ///
  /// In en, this message translates to:
  /// **'Confirming your payment'**
  String get payConfirming;

  /// No description provided for @payPreparing.
  ///
  /// In en, this message translates to:
  /// **'Getting your payment ready'**
  String get payPreparing;

  /// No description provided for @payKeepOpen.
  ///
  /// In en, this message translates to:
  /// **'This takes a few seconds. Please keep the app open.'**
  String get payKeepOpen;

  /// No description provided for @noUpiApp.
  ///
  /// In en, this message translates to:
  /// **'No UPI app was found on this phone. Install PhonePe, Google Pay, Paytm or BHIM, then come back.'**
  String get noUpiApp;

  /// No description provided for @errNetwork.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t reach the server.'**
  String get errNetwork;

  /// No description provided for @errNetworkHint.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get errNetworkHint;

  /// No description provided for @errTooMany.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts.'**
  String get errTooMany;

  /// No description provided for @errTooManyHint.
  ///
  /// In en, this message translates to:
  /// **'Wait a minute, then try again.'**
  String get errTooManyHint;

  /// No description provided for @errWrongCode.
  ///
  /// In en, this message translates to:
  /// **'That code isn\'t right, or it has expired.'**
  String get errWrongCode;

  /// No description provided for @errWrongCodeHint.
  ///
  /// In en, this message translates to:
  /// **'Check the SMS, or ask for a new code.'**
  String get errWrongCodeHint;

  /// No description provided for @errSignedOut.
  ///
  /// In en, this message translates to:
  /// **'You have been signed out. Sign in again.'**
  String get errSignedOut;

  /// No description provided for @errCountry.
  ///
  /// In en, this message translates to:
  /// **'We can\'t send codes to this country yet.'**
  String get errCountry;

  /// No description provided for @errCountryHint.
  ///
  /// In en, this message translates to:
  /// **'Use an Indian mobile number.'**
  String get errCountryHint;

  /// No description provided for @errAlreadySubscribed.
  ///
  /// In en, this message translates to:
  /// **'Your subscription is already active.'**
  String get errAlreadySubscribed;

  /// MONEY: the server refused the checkout because the plan shown is no longer the one it would charge.
  ///
  /// In en, this message translates to:
  /// **'The price has changed. Please check it and try again.'**
  String get errPlanChanged;

  /// No description provided for @errServer.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong on our side. Try again.'**
  String get errServer;

  /// No description provided for @errCodeHint.
  ///
  /// In en, this message translates to:
  /// **'Error code: {code}'**
  String errCodeHint(String code);

  /// No description provided for @errUpiUnavailable.
  ///
  /// In en, this message translates to:
  /// **'That UPI app couldn\'t be opened.'**
  String get errUpiUnavailable;

  /// No description provided for @errUpiUnavailableHint.
  ///
  /// In en, this message translates to:
  /// **'Choose another UPI app.'**
  String get errUpiUnavailableHint;

  /// No description provided for @errDeclined.
  ///
  /// In en, this message translates to:
  /// **'The payment didn\'t go through.'**
  String get errDeclined;

  /// MONEY
  ///
  /// In en, this message translates to:
  /// **'Nothing was charged. Try again, or use another UPI app.'**
  String get errDeclinedHint;

  /// No description provided for @errPending.
  ///
  /// In en, this message translates to:
  /// **'We\'re still confirming your payment.'**
  String get errPending;

  /// No description provided for @errPendingHint.
  ///
  /// In en, this message translates to:
  /// **'This can take a minute. If the payment went through, you will be let in on your own.'**
  String get errPendingHint;

  /// MONEY
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again. Nothing was charged.'**
  String get errSlowNetworkHint;

  /// No description provided for @errUnsupported.
  ///
  /// In en, this message translates to:
  /// **'Payments are not available on this device.'**
  String get errUnsupported;

  /// No description provided for @errGeneric.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong.'**
  String get errGeneric;

  /// No description provided for @profileTitle.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profileTitle;

  /// No description provided for @account.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get account;

  /// No description provided for @aboutApp.
  ///
  /// In en, this message translates to:
  /// **'About {app}'**
  String aboutApp(String app);

  /// No description provided for @aboutSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Contact us, terms and policies'**
  String get aboutSubtitle;

  /// No description provided for @logOut.
  ///
  /// In en, this message translates to:
  /// **'Log out'**
  String get logOut;

  /// No description provided for @logOutTitle.
  ///
  /// In en, this message translates to:
  /// **'Log out?'**
  String get logOutTitle;

  /// No description provided for @logOutBody.
  ///
  /// In en, this message translates to:
  /// **'Your plans and costs are saved with your number and will be here when you sign back in.'**
  String get logOutBody;

  /// No description provided for @signedIn.
  ///
  /// In en, this message translates to:
  /// **'Signed in'**
  String get signedIn;

  /// No description provided for @callUs.
  ///
  /// In en, this message translates to:
  /// **'Call us'**
  String get callUs;

  /// No description provided for @emailUs.
  ///
  /// In en, this message translates to:
  /// **'Email us'**
  String get emailUs;

  /// No description provided for @appVersion.
  ///
  /// In en, this message translates to:
  /// **'Version {version} ({build})'**
  String appVersion(String version, String build);

  /// No description provided for @houseTabHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get houseTabHome;

  /// No description provided for @houseTabHistory.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get houseTabHistory;

  /// No description provided for @houseHomeTitle.
  ///
  /// In en, this message translates to:
  /// **'House plan'**
  String get houseHomeTitle;

  /// No description provided for @houseHomeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Fill in your plot to get a plan and what it will cost'**
  String get houseHomeSubtitle;

  /// No description provided for @houseSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get houseSettings;

  /// Plans left today; one plan reads as one.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 plan left today} other{{n} plans left today}}'**
  String housePlansLeft(int n);

  /// No description provided for @houseNoPlansLeft.
  ///
  /// In en, this message translates to:
  /// **'Today\'s limit reached'**
  String get houseNoPlansLeft;

  /// No description provided for @houseFieldPincode.
  ///
  /// In en, this message translates to:
  /// **'Where you are building (pincode)'**
  String get houseFieldPincode;

  /// No description provided for @houseFieldWidth.
  ///
  /// In en, this message translates to:
  /// **'Width at the front'**
  String get houseFieldWidth;

  /// No description provided for @houseFieldWidthHint.
  ///
  /// In en, this message translates to:
  /// **'Along the road'**
  String get houseFieldWidthHint;

  /// No description provided for @houseFieldLength.
  ///
  /// In en, this message translates to:
  /// **'Depth of the plot'**
  String get houseFieldLength;

  /// No description provided for @houseFieldLengthHint.
  ///
  /// In en, this message translates to:
  /// **'From the road to the back'**
  String get houseFieldLengthHint;

  /// No description provided for @houseFeet.
  ///
  /// In en, this message translates to:
  /// **'ft'**
  String get houseFeet;

  /// No description provided for @houseFieldFloors.
  ///
  /// In en, this message translates to:
  /// **'How many floors'**
  String get houseFieldFloors;

  /// No description provided for @houseFieldQuality.
  ///
  /// In en, this message translates to:
  /// **'Build quality'**
  String get houseFieldQuality;

  /// No description provided for @houseQualityBasic.
  ///
  /// In en, this message translates to:
  /// **'Basic'**
  String get houseQualityBasic;

  /// No description provided for @houseQualityStandard.
  ///
  /// In en, this message translates to:
  /// **'Standard'**
  String get houseQualityStandard;

  /// No description provided for @houseQualityPremium.
  ///
  /// In en, this message translates to:
  /// **'Premium'**
  String get houseQualityPremium;

  /// No description provided for @houseFieldScope.
  ///
  /// In en, this message translates to:
  /// **'What you are building'**
  String get houseFieldScope;

  /// No description provided for @houseScopeFull.
  ///
  /// In en, this message translates to:
  /// **'Whole house'**
  String get houseScopeFull;

  /// No description provided for @houseScopeStructure.
  ///
  /// In en, this message translates to:
  /// **'Structure only'**
  String get houseScopeStructure;

  /// No description provided for @houseScopeFinishing.
  ///
  /// In en, this message translates to:
  /// **'Finishing only'**
  String get houseScopeFinishing;

  /// No description provided for @houseMakeNaksha.
  ///
  /// In en, this message translates to:
  /// **'Make the house plan'**
  String get houseMakeNaksha;

  /// No description provided for @houseGetKharcha.
  ///
  /// In en, this message translates to:
  /// **'Get the building cost'**
  String get houseGetKharcha;

  /// No description provided for @housePincodeError.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid 6-digit pincode'**
  String get housePincodeError;

  /// No description provided for @houseSideError.
  ///
  /// In en, this message translates to:
  /// **'Enter a whole number from 10 to 200'**
  String get houseSideError;

  /// No description provided for @houseMakingNakshaTitle.
  ///
  /// In en, this message translates to:
  /// **'Your house plan is being made…'**
  String get houseMakingNakshaTitle;

  /// No description provided for @houseMakingNakshaStep1.
  ///
  /// In en, this message translates to:
  /// **'Reading the size of the plot'**
  String get houseMakingNakshaStep1;

  /// No description provided for @houseMakingNakshaStep2.
  ///
  /// In en, this message translates to:
  /// **'Choosing the rooms'**
  String get houseMakingNakshaStep2;

  /// No description provided for @houseMakingNakshaStep3.
  ///
  /// In en, this message translates to:
  /// **'Fitting the rooms to the plot'**
  String get houseMakingNakshaStep3;

  /// No description provided for @houseMakingNakshaStep4.
  ///
  /// In en, this message translates to:
  /// **'Placing the doors'**
  String get houseMakingNakshaStep4;

  /// No description provided for @houseMakingKharchaTitle.
  ///
  /// In en, this message translates to:
  /// **'Working out the cost…'**
  String get houseMakingKharchaTitle;

  /// No description provided for @houseMakingKharchaStep1.
  ///
  /// In en, this message translates to:
  /// **'Working out the built-up area'**
  String get houseMakingKharchaStep1;

  /// No description provided for @houseMakingKharchaStep2.
  ///
  /// In en, this message translates to:
  /// **'Applying the rate'**
  String get houseMakingKharchaStep2;

  /// No description provided for @houseMakingKharchaStep3.
  ///
  /// In en, this message translates to:
  /// **'Splitting the cost into heads'**
  String get houseMakingKharchaStep3;

  /// No description provided for @houseMakingNote.
  ///
  /// In en, this message translates to:
  /// **'This can take about a minute. Please keep the screen open.'**
  String get houseMakingNote;

  /// No description provided for @houseNaksha.
  ///
  /// In en, this message translates to:
  /// **'Plan'**
  String get houseNaksha;

  /// No description provided for @houseKharcha.
  ///
  /// In en, this message translates to:
  /// **'Cost'**
  String get houseKharcha;

  /// No description provided for @houseFloor0.
  ///
  /// In en, this message translates to:
  /// **'Ground floor'**
  String get houseFloor0;

  /// No description provided for @houseFloor1.
  ///
  /// In en, this message translates to:
  /// **'First floor'**
  String get houseFloor1;

  /// No description provided for @houseFloor2.
  ///
  /// In en, this message translates to:
  /// **'Second floor'**
  String get houseFloor2;

  /// No description provided for @houseFloor3.
  ///
  /// In en, this message translates to:
  /// **'Third floor'**
  String get houseFloor3;

  /// No description provided for @houseFloorAbove.
  ///
  /// In en, this message translates to:
  /// **'Floor {n}'**
  String houseFloorAbove(String n);

  /// No description provided for @houseRoad.
  ///
  /// In en, this message translates to:
  /// **'ROAD'**
  String get houseRoad;

  /// No description provided for @houseChange.
  ///
  /// In en, this message translates to:
  /// **'Another design'**
  String get houseChange;

  /// No description provided for @houseUsesOnePlan.
  ///
  /// In en, this message translates to:
  /// **'Uses 1 of today\'s plans'**
  String get houseUsesOnePlan;

  /// No description provided for @houseGetKharchaForThis.
  ///
  /// In en, this message translates to:
  /// **'Get the cost of building this'**
  String get houseGetKharchaForThis;

  /// No description provided for @houseMakeNakshaForThis.
  ///
  /// In en, this message translates to:
  /// **'Make the plan for this'**
  String get houseMakeNakshaForThis;

  /// No description provided for @houseViewNaksha.
  ///
  /// In en, this message translates to:
  /// **'View plan'**
  String get houseViewNaksha;

  /// No description provided for @houseViewKharcha.
  ///
  /// In en, this message translates to:
  /// **'View cost'**
  String get houseViewKharcha;

  /// No description provided for @houseShare.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get houseShare;

  /// No description provided for @houseShareCaption.
  ///
  /// In en, this message translates to:
  /// **'Made with {app}'**
  String houseShareCaption(String app);

  /// No description provided for @houseNoNakshaYet.
  ///
  /// In en, this message translates to:
  /// **'The plan for this plot has not been made yet'**
  String get houseNoNakshaYet;

  /// No description provided for @houseNoKharchaYet.
  ///
  /// In en, this message translates to:
  /// **'The cost for this plot has not been worked out yet'**
  String get houseNoKharchaYet;

  /// No description provided for @houseNakshaInProgress.
  ///
  /// In en, this message translates to:
  /// **'In progress…'**
  String get houseNakshaInProgress;

  /// No description provided for @houseNakshaFailed.
  ///
  /// In en, this message translates to:
  /// **'The plan could not be made. Please try again.'**
  String get houseNakshaFailed;

  /// Required under every plan (AGENT_CONTEXT rule 32): a first sketch, to be checked by an engineer or architect.
  ///
  /// In en, this message translates to:
  /// **'This is a first sketch, to get ideas from. Have an engineer or architect check it before you build.'**
  String get houseConceptNote;

  /// No description provided for @houseEstimate.
  ///
  /// In en, this message translates to:
  /// **'Estimated cost'**
  String get houseEstimate;

  /// No description provided for @houseEstimateRange.
  ///
  /// In en, this message translates to:
  /// **'Between {low} and {high}'**
  String houseEstimateRange(String low, String high);

  /// MONEY. Required under every cost (rule 32): an estimate, not a quotation.
  ///
  /// In en, this message translates to:
  /// **'This is an estimate, not a quotation. The real cost depends on the place, material prices and your contractor.'**
  String get houseEstimateNote;

  /// No description provided for @houseStatArea.
  ///
  /// In en, this message translates to:
  /// **'Built-up area'**
  String get houseStatArea;

  /// No description provided for @houseStatRate.
  ///
  /// In en, this message translates to:
  /// **'Rate'**
  String get houseStatRate;

  /// No description provided for @houseStatFloors.
  ///
  /// In en, this message translates to:
  /// **'Floors'**
  String get houseStatFloors;

  /// No description provided for @houseBreakdown.
  ///
  /// In en, this message translates to:
  /// **'Where the money goes'**
  String get houseBreakdown;

  /// No description provided for @houseSqft.
  ///
  /// In en, this message translates to:
  /// **'sq ft'**
  String get houseSqft;

  /// No description provided for @housePerSqft.
  ///
  /// In en, this message translates to:
  /// **'per sq ft'**
  String get housePerSqft;

  /// No description provided for @houseLakh.
  ///
  /// In en, this message translates to:
  /// **'lakh'**
  String get houseLakh;

  /// No description provided for @houseCrore.
  ///
  /// In en, this message translates to:
  /// **'crore'**
  String get houseCrore;

  /// No description provided for @houseThousand.
  ///
  /// In en, this message translates to:
  /// **'thousand'**
  String get houseThousand;

  /// No description provided for @houseCostCement.
  ///
  /// In en, this message translates to:
  /// **'Cement'**
  String get houseCostCement;

  /// No description provided for @houseCostSteel.
  ///
  /// In en, this message translates to:
  /// **'Steel'**
  String get houseCostSteel;

  /// No description provided for @houseCostSand.
  ///
  /// In en, this message translates to:
  /// **'Sand and aggregate'**
  String get houseCostSand;

  /// No description provided for @houseCostBricks.
  ///
  /// In en, this message translates to:
  /// **'Bricks / blocks'**
  String get houseCostBricks;

  /// No description provided for @houseCostLabour.
  ///
  /// In en, this message translates to:
  /// **'Labour'**
  String get houseCostLabour;

  /// No description provided for @houseCostFlooring.
  ///
  /// In en, this message translates to:
  /// **'Flooring and tiles'**
  String get houseCostFlooring;

  /// No description provided for @houseCostDoorsWindows.
  ///
  /// In en, this message translates to:
  /// **'Doors and windows'**
  String get houseCostDoorsWindows;

  /// No description provided for @houseCostElectrical.
  ///
  /// In en, this message translates to:
  /// **'Electrical'**
  String get houseCostElectrical;

  /// No description provided for @houseCostPlumbing.
  ///
  /// In en, this message translates to:
  /// **'Plumbing and sanitary'**
  String get houseCostPlumbing;

  /// No description provided for @houseCostPaint.
  ///
  /// In en, this message translates to:
  /// **'Putty and paint'**
  String get houseCostPaint;

  /// No description provided for @houseRoomLiving.
  ///
  /// In en, this message translates to:
  /// **'Living'**
  String get houseRoomLiving;

  /// No description provided for @houseRoomDining.
  ///
  /// In en, this message translates to:
  /// **'Dining'**
  String get houseRoomDining;

  /// No description provided for @houseRoomKitchen.
  ///
  /// In en, this message translates to:
  /// **'Kitchen'**
  String get houseRoomKitchen;

  /// No description provided for @houseRoomBedroom.
  ///
  /// In en, this message translates to:
  /// **'Bedroom'**
  String get houseRoomBedroom;

  /// No description provided for @houseRoomMasterBedroom.
  ///
  /// In en, this message translates to:
  /// **'Master bedroom'**
  String get houseRoomMasterBedroom;

  /// No description provided for @houseRoomToilet.
  ///
  /// In en, this message translates to:
  /// **'Toilet'**
  String get houseRoomToilet;

  /// No description provided for @houseRoomPooja.
  ///
  /// In en, this message translates to:
  /// **'Pooja'**
  String get houseRoomPooja;

  /// No description provided for @houseRoomParking.
  ///
  /// In en, this message translates to:
  /// **'Parking'**
  String get houseRoomParking;

  /// No description provided for @houseRoomStore.
  ///
  /// In en, this message translates to:
  /// **'Store'**
  String get houseRoomStore;

  /// No description provided for @houseRoomUtility.
  ///
  /// In en, this message translates to:
  /// **'Utility'**
  String get houseRoomUtility;

  /// No description provided for @houseRoomBalcony.
  ///
  /// In en, this message translates to:
  /// **'Balcony'**
  String get houseRoomBalcony;

  /// No description provided for @houseRoomStudy.
  ///
  /// In en, this message translates to:
  /// **'Study'**
  String get houseRoomStudy;

  /// No description provided for @houseRoomLounge.
  ///
  /// In en, this message translates to:
  /// **'Lounge'**
  String get houseRoomLounge;

  /// No description provided for @houseRoomShop.
  ///
  /// In en, this message translates to:
  /// **'Shop'**
  String get houseRoomShop;

  /// No description provided for @houseRoomStairs.
  ///
  /// In en, this message translates to:
  /// **'Stairs'**
  String get houseRoomStairs;

  /// No description provided for @houseRoomOther.
  ///
  /// In en, this message translates to:
  /// **'Room'**
  String get houseRoomOther;

  /// No description provided for @houseHistoryTitle.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get houseHistoryTitle;

  /// No description provided for @houseHistorySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Your saved plans and costs'**
  String get houseHistorySubtitle;

  /// No description provided for @houseHistoryEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing here yet'**
  String get houseHistoryEmptyTitle;

  /// No description provided for @houseHistoryEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Plans and costs you make will be saved here.'**
  String get houseHistoryEmptyBody;

  /// No description provided for @houseHistoryError.
  ///
  /// In en, this message translates to:
  /// **'Your history could not be opened'**
  String get houseHistoryError;

  /// No description provided for @houseToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get houseToday;

  /// No description provided for @houseErrorDailyLimit.
  ///
  /// In en, this message translates to:
  /// **'You have reached today\'s limit. Come back tomorrow.'**
  String get houseErrorDailyLimit;

  /// No description provided for @houseErrorChangesUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Changing a design is not available right now.'**
  String get houseErrorChangesUnavailable;

  /// No description provided for @houseErrorChangesFailed.
  ///
  /// In en, this message translates to:
  /// **'The change could not be made just now. Your plan was given back; try again in a little while.'**
  String get houseErrorChangesFailed;

  /// No description provided for @houseErrorChangesNotApplied.
  ///
  /// In en, this message translates to:
  /// **'That change could not be made to the plan. Say plainly which rooms to change and try again.'**
  String get houseErrorChangesNotApplied;

  /// No description provided for @houseErrorFailed.
  ///
  /// In en, this message translates to:
  /// **'It could not be made right now. Please try again.'**
  String get houseErrorFailed;

  /// No description provided for @houseErrorNetwork.
  ///
  /// In en, this message translates to:
  /// **'No internet. Check your connection and try again.'**
  String get houseErrorNetwork;

  /// No description provided for @houseErrorSignedOut.
  ///
  /// In en, this message translates to:
  /// **'You have been signed out. Sign in again.'**
  String get houseErrorSignedOut;

  /// No description provided for @houseErrorSubscriptionRequired.
  ///
  /// In en, this message translates to:
  /// **'You need a subscription to make plans and costs.'**
  String get houseErrorSubscriptionRequired;

  /// The third tab on a plot, beside Plan and Cost: the 3D model of the house.
  ///
  /// In en, this message translates to:
  /// **'3D'**
  String get house3dTab;

  /// 3D view switch: the 'dollhouse' view, no roof, rooms named on their floors.
  ///
  /// In en, this message translates to:
  /// **'Inside'**
  String get house3dInside;

  /// 3D view switch: the house from outside, with its roof and parapet.
  ///
  /// In en, this message translates to:
  /// **'Outside'**
  String get house3dOutside;

  /// 3D floor switch, after G, G+1...: every floor at once.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get house3dAllFloors;

  /// One line under the 3D model: how to turn and zoom it.
  ///
  /// In en, this message translates to:
  /// **'Drag to turn · pinch to zoom'**
  String get house3dHint;

  /// Read out by a screen reader for the 3D drawing.
  ///
  /// In en, this message translates to:
  /// **'3D model of the house'**
  String get house3dLabel;

  /// Button on a plot's Plan tab: makes one PDF of the house (3D views, each floor's plan and rooms, the cost) on the phone and opens the share sheet.
  ///
  /// In en, this message translates to:
  /// **'Share house pack (PDF)'**
  String get housePackButton;

  /// Shown with a spinner while the PDF is made (a few seconds).
  ///
  /// In en, this message translates to:
  /// **'Making your house pack…'**
  String get housePackMaking;

  /// The PDF could not be made or shared.
  ///
  /// In en, this message translates to:
  /// **'The house pack could not be made. Please try again.'**
  String get housePackFailed;

  /// Heading on the PDF's cover page.
  ///
  /// In en, this message translates to:
  /// **'House pack'**
  String get housePackTitle;

  /// Under the heading on the PDF's cover: what is inside and who it is for (builder, mistri = mason).
  ///
  /// In en, this message translates to:
  /// **'Plan, 3D views and cost of your house, to show your builder or mistri.'**
  String get housePackSubtitle;

  /// Cover detail label: the plot's pincode.
  ///
  /// In en, this message translates to:
  /// **'Pincode'**
  String get housePackPincode;

  /// Cover detail label: width × length in feet.
  ///
  /// In en, this message translates to:
  /// **'Plot size'**
  String get housePackPlotSize;

  /// Cover detail label: the day the PDF was made.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get housePackDate;

  /// Caption of the large 3D picture on the cover: the house from outside, seen from the road.
  ///
  /// In en, this message translates to:
  /// **'Outside, from the road'**
  String get housePackFront;

  /// Heading of page 2: the house from outside from two other sides.
  ///
  /// In en, this message translates to:
  /// **'Outside, from two more sides'**
  String get housePackMoreSides;

  /// Caption: the house seen from behind, on the left.
  ///
  /// In en, this message translates to:
  /// **'From the back, left'**
  String get housePackBackLeft;

  /// Caption: the house seen from its right side.
  ///
  /// In en, this message translates to:
  /// **'From the right'**
  String get housePackRight;

  /// Caption of the 3D 'dollhouse' view of one floor (no roof, rooms named).
  ///
  /// In en, this message translates to:
  /// **'Inside, in 3D'**
  String get housePackInside;

  /// Heading of a floor's room table.
  ///
  /// In en, this message translates to:
  /// **'Rooms'**
  String get housePackRooms;

  /// Room table column: the room's name.
  ///
  /// In en, this message translates to:
  /// **'Room'**
  String get housePackRoom;

  /// Room table column: width × depth in feet.
  ///
  /// In en, this message translates to:
  /// **'Size'**
  String get housePackSize;

  /// Room table column: area in square feet.
  ///
  /// In en, this message translates to:
  /// **'Area'**
  String get housePackArea;

  /// On the cover when the plot has no cost estimate yet (the PDF then has no cost page).
  ///
  /// In en, this message translates to:
  /// **'Cost: not worked out yet. Open the Cost tab in the app to get it.'**
  String get housePackNoCost;

  /// Footer of every PDF page.
  ///
  /// In en, this message translates to:
  /// **'Page {n} of {total}'**
  String housePackPage(String n, String total);

  /// No description provided for @houseChoicesTitle.
  ///
  /// In en, this message translates to:
  /// **'Your choices'**
  String get houseChoicesTitle;

  /// No description provided for @houseChoiceAuto.
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get houseChoiceAuto;

  /// No description provided for @houseChoiceBedrooms.
  ///
  /// In en, this message translates to:
  /// **'Bedrooms'**
  String get houseChoiceBedrooms;

  /// No description provided for @houseChoiceToilets.
  ///
  /// In en, this message translates to:
  /// **'Toilets'**
  String get houseChoiceToilets;

  /// No description provided for @houseToiletCommon.
  ///
  /// In en, this message translates to:
  /// **'Common only'**
  String get houseToiletCommon;

  /// No description provided for @houseToiletOneAttached.
  ///
  /// In en, this message translates to:
  /// **'One attached'**
  String get houseToiletOneAttached;

  /// No description provided for @houseToiletAllAttached.
  ///
  /// In en, this message translates to:
  /// **'All attached'**
  String get houseToiletAllAttached;

  /// No description provided for @houseChoiceParking.
  ///
  /// In en, this message translates to:
  /// **'Parking'**
  String get houseChoiceParking;

  /// No description provided for @houseParkingNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get houseParkingNone;

  /// No description provided for @houseParkingBike.
  ///
  /// In en, this message translates to:
  /// **'Bike'**
  String get houseParkingBike;

  /// No description provided for @houseParkingCar1.
  ///
  /// In en, this message translates to:
  /// **'1 car'**
  String get houseParkingCar1;

  /// No description provided for @houseParkingCar2.
  ///
  /// In en, this message translates to:
  /// **'2 cars'**
  String get houseParkingCar2;

  /// No description provided for @houseChoiceFacing.
  ///
  /// In en, this message translates to:
  /// **'Which side is the road?'**
  String get houseChoiceFacing;

  /// No description provided for @houseFacingN.
  ///
  /// In en, this message translates to:
  /// **'North'**
  String get houseFacingN;

  /// No description provided for @houseFacingE.
  ///
  /// In en, this message translates to:
  /// **'East'**
  String get houseFacingE;

  /// No description provided for @houseFacingS.
  ///
  /// In en, this message translates to:
  /// **'South'**
  String get houseFacingS;

  /// No description provided for @houseFacingW.
  ///
  /// In en, this message translates to:
  /// **'West'**
  String get houseFacingW;

  /// No description provided for @houseChoiceAlso.
  ///
  /// In en, this message translates to:
  /// **'Also want'**
  String get houseChoiceAlso;

  /// No description provided for @houseChoiceVastu.
  ///
  /// In en, this message translates to:
  /// **'Follow Vastu'**
  String get houseChoiceVastu;

  /// No description provided for @houseChangeChoices.
  ///
  /// In en, this message translates to:
  /// **'Change choices'**
  String get houseChangeChoices;

  /// No description provided for @houseChoicesSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Change your choices'**
  String get houseChoicesSheetTitle;

  /// No description provided for @houseChoicesSheetConfirm.
  ///
  /// In en, this message translates to:
  /// **'Make new plan'**
  String get houseChoicesSheetConfirm;

  /// Which design of the same choices is shown.
  ///
  /// In en, this message translates to:
  /// **'Design {n} of {total}'**
  String houseDesignOf(String n, String total);

  /// No description provided for @houseNoteBedroomsShort.
  ///
  /// In en, this message translates to:
  /// **'Fewer bedrooms than you asked for fit on this plot.'**
  String get houseNoteBedroomsShort;

  /// A room asked for that did not fit.
  ///
  /// In en, this message translates to:
  /// **'There was no room for: {room}'**
  String houseNoteRoomDropped(String room);

  /// No description provided for @houseNoteParkingReduced.
  ///
  /// In en, this message translates to:
  /// **'Less parking than you asked for fits on this plot.'**
  String get houseNoteParkingReduced;

  /// A Vastu rule the plan could not meet.
  ///
  /// In en, this message translates to:
  /// **'Vastu could not be followed for: {rule}'**
  String houseNoteVastu(String rule);

  /// No description provided for @houseVastuKitchenSe.
  ///
  /// In en, this message translates to:
  /// **'kitchen in the south-east'**
  String get houseVastuKitchenSe;

  /// No description provided for @houseVastuMasterSw.
  ///
  /// In en, this message translates to:
  /// **'master bedroom in the south-west'**
  String get houseVastuMasterSw;

  /// No description provided for @houseVastuPoojaNe.
  ///
  /// In en, this message translates to:
  /// **'pooja room in the north-east'**
  String get houseVastuPoojaNe;

  /// No description provided for @houseVastuNoToiletNe.
  ///
  /// In en, this message translates to:
  /// **'no toilet in the north-east'**
  String get houseVastuNoToiletNe;

  /// No description provided for @houseVastuStairsSw.
  ///
  /// In en, this message translates to:
  /// **'stairs in the south or west'**
  String get houseVastuStairsSw;

  /// No description provided for @houseNoteNoPassage.
  ///
  /// In en, this message translates to:
  /// **'The plot is too narrow for a passage: the rooms open into each other.'**
  String get houseNoteNoPassage;

  /// No description provided for @houseNoteUpperUnplanned.
  ///
  /// In en, this message translates to:
  /// **'The plot is too small for stairs: the floors above are left open.'**
  String get houseNoteUpperUnplanned;

  /// No description provided for @houseRoomPassage.
  ///
  /// In en, this message translates to:
  /// **'Passage'**
  String get houseRoomPassage;

  /// No description provided for @houseRoomPorch.
  ///
  /// In en, this message translates to:
  /// **'Porch'**
  String get houseRoomPorch;

  /// No description provided for @houseRoomDress.
  ///
  /// In en, this message translates to:
  /// **'Dressing'**
  String get houseRoomDress;

  /// No description provided for @houseRoomOpenSpace.
  ///
  /// In en, this message translates to:
  /// **'Open space'**
  String get houseRoomOpenSpace;

  /// No description provided for @houseRoomGarden.
  ///
  /// In en, this message translates to:
  /// **'Garden'**
  String get houseRoomGarden;

  /// No description provided for @houseRoomTerrace.
  ///
  /// In en, this message translates to:
  /// **'Terrace'**
  String get houseRoomTerrace;

  /// No description provided for @housePoojaRoom.
  ///
  /// In en, this message translates to:
  /// **'Pooja room'**
  String get housePoojaRoom;

  /// No description provided for @otpChange.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get otpChange;

  /// No description provided for @otpAutoFill.
  ///
  /// In en, this message translates to:
  /// **'We fill it in for you when the SMS arrives'**
  String get otpAutoFill;

  /// No description provided for @otpNotReceived.
  ///
  /// In en, this message translates to:
  /// **'Didn’t get it?'**
  String get otpNotReceived;

  /// No description provided for @signInHeadline.
  ///
  /// In en, this message translates to:
  /// **'Your house plan, ready in a minute'**
  String get signInHeadline;

  /// No description provided for @signInPitch.
  ///
  /// In en, this message translates to:
  /// **'Plan, 3D model and building cost for your plot. Made for Indian homes.'**
  String get signInPitch;

  /// No description provided for @signInTile3d.
  ///
  /// In en, this message translates to:
  /// **'3D model'**
  String get signInTile3d;

  /// No description provided for @houseSectionPlot.
  ///
  /// In en, this message translates to:
  /// **'1 · Your plot'**
  String get houseSectionPlot;

  /// No description provided for @houseSectionHome.
  ///
  /// In en, this message translates to:
  /// **'2 · Your home'**
  String get houseSectionHome;

  /// No description provided for @houseMoreOptions.
  ///
  /// In en, this message translates to:
  /// **'More options · toilets, quality'**
  String get houseMoreOptions;

  /// No description provided for @houseFewerOptions.
  ///
  /// In en, this message translates to:
  /// **'Fewer options'**
  String get houseFewerOptions;

  /// No description provided for @housePackCardTitle.
  ///
  /// In en, this message translates to:
  /// **'House pack for your builder'**
  String get housePackCardTitle;

  /// No description provided for @housePackCardBody.
  ///
  /// In en, this message translates to:
  /// **'Plan, 3D views and cost in one PDF'**
  String get housePackCardBody;

  /// No description provided for @housePackCardSend.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get housePackCardSend;

  /// No description provided for @paywallPerkPlan.
  ///
  /// In en, this message translates to:
  /// **'Floor plan in your language'**
  String get paywallPerkPlan;

  /// No description provided for @paywallPerk3d.
  ///
  /// In en, this message translates to:
  /// **'3D model to share'**
  String get paywallPerk3d;

  /// No description provided for @paywallPerkPack.
  ///
  /// In en, this message translates to:
  /// **'Cost and a PDF for your builder'**
  String get paywallPerkPack;

  /// No description provided for @profileSignedInWith.
  ///
  /// In en, this message translates to:
  /// **'Signed in with your mobile number'**
  String get profileSignedInWith;

  /// No description provided for @profilePremium.
  ///
  /// In en, this message translates to:
  /// **'Premium'**
  String get profilePremium;

  /// Under the number of plans left today, on a Settings tile.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{plan left today} other{plans left today}}'**
  String profilePlansLeftLabel(int n);

  /// Under the number of plots saved, on a Settings tile.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{plot saved} other{plots saved}}'**
  String profilePlotsSavedLabel(int n);

  /// No description provided for @profileHelp.
  ///
  /// In en, this message translates to:
  /// **'Help: call or WhatsApp'**
  String get profileHelp;

  /// No description provided for @profileWhatsApp.
  ///
  /// In en, this message translates to:
  /// **'WhatsApp'**
  String get profileWhatsApp;

  /// No description provided for @profilePolicies.
  ///
  /// In en, this message translates to:
  /// **'Terms and policies'**
  String get profilePolicies;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>[
    'en',
    'hi',
    'kn',
    'ml',
    'mr',
    'ta',
    'te',
  ].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when language+script codes are specified.
  switch (locale.languageCode) {
    case 'hi':
      {
        switch (locale.scriptCode) {
          case 'Latn':
            return AppLocalizationsHiLatn();
        }
        break;
      }
  }

  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'hi':
      return AppLocalizationsHi();
    case 'kn':
      return AppLocalizationsKn();
    case 'ml':
      return AppLocalizationsMl();
    case 'mr':
      return AppLocalizationsMr();
    case 'ta':
      return AppLocalizationsTa();
    case 'te':
      return AppLocalizationsTe();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
