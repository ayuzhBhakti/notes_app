import 'country.dart';

/// The sign-in given to store reviewers (Play Console, "App access"), who
/// cannot receive an SMS on an Indian number or pay by UPI.
///
/// Since our own login (2026-12-14) the server signs it in like any number,
/// with a real session: it is on the private `app_config` rows
/// `phone_login_test_phones` and `phone_login_test_otps`, so no SMS is sent
/// and its code is fixed. The device only decides where it lands: past the
/// paywall, onto the same home screen everyone gets.
const String kReviewPhone = '9931133385';

/// [phone] is the national number as the mobile-number screen hands it over.
bool isReviewAccount(Country country, String phone) =>
    country.dialCode == kIndia.dialCode && phone == kReviewPhone;
