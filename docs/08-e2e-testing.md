# End-to-end testing with Maestro

[Maestro](https://github.com/mobile-dev-inc/Maestro) drives the real app on a device or emulator through YAML flows. It covers what the widget tests cannot: the keyboard, a restart, and the native payment and analytics code.

**Status (2026-12-14):** both flows were rewritten for the house-plan home. They pass `check-syntax`; neither has been run on a device since the rewrite.

| Flow | Result |
|------|--------|
| `onboarding` | Rewritten 2026-12-14 to end on the home screen. Test-mode build only (`--dart-define=SUPABASE_URL=`); on a normal build it stops, by design, before "Send code". Last run on a device: 2026-10-31, passed on the test phone (test-mode build), before this rewrite, when it ended on the web page |
| `review_account` | Last run on a device 2026-10-31, passed (before this rewrite). Rewritten 2026-12-14 for the home screen. The review number now signs in through the server, so on a normal build it needs `phone-login` deployed. It sends no SMS and takes no payment on any build |

A debug build cannot replace a Play-signed build on a phone without uninstalling it (`INSTALL_FAILED_UPDATE_INCOMPATIBLE`), so run the flows on a phone that has the debug build.

The old notes flows, `deeplink_local` and the Google sign-in subflows were moved to `.maestro/retired/` on 2026-10-22: they need Google sign-in, which is gone. The notes screens were removed on 2026-12-14. That folder is not run and, like all of `.maestro/`, is not in git.

## Install

Maestro lives in `~/.maestro`, outside the repository. To install it on another machine:

```sh
curl -fsSL "https://get.maestro.mobile.dev" | bash
```

It needs Java 17 or later. [tool/maestro.sh](../tool/maestro.sh) uses Android Studio's bundled JDK when no other Java is installed, and adds `adb` to the PATH. Always run Maestro through it:

```sh
./tool/maestro.sh --version
```

The script turns Maestro's usage analytics off. Set `MAESTRO_CLI_NO_ANALYTICS=0` to turn them on.

## Before running

1. **Connect a device.** A phone with USB debugging on, or a running emulator. Check with `flutter devices`. Maestro cannot see the app behind a lock screen, so for a `test` run [tool/maestro.sh](../tool/maestro.sh) wakes the device, dismisses the lock screen, and holds the screen on, then puts the device's stay-awake setting back. A lock screen with a PIN or pattern must be unlocked by hand first.
2. **Install the app.** Maestro launches the installed build; it does not build one.
   ```sh
   flutter build apk --debug
   ~/Library/Android/sdk/platform-tools/adb install -r build/app/outputs/flutter-apk/app-debug.apk
   ```
   For `onboarding`, build in test mode: `flutter build apk --debug --dart-define=SUPABASE_URL=`. A Play or release build already on the phone has another signature: uninstall it first, which deletes its data.

## Run

```sh
./tool/maestro.sh test .maestro                              # all flows, in order
./tool/maestro.sh test .maestro/flows/review_account.yaml    # one flow
./tool/maestro.sh test --format junit --output build/maestro-report.xml .maestro
```

Useful while writing flows:

```sh
./tool/maestro.sh studio        # browser UI to inspect the screen and try commands
./tool/maestro.sh hierarchy     # print what Maestro can see on the current screen
./tool/maestro.sh check-syntax .maestro/flows/onboarding.yaml
```

Screenshots and logs from failed runs are written to `~/.maestro/tests/`.

## Layout

```
.maestro/
├── config.yaml              Which files are tests, and their order
├── flows/                   One file per test
└── retired/                 Old notes and deep-link flows, not run
```

| Flow | Tag | Checks |
|------|-----|--------|
| [review_account](../.maestro/flows/review_account.yaml) | onboarding | 9931133385 and 123456 skip the SMS and the paywall and open the home screen (the button is tapped by `send_code_button`, since 2026-12-17: it says "Continue" while `login_otp_required` is off, and the review number still gets the code screen); a plot's plan and cost are made from the form, and the plan's 3D tab is opened (`house_3d_view`, screenshot `build/e2e_3d`) and left by tapping "Plan"; the home screen survives a restart; Log out (in Settings) returns to the mobile number. |
| [onboarding](../.maestro/flows/onboarding.yaml) | onboarding | A plain launch shows the language screen; English and Continue lead to the mobile-number screen and no Google button; code screen, back and forward; the code signs in; paywall and its AutoPay sentence; simulated payment; the home screen is shown, survives a restart and has no paywall (the make-plan button is scrolled to: it is below the fold at 360 dp). Passed on the test phone 2026-12-16. Test mode only: against a real backend it would text a real number and stop at the code. Also run by `./tool/deeplink.sh --check`. |

Both clear the app's data at their start and end.

## How the flows are written

- **Every flow starts with `clearState`.** Each can then run alone and in any order.
- **A tappable card or `ListTile` is one accessibility node.** Its texts are joined with newlines, so a flow cannot match one of them alone. Wrap a card's texts in `Semantics(container: true)` when a flow has to select one of them alone, as the note card did before it was removed on 2026-12-14. Do the same for any new text a flow selects on.
- **The app's words depend on the language chosen** (2026-12-16). A flow that selects on text picks `language_card_en` first; its English texts are those in `lib/l10n/app_en.arb`.
- **Text is the default selector.** Maestro matches visible text as a whole-string regular expression, so `"Log out"` does not match the dialog title `"Log out?"`.
- **Controls without visible text use a semantics identifier.** Flutter's `Semantics(identifier: ...)` becomes the Android resource ID and the iOS accessibility identifier, selected in a flow with `id:`.

| Identifier | Control | File |
|------------|---------|------|
| `language_card_<code>`, `language_continue` | The language screen (2026-12-16): a card per language (`hi`, `hinglish`, `en`, `mr`, `te`, `ta`, `kn`, `ml`) and "Continue". The first screen after `clearState`: both flows pick `en` so their texts match | [language_screen.dart](../lib/screens/onboarding/language_screen.dart) |
| `phone_field`, `send_code_button`, `country_picker`, `login_carousel` | Mobile-number screen (`login_carousel` only when the backend sends slides) | [phone_screen.dart](../lib/screens/onboarding/phone_screen.dart) |
| `otp_field`, `otp_verify_button`, `otp_resend_button`, `otp_change_number` | Code screen. `otp_field` is the one invisible field under the six boxes; `otp_change_number` is the "Change" link after "Sent by SMS to …" (2026-12-17; the back arrow, tooltip "Change number", does the same). On Android a real SMS brings up Android's own "Allow … to read this message?" sheet (SMS User Consent): flows never see it, because test mode and the review number get no SMS | [otp_screen.dart](../lib/screens/onboarding/otp_screen.dart) |
| `paywall_upi_selector`, `paywall_try_now_button`, `paywall_terms_link`, `paywall_privacy_link` | Paywall: the "Paying with" row above the button (the chosen UPI app's icon and name; tap to change it; back on 2026-12-17 after a few hours away, now as a row; it merges its words into one node, so `onboarding.yaml` matches `.*Test UPI app.*`), the one full-width "Pay Now ₹3" button at the foot (the name kept from "Try Now"), and the links under the AutoPay line | [paywall_screen.dart](../lib/screens/onboarding/paywall_screen.dart) |
| `upi_app_<package>` | A row in the UPI app sheet, which opens from the "Paying with" row (or from Pay Now only when the phone has no UPI app). Pay Now pays with the app in the row, so the flows never see the sheet | [paywall_screen.dart](../lib/screens/onboarding/paywall_screen.dart) |
| `house_home`, `house_quota`, `house_settings_button` | The home screen, the plans-left line, and its settings button | [house_home_screen.dart](../lib/house/house_home_screen.dart) |
| `house_pincode_field`, `house_width_field`, `house_length_field` | The "Your plot" card's pincode, width and depth fields (`house_notes_field` is gone: wishes are choices since 2026-12-17) | [house_home_screen.dart](../lib/house/house_home_screen.dart) |
| `house_choice_bedrooms_less`, `house_choice_bedrooms_more`, `house_choice_bedrooms_value` | The bedroom stepper on "Your home" and in the change sheet (2026-12-17 redesign; it replaced the `house_choice_bedrooms_<n>` chips). From Auto, + gives 1, 2, 3…; − from 1 goes back to Auto | [house_choices_editor.dart](../lib/house/house_choices_editor.dart) |
| `house_choice_<key>_auto`, `house_choice_<key>_<value>` (`parking`, `facing`, `toilets`), `house_choice_<flag>` (`pooja`, `balcony`, `study`, `shop`), `house_choice_vastu` | The choices as pills and tiles. On the home form the toilets pills are under "More options" | [house_choices_editor.dart](../lib/house/house_choices_editor.dart) |
| `house_more_options`, `house_scope_<full\|structure\|finishing>` | "More options · toilets, quality" (closed at first) and the what-you-are-building pills inside it. Build quality there is a segment track with the key `house_quality` (tests find it by key) | [house_home_screen.dart](../lib/house/house_home_screen.dart) |
| `house_make_naksha_button`, `house_get_kharcha_button` | The form's two buttons: make the plan, get the cost | [house_home_screen.dart](../lib/house/house_home_screen.dart) |
| `house_naksha_drawing`, `house_make_naksha_for_this`, `house_kharcha_for_this`, `house_get_kharcha_for_this` | The result: the drawing, and the buttons that make the missing half of a plot | [house_result_screen.dart](../lib/house/house_result_screen.dart) |
| `house_change_button`, `house_change_choices_button`, `house_change_confirm` | "Another design" and "Change choices", side by side under the plan (2026-12-17), and the choices sheet's confirm button | [house_result_screen.dart](../lib/house/house_result_screen.dart) |
| `house_share_button` | The result's share button | [house_result_screen.dart](../lib/house/house_result_screen.dart) |
| `house_3d_tab` | The result's **3D** tab, second since the redesign (Plan, 3D, Cost; 2026-12-17). The **Plan** and **Cost** tabs have no identifier: flows tap them by text | [house_result_screen.dart](../lib/house/house_result_screen.dart) |
| `house_3d_view`, `house_3d_mode_toggle`, `house_3d_floor_<level>`, `house_3d_floor_all` | The 3D tab: the model (a drag on it turns it, never scrolls the page), the Inside/Outside switch, and the floor buttons (`<level>` is 0 for G, 1 for G+1…; only on a house of more than one floor) | [house_3d_view.dart](../lib/house/house_3d_view.dart) |
| `house_pack_button` | The house pack: "Share house pack (PDF)" under the plan, and the marigold "Send" on the dark "House pack for your builder" card under the 3D model (2026-12-17 redesign). `review_account` scrolls to it on the 3D tab but does not tap it: it opens the phone's share sheet | [house_result_screen.dart](../lib/house/house_result_screen.dart) |
| `profile_language`, `profile_help_row`, `profile_email_row`, `profile_policies_row`, `profile_logout_button`, `profile_plans_left`, `profile_plots_saved` | Settings (redesigned 2026-12-17): its four rows, Log out (its text is still "Log out", which `review_account` taps), and the two tiles. `profile_about_button` and the About sheet's `about_*` identifiers are gone | [profile_screen.dart](../lib/screens/profile_screen.dart) |
| `help_call_row`, `help_whatsapp_row`, `policy_terms_row`, `policy_privacy_row`, `policy_refund_row`, `policy_cancellation_row` | The Help and the Terms-and-policies sheets opened from Settings | [profile_screen.dart](../lib/screens/profile_screen.dart) |
| `legal_consent_text` | The consent line on the sign-in screen | [legal_links.dart](../lib/widgets/legal_links.dart) |

`phone_field` and `otp_field` are confirmed on a device. The `house_*` identifiers are used by the flows but were not yet confirmed on a device at the 2026-12-14 rewrite.

Tooltips are not used as selectors because Android 9 and later do not expose them as text. Hint text is not used because it disappears once the field has content.

## Adding a flow

1. Add `flows/<name>.yaml` with `appId: com.spacewire.evos`, a `name:` and a tag.
2. Start with `- clearState` and `- launchApp`.
3. If a control has no visible text, wrap it in `Semantics(identifier: 'snake_case_name')` and add it to the table above.
4. Add the name to `flowsOrder` in [config.yaml](../.maestro/config.yaml).
5. Run `check-syntax`, then run the flow on a device.

Renaming user-visible text or an identifier breaks any flow that selects on it. Search `.maestro/` before changing either.

## Known limits

- **The plan's drawing and the share sheet are not checked on a device by any flow.** The flows stop at the drawing and at the cost. Test mode shows sample plans, so the flows never reach the server's answer.
- **iOS is untested.** The flows use nothing Android-specific, but the iOS app has never been built on this machine.
- **No CI.** Flows are run by hand.
