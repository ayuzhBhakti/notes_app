/// The app's own name, as on the launcher: Settings and the house pack are
/// about this build, not the backend's branding of the sign-in screens.
const String kAboutAppName = 'Ghar AI';

/// Made by tool/app_icon/make_icons.sh from the same artwork as the launcher icon.
const String kAboutLogoAsset = 'assets/brand/ghar_ai_logo.png';

/// Support contact, shown in Settings (2026-12-17 redesign; it was the About
/// sheet's). WhatsApp uses the same number.
const String kSupportPhoneLabel = '+91 74835 33385';
const String kSupportPhoneDial = '+917483533385';
const String kSupportEmail = 'contact@spacewiretech.com';
final Uri kSupportCallUri = Uri(scheme: 'tel', path: kSupportPhoneDial);
final Uri kSupportWhatsAppUri =
    Uri.parse('https://wa.me/${kSupportPhoneDial.substring(1)}');
final Uri kSupportEmailUri = Uri(scheme: 'mailto', path: kSupportEmail);
