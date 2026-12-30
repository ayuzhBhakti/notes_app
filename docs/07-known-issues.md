# Known issues

Found during the code analysis on 2026-10-01. Everything in "Suspected bugs" comes from reading the code and has **not** been reproduced on a device. Confirm each one before fixing it.

When an item is fixed, delete it here and record the fix in [ai/TASK_LOG.md](ai/TASK_LOG.md).

## Suspected bugs

Everything here comes from reading the code. Confirm each one before fixing it.

### 1. One launch showed a black screen for over a minute

On 2026-10-01, the first launch after a fresh install, with the phone's lock screen just dismissed, stayed black for at least 80 seconds. The Dart VM had started but Firebase initialisation never logged. Six later launches on the same device were normal, so it has not been reproduced and the cause is unknown.

(Bugs 2 and 3 in earlier versions of this file were in the notes editor and list, which were removed on 2026-12-14.)

## App id change

| Item | Detail |
|------|--------|
| Firebase Android app | Registered as `com.spacewire.notes` only. Matters only if Firebase comes back for notes. |
| Firebase iOS app | Registered as `com.spacewire.notes`; the Xcode bundle id is now `com.spacewire.evos`. Matters only once iOS is built. |
| Cashfree app whitelisting | If Cashfree's production UPI intent needs the app's package whitelisted, it must be `com.spacewire.evos`. Unchecked. |

## Sign-in, paywall and home screen (changed 2026-12-14)

- **A failed ₹499 charge cuts off the paid ₹1 day (found 2026-12-30).** Fixed the same night: `cashfree-webhook` v12 is live and the 299 users locked out were restored.

The 2026-12-14 backend was pushed and deployed on 2026-12-14: both migrations, `phone-login` v1 (v2 the same day), `house-generate` v1, `create-cashfree-subscription` v4, `verify-cashfree-subscription` v3. The login is switched on for everyone. The app with this code has not been released; it passed the review-account flow on the test phone against the live backend (sign-in, plan, cost, restart, log out). No real SMS to an ordinary number has been seen yet. No real AI call has been made (no key set); since 2026-12-15 it goes through OpenRouter (`house-generate` v6, deployed).

| Item | Detail |
|------|--------|
| 2026-12-14 backend is live, two things unseen | Both migrations are pushed and the four functions deployed (2026-12-14), checked from outside: each refuses a call with no or a forged token. `PHONE_LOGIN_JWT_SECRET` was set on 2026-12-14 and the login checked end to end with the review number (the Data API and the gateway both accept its tokens). The phone run with the review number passed and `phone_login_enabled` is `true`. **Not seen: a real SMS reaching an ordinary number.** **Not checked: a real signed-in user of an app version already installed starting a payment through the redeployed `create-cashfree-subscription`** (its caller check now runs in the function: the project signs with ES256, the public key is published, and the new session check saw all 751 live sessions as alive, but no real request has gone through). The project has no `pg_cron`, so the daily clean-up of old login codes and ended sessions is not scheduled: run `select public.phone_login_cleanup()` by hand now and then, or enable `pg_cron` and schedule it. Rollout order: [09-deep-link-onboarding.md](09-deep-link-onboarding.md#setting-up-the-backend). |
| Phone sign-in: the old path is still live | `sms-hook` and Supabase Auth stay for app versions already installed. A build that signs in through `phone-login` gets a session in Supabase's token shape, signed with `PHONE_LOGIN_JWT_SECRET`. Set that secret before the first sign-in or nothing signs in. |
| Phone sign-in: not run | The device side ([phone_login.dart](../lib/services/phone_login.dart)) and the function are covered by unit and fake tests only. The limits (30 s cooldown, 5 codes an hour and 10 a day per phone, 20 an hour per network, the hourly cap row `phone_login_hourly_cap`, 5 wrong codes) are not tried against the live project. |
| Nine house rates are placeholders | `house_rates` holds nine rupee-per-square-foot rates (quality by scope): `basic` 1500/850/650, `standard` 1900/1050/850, `premium` 2600/1350/1250. The owner must replace them before any cost is shown to a user. |
| The plan is a concept sketch | The packer lays rooms in bands from the road to the back, with stairs in one front corner on every floor and one door into each room. It has no corridors, setbacks, structural or vastu rules, and rooms fill the whole plot. Each plan says so, and an engineer or architect must check it. |
| No PDF export | A plan is shared as a PNG picture and a cost as text, through the share sheet. |
| Built-up area is plot area times floors | The cost uses plot width times depth times floors, not a measured built-up area. The total is rounded to 1,000 rupees with a ±10% range. |
| Daily limits leak at the edges | A plan refunded after a failure just after Indian midnight lands on the new day. The 40-plots-a-day cap on free cost sheets can be passed by a few people with parallel requests. |
| A killed function leaves a plan "being made" | If the function is killed mid-request, the plan stays "being made" on the server and the day's plan is spent. The app shows it as failed after 3 minutes, but the plan is not refunded. |
| A plan is not given back after a failed change | When the AI answers but nothing can be drawn (`changes_not_applied`), the plan is not given back. This is by design, so the wording of a request cannot be used to make free paid AI calls. |
| The review number's code is in the repository | The number and code are in the migration and the private `app_config` rows, so anyone who reads the repository can sign in as that number. It can make plans, one of the day's three, but `create-cashfree-subscription` refuses it (`test_account`), so it cannot start a payment. |
| <a id="sign-in-by-number-alone-accepted-risk"></a>Sign-in by number alone: anyone can sign in as any number (accepted risk, owner's decision 2026-12-17) | **LIVE since 2026-12-18:** `login_otp_required` is `false` on the live project (set on the owner's instruction after release 1.0.10+11 went live). **With the switch off, whoever types a number is signed in as it, with no proof they own it.** A paid number can be shared with anyone; a stranger who types someone's number sees that account's saved plots and can spend its three plans a day; a sign-out from Settings ends only that device's session, but the stranger can sign in again at will. Payments still need the payer's own UPI app, so no money moves without the payer. The owner accepted this because the app holds no confidential data. Only the review number and the test phones are excluded (always their code). Limits: 30 sign-ins an hour per network, 5000 new accounts an hour. **Turning `login_otp_required` back to `true` closes it with no release:** the server then answers `otp_required` and every app sends a code. See [09-deep-link-onboarding.md](09-deep-link-onboarding.md#sign-in-by-number-alone). |
| Tokens are kept in `shared_preferences` | As the Supabase session was. Not encrypted at rest. |
| Website written, not uploaded | Since 2026-12-15 `website/` describes Ghar AI (house plans, phone sign-in, the subscription; the privacy policy names OpenRouter and the model's provider). The live copy still describes the Evos notes app until the folder is uploaded. The privacy policy does not name Firebase: `Firebase.initializeApp` still runs at start-up for the unused notes code, but no account or plan data goes to it. |
| The name and the listing are the owner's | The app is named Ghar AI (since 2026-12-14; new logo and icons the same day, not checked for similar trademarks) and is now a house-planning tool. Whether the store name, listing and icon change is the owner's decision. |
| Play review: the review number skips the paywall | <a id="notes-screens-unreachable"></a>9931133385 with the code 123456 signs in and goes straight to the home screen, with no paywall. Ordinary numbers on a direct, untracked Play install do too (2026-11-03). Subscribers see the paywall first. If reviewers are given the number, that difference is what Play's Deceptive Behavior (cloaking) policy can flag. Declare the number under Play Console → App content → App access. Owner's decision (2026-10-22, repeated). |
| App updates: not tried against real Play screens | Built and unit-tested (decision rules, controller with a fake Play); a debug build on the test phone failed open correctly (`ERROR_APP_NOT_OWNED`, 2026-11-04). The forced and optional screens themselves need a Play-installed build: see "Roll out" in [09-deep-link-onboarding.md](09-deep-link-onboarding.md#app-updates). The migration with the two settings is pushed (2026-11-04), both at their inert defaults |
| App updates: a forced update can open over a payment return | A forced check runs on every return to the foreground, including the return from a UPI app mid-payment, and a forced update always wins (owner's spec, 2026-11-04). Raise `update_min_version_code` only when that is acceptable |
| <a id="firebase-notes-path-unused"></a>Firebase notes path unused | The Firestore-backed notes code (`notesStreamProvider`, `NoteActions`, `NotesRepository`, `AuthService`, `firestore.rules`, the Firebase start-up) is still present, and no screen uses it since 2026-12-14. Open: delete it, or bring a notes app back for everyone (which needs a sign-in Firestore accepts). |

## Deep-link onboarding

Open decisions and unfinished parts of [09-deep-link-onboarding.md](09-deep-link-onboarding.md).

| Item | Detail |
|------|--------|
| Payment is not set up | Sign-in works against project `sqvlgiqypqvjykczuhgz`. Still empty: `cashfree_app_id`, `cashfree_secret_key`, `customer_email_domain`; and the Cashfree dashboard has no webhook for this project. Until then "Try Now" fails on a normal build. |
| UPI app detection never seen working | On the test phone the paywall found no UPI app: its only one, Paytm, has never been opened and Android resolves nothing for `upi://pay`. Whether PhonePe or Google Pay are found on a phone that has them set up is unchecked. |
| Codes reach Indian numbers only | The country selector offers every country, but Fast2SMS's DLT route is India-only, so `sms-hook` refuses the rest. And UPI AutoPay, the only payment, is India-only too. |
| Sign-in SMS says CashAlert | The Fast2SMS template is CashAlert's. Evos needs its own DLT template. |
| Sharing CashAlert's Cashfree account | Cashfree sends every app's subscription events to every webhook URL on the account. This backend ignores mandates whose id does not start with `ev_`; CashAlert's webhook is expected to ignore Evos mandates as "user not found", which has not been checked. |
| Nothing real has run | No SMS has been sent, no code verified by Supabase, no settings fetched, and the Cashfree sheet has never been opened from this app. The list is in [09-deep-link-onboarding.md](09-deep-link-onboarding.md#what-is-not-verified). |
| A second tap on "Try Now" can still open a second mandate server-side | The device now treats each tap as a new attempt and ignores stale answers (fixed the stuck-loading part 2026-10-22), but the server refuses a *new* subscription only once the first is confirmed. Inherited from CashAlert. |
| The SMS code is not read automatically | The field only carries the one-time-code autofill hint. CashAlert uses the SMS User Consent API. |
| SMS sender and template | Fast2SMS needs a DLT-registered sender id and template for Evos. CashAlert's template names CashAlert. |
| `customer_email_domain` is unset | Cashfree needs an email per customer; the server makes one on a domain the business owns, and refuses to create a subscription until the row is filled. |
| Launcher name and icon are fixed | The backend changes the name and logo inside the onboarding interface only. The home-screen name ("Evos") and icon (the Evos mark) are set at build time. |
| Left out of the CashAlert backend | Push notifications, server-side Mixpanel events, the failed-debit retry job and the daily report. A failed renewal ends access silently. |
| Play referrer is lost on phones with a managed account | Play resets the referrer when any Google account on the device is enterprise-managed (Workspace/work), giving `utm_source=(not%20set)&utm_medium=(not%20set)`. Found 2026-10-22; the link works on a phone with personal accounts only. Users with a work account on their phone get the normal app. |
| Direct link is a development aid | It changes nothing on screen since 2026-10-22; it is reported to analytics. Its domain, `notes-f36b3.web.app`, hosts nothing and is unverified, so Android opens it in a browser unless the domain is approved on the device. Remove the intent filter before release if it is not wanted. |
| iOS has no way in | No install referrer exists on iOS, Universal Links are not set up, and the payment code is Android-only. |

## Analytics

Unfinished parts of [10-analytics.md](10-analytics.md); its "Known gaps" section has the rest.

| Item | Detail |
|------|--------|
| Not yet seen in the dashboards | Keys were added 2026-10-21 and both services accepted the onboarding events from the test phone (logcat). Nobody has yet looked at them inside Mixpanel or Facebook Events Manager. |
| Notes events never sent | `Note Created`, `Note Updated`, `Note Deleted`, `Note Restored` and `Note Action Failed` remain as methods on `Analytics`, but nothing reachable calls them since the notes screens were removed on 2026-12-14. |
| House and sign-in events not seen on a phone | `House Home Viewed`, `House Plan Requested`/`Made`/`Failed`, `House Plan Shared` and the other `House` events (2026-12-14), `House 3D Viewed` and `House Pack Shared` (2026-12-17), and `Review Account Signed In`, are covered by widget tests only. |
| iOS sends nothing | The SDKs are wired on Android only. |
| No consent screen | The Facebook SDK collects the advertising ID once configured. Play's advertising-ID declaration must now say yes. |
| Debug and release share a project | Test runs are mixed in with real users. The 2026-10-21 check already put test-mode events (person `debug-user`, `simulated: true`) into both. |
| Ad attribution not live (2026-10-31) | The backend is live (migration, both private rows, `meta-install-referrer`, and the Mixpanel changes to `cashfree-webhook`/`verify-cashfree-subscription`, all 2026-10-31), but no build with the app side is released. `meta-install-referrer` is deployed and decrypts a sample made with the configured key, but has not seen a real Meta referrer. Plan: [ai/TASK_LOG.md](ai/TASK_LOG.md) 2026-10-31. |
| A wrong Meta key loses ads for good | A 64-hex key from the wrong app makes every Meta install get `422 decrypt_failed`, which the app treats as final (as specified). Those installs are never decoded, even after the key is fixed. Watch `supabase functions logs meta-install-referrer` on release day. Making `decrypt_failed` retryable would avoid it. |
| Identity merge unchecked | The app identifies by Supabase user id at sign-in, but whether Mixpanel joins pre-login and post-login events depends on the project's ID management setting, never checked. See [DEEPLINK_GUIDE.md](DEEPLINK_GUIDE.md#5-check-that-pre-login-and-post-login-events-join). |
| Webhook and verify may record one payment twice | Both write `subscription_payments`, deduplicated by `payment_id`, but `cashfree-webhook` takes only string ids (else `<sub>:<event>:<time>`) while `verify-cashfree-subscription` takes `payment_id ?? cf_payment_id ?? <sub>:<plan>`. If they disagree, the ledger gets two rows and `Payment Succeeded` is sent twice. Found 2026-10-31, predates attribution. |
| Recorded amounts ignore per-source prices | `cashfree-webhook` and `verify-cashfree-subscription` record (and now report) the global trial/recurring amounts, not a source's own. Found 2026-10-31. |
| Server events have no app version | `Payment Succeeded` and the other server events cannot be split by `app_version`; filter by date. |

## Website

| Item | Detail |
|------|--------|
| No domain, not uploaded | No canonical URLs, Open Graph image or sitemap, because the domain is unknown. Add them once it is chosen. `.htaccess` (www to bare domain, own 404 page) assumes an Apache host such as Hostinger and has not been tried on one. After the upload, run the CDN check in [05-setup-and-build.md](05-setup-and-build.md#website-upload-hostinger). |
| Legal text not reviewed | The privacy policy, terms and deletion page were written from the code on 2026-10-14. The 30-day deletion promise, the "laws of India" clause and the operator name `Spacewire` need the owner's review. |
| Play button | Points at `com.spacewire.evos` with `referrer=utm_source=website&utm_medium=button`, which opens the mobile-number screen like any install. The listing may not be live yet. |

## Gaps

| Gap | Detail |
|-----|--------|
| No account deletion or data export in the app | Only log out exists. The website's `delete-user-data.html` takes deletion requests by email, which satisfies Play's web-link requirement, but someone has to act on them by hand in Firebase and Supabase. |
| Release signing | Release builds use the debug key. A real keystore and its SHA-1 in Firebase are needed before publishing. |
| Rules are published by hand | The repository file can drift from the live rules. No emulator tests cover the rules. |
| Test coverage | The Firestore notes path has no tests. Sign-in, the paywall and the home screen are covered by widget tests with fakes; the real Play install referrer, the Cashfree sheet and the Maestro flows on a device are not run here. |
| No CI | Nothing runs `flutter analyze`, `flutter test` or the Maestro flows automatically. |
| Unconfigured platforms | Web, macOS, Windows and Linux folders exist but the app cannot start on them. |
| iOS build unverified | Never built on this machine. |

## Redesign (2026-12-17)

- **Live since 2026-12-17 (owner's instruction): `theme_color` = `#4A2BC2` and `login_slide_images` blank**, so sign-in and paywall match the home and the number screen shows the violet header (seen on the test phone). Released app versions also get no slides now and show their older no-carousel layout. The old slide URLs are in TASK_LOG 2026-12-17 for an undo. No `webview_sources` row has slides; three set their own `theme_color`.
- **Automatic code fill is not verified with a real SMS.** The listener starts without errors on the test phone (release build), but the review number gets no SMS, and test mode sends none. A sign-in with the owner's own number will show Android's "Allow … to read this message?" sheet.
- **The paywall in 6D was checked in widget tests and a rendered picture, not on a phone:** the review number skips the paywall.

## Documentation and naming mismatches

- [notes_repository.dart](../lib/services/notes_repository.dart) claims to be "the only file" importing `cloud_firestore`. Other files import it too; see [02-architecture.md](02-architecture.md#import-rules).
- `pubspec.yaml` still has the template description "A new Flutter project."
- [android/app/build.gradle.kts](../android/app/build.gradle.kts) still has the template `TODO` comments for the application ID and signing.

## Upcoming breakage

- A future Flutter release will fail the Android build while `firebase_auth` and `firebase_core` apply the Kotlin Gradle Plugin. Watch for plugin versions that support Built-in Kotlin.

## House pack (PDF, 2026-12-17)

| Issue | Detail |
|-------|--------|
| Not on a phone | Built, unit- and widget-tested, and drawn in tests; never made or shared on a phone. The time to make it was measured only on a Mac in a debug test run (about 0.3–0.7 s for 4–7 pages); a slow phone may take a few seconds, with the spinner showing. |
| Fonts on a phone | The pages use the bundled Poppins (Latin and Devanagari); Tamil, Telugu, Kannada and Malayalam fall back to the phone's own fonts, as the rest of the app does. Tests draw every page in all eight languages and check nothing is cut, but with the test font, not the phone's. |
| Picture pages | Each page is one 1240 × 1754 picture (about 150 dpi). Text in the PDF cannot be selected or searched, and printing larger than A4 looks soft. |
| Room areas | A boxed-in room (an attached toilet) is listed with its own size, and the room around it with its full size, so the areas of a floor add up to more than the floor. |
| The old picture's bucket | The AI realistic picture (removed 2026-12-17) left one file in the private bucket `house-renders`. Empty it through the Storage API before or after pushing `20261217140000`; the migration deletes the bucket only when it is empty (see [HOUSE_3D_PLAN.md](HOUSE_3D_PLAN.md#as-built-step-2)). |
