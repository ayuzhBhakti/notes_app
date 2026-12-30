# Google Play listing: Ghar AI

Everything to paste or upload in Play Console for `com.spacewire.evos`. English is the default language; Hindi is a second one (Store presence, Main store listing, Manage translations).

| Play Console field | English | Hindi |
|---|---|---|
| App name (30) | [title](en/title.txt) | [title](hi/title.txt) |
| Short description (80) | [short](en/short_description.txt) | [short](hi/short_description.txt) |
| Full description (4000) | [full](en/full_description.txt) | [full](hi/full_description.txt) |
| Feature graphic, 1024 x 500 | [image](en/feature_graphic.jpg) | [image](hi/feature_graphic.jpg) |
| Phone screenshots, 1080 x 1920, upload in order | `en/01` to `en/07` | `hi/01` to `hi/07` |
| What's new (500) | [notes](en/release_notes.txt) | [notes](hi/release_notes.txt) |

App icon (512): [ghar_ai_icon_512.png](../../tool/app_icon/ghar_ai_icon_512.png).

The screenshots are the real app on a phone, on the review account. After the app's screens change, replace the captures in `raw/` (720 x 1600) and run `python3 store/play/src/make.py`.

## Before you submit

1. **Privacy policy and delete-data pages.** Rewritten for Ghar AI in `website/` (2026-12-15); upload the whole folder before you submit. Until then the live pages still say "Evos", notes and Google sign-in, and Play compares them with the listing and the Data safety form.
2. **Building rates.** The ₹45.6 lakh in the screenshots comes from placeholder rates (`house_rates`). Set the real ones, then retake the cost screens.
3. **Version.** `pubspec.yaml` is `1.0.11+12`; its bundle was built on 2026-12-29 (`~/Downloads/GharAI-1.0.11-12-playstore.aab`). The owner uploaded it the same night with a 10 % rollout, raised to 50 % about two hours later and to 100 % on 2026-12-30; phones that have not updated yet still have `1.0.10` (11). Use a number higher than the last one uploaded.
4. **Payments.** The app sells a digital subscription through Cashfree, not Google Play's billing. Check that the account is enrolled for alternative billing in India, or Play can reject the app.
5. **AI wording.** No AI key is set, so plans come from built-in rules and the listing promises no AI features. Once the key is set and tested, "tell us what you want, in your own words" and "ask for another design" can be added.
6. **Name.** Nobody has checked "Ghar AI" for trademarks or similar apps.

## Store settings

- **Type:** App. **Category:** House & Home.
- **Email:** contact@spacewiretech.com. **Phone:** +91 74835 33385.
- **Website:** https://subtle-sopapillas-a755d8.netlify.app
- **Privacy policy:** https://subtle-sopapillas-a755d8.netlify.app/privacy-policy.html
- **Countries:** India (sign-in codes only reach Indian numbers).
- **Price:** Free to download. Payment happens inside the app.

## App content

- **Ads:** No ads are shown in the app.
- **Target audience:** 18 and over.
- **Content rating:** Utility. No violence, sexual content, gambling or drugs. Users cannot talk to each other. Answer Yes to digital purchases.
- **Government, financial, health, news app:** No to each.
- **Advertising ID:** Yes, for analytics and advertising (Meta SDK).

### App access (for the reviewer)

Choose "All or some functionality is restricted" and add:

- Username: `9931133385`, country India (+91)
- Password: `123456`
- Instructions: `Enter the mobile number, tap Send code, then enter 123456. No SMS is sent to this number. This test account opens the app without a payment; other users see a subscription screen first. Enter pincode 560058, width 30 and depth 40, then tap the purple button to make a plan. The account can make 3 plans a day; cost estimates are not limited. Change the language to English from the settings icon at the top right.`

Say plainly that other users see a payment screen, as above: an undisclosed difference for reviewers can be treated as deceptive.

### Data safety (draft, for the owner to confirm)

Collects data: Yes. Encrypted in transit: Yes. Deletion request: https://subtle-sopapillas-a755d8.netlify.app/delete-user-data.html

| Data type | Collected | Shared | Purpose | Required |
|---|---|---|---|---|
| Phone number | Yes | No (SMS and payment companies process it for us) | Account management, app functionality | Yes |
| User IDs | Yes | No | Account management, analytics | Yes |
| Purchase history | Yes | Yes, with Meta | App functionality, analytics, advertising | Yes |
| Other user-generated content (plot size, site pincode, written wishes) | Yes | No | App functionality | Yes |
| App interactions | Yes | Yes, with Meta | Analytics, advertising | Yes |
| Device or other IDs (advertising ID) | Yes | Yes, with Meta | Analytics, advertising | Yes |

Not collected: location from the phone, contacts, photos, files, SMS, microphone, crash logs.
