// Run: deno test --allow-read admin/preview/resolve.test.js
// (--allow-read lets the last test compare app_texts.js with lib/l10n.)
// The preview must read settings exactly as the app's RemoteConfig.fromRows
// (lib/models/remote_config.dart) does, or the owner is shown a screen the
// phone will never draw. Each test pins one of those rules.

import { assertEquals } from "jsr:@std/assert@1";
import { APP_TEXTS, ARB_FILES } from "./app_texts.js";
import {
  formatRupees,
  LANGUAGES,
  localizeRows,
  iconFor,
  mergeRows,
  parseColor,
  planFor,
  previewCardSize,
  resolveConfig,
  starIcons,
} from "./resolve.js";

Deno.test("no rows gives the app's own defaults", () => {
  const c = resolveConfig({});
  assertEquals(c.appName, "Ghar AI");
  assertEquals(c.logoUrl, null);
  assertEquals(c.seedColor, "#4A2BC2");
  assertEquals(c.paywallTitlePrefix, "Unlock Ghar AI");
  assertEquals(c.paywallTitleSuffix, "");
  assertEquals(c.badgeText, "");
  assertEquals(c.features, [
    "House floor plan", "Cost estimate", "Save and share", "Cancel anytime",
  ]);
  assertEquals(c.featureIcons, ["floor_plan", "calculator", "share", "cancel"]);
  assertEquals(resolveConfig({ paywall_features: "Alpha" }).featureIcons, [""]);
  assertEquals(c.showStrikePrice, false);
  assertEquals(c.accentColor, null);
  assertEquals(c.ctaText, "Pay Now {trial}");
  assertEquals(c.ctaLabel, "Pay Now ₹3");
  assertEquals(c.upiSelectText, "Select UPI App");
  assertEquals(c.upiSheetTitle, "Pay with UPI AutoPay");
  assertEquals(c.loginSlides, []);
  assertEquals(c.loginOtpRequired, true);
  assertEquals(c.webUrl, null);
  assertEquals(c.videoAspectRatio, 1);
  assertEquals(
    c.autoPayStatement,
    "then ₹299/month by UPI AutoPay · Cancel anytime",
  );
});

Deno.test("blank texts fall back, a blank heading is the app's own", () => {
  const c = resolveConfig({
    app_name: "  ",
    paywall_cta_text: "",
    paywall_title_prefix: "",
    paywall_title_suffix: " ",
  });
  assertEquals(c.appName, "Ghar AI");
  assertEquals(c.ctaText, "Pay Now {trial}");
  assertEquals(c.paywallTitlePrefix, "Unlock Ghar AI");
  assertEquals(c.paywallTitleSuffix, "");
});

Deno.test("the backend's heading replaces the app's once a part has text", () => {
  const c = resolveConfig({ app_name: "Zed", paywall_title_prefix: "1-Day", paywall_title_suffix: "Trial" });
  assertEquals([c.paywallTitlePrefix, c.paywallTitleSuffix], ["1-Day", "Trial"]);
  const one = resolveConfig({ paywall_title_prefix: "", paywall_title_suffix: "Trial" });
  assertEquals([one.paywallTitlePrefix, one.paywallTitleSuffix], ["", "Trial"]);
  assertEquals(resolveConfig({ app_name: "Zed" }).paywallTitlePrefix, "Unlock Zed");
});

Deno.test("the button's {trial} is the shown plan's trial price", () => {
  const c = resolveConfig(
    { paywall_cta_text: "Start for {trial}" },
    { plan: { period: "week", trialAmount: 1, recurringAmount: 99 } },
  );
  assertEquals(c.ctaLabel, "Start for ₹1");
});

Deno.test("a set badge replaces the trial price in the pill", () => {
  assertEquals(resolveConfig({ paywall_title_badge: "FREE" }).badgeText, "FREE");
  assertEquals(resolveConfig({ cashfree_trial_amount: "2.5" }).trialPriceLabel, "₹2.50");
});

Deno.test("urls must be https with a host", () => {
  assertEquals(resolveConfig({ app_logo_url: "http://x.com/a.png" }).logoUrl, null);
  assertEquals(resolveConfig({ app_logo_url: "https:///a.png" }).logoUrl, null);
  assertEquals(resolveConfig({ app_logo_url: "nonsense" }).logoUrl, null);
  assertEquals(resolveConfig({ app_logo_url: " https://x.com/a.png " }).logoUrl, "https://x.com/a.png");
  assertEquals(resolveConfig({ webview_url: "https://site.app" }).webUrl, "https://site.app");
});

Deno.test("features: split on |, blanks dropped, at most four", () => {
  assertEquals(resolveConfig({ paywall_features: "a| |b|c|d|e" }).features, ["a", "b", "c", "d"]);
  assertEquals(resolveConfig({ paywall_features: "" }).features, []);
});

Deno.test("feature icons keep blank slots so pairing holds", () => {
  const c = resolveConfig({ paywall_feature_icons: "bolt||crown" });
  assertEquals(c.featureIcons, ["bolt", "", "crown"]);
});

Deno.test("login slides pair by position before dropping bad images", () => {
  const c = resolveConfig({
    login_slide_images: "https://a.com/1.png|http://bad|https://a.com/3.png",
    login_slide_titles: "One|Two",
  });
  assertEquals(c.loginSlides, [
    { imageUrl: "https://a.com/1.png", title: "One" },
    { imageUrl: "https://a.com/3.png", title: "" },
  ]);
});

Deno.test("amounts must be positive finite numbers", () => {
  assertEquals(resolveConfig({ cashfree_trial_amount: "0" }).trialAmount, 3);
  assertEquals(resolveConfig({ cashfree_trial_amount: "-5" }).trialAmount, 3);
  assertEquals(resolveConfig({ cashfree_trial_amount: "abc" }).trialAmount, 3);
  assertEquals(resolveConfig({ cashfree_trial_amount: "0x10" }).trialAmount, 3);
  assertEquals(resolveConfig({ cashfree_recurring_amount: "149" }).recurringPriceLabel, "₹149");
});

Deno.test("video shape accepts w:h, w/h and decimals, clamped to 1:4..4:1", () => {
  assertEquals(resolveConfig({ paywall_video_aspect_ratio: "9:16" }).videoAspectRatio, 0.5625);
  assertEquals(resolveConfig({ paywall_video_aspect_ratio: "16/9" }).videoAspectRatio, 16 / 9);
  assertEquals(resolveConfig({ paywall_video_aspect_ratio: "0.75" }).videoAspectRatio, 0.75);
  assertEquals(resolveConfig({ paywall_video_aspect_ratio: "1:10" }).videoAspectRatio, 1);
  assertEquals(resolveConfig({ paywall_video_aspect_ratio: "9:0" }).videoAspectRatio, 1);
});

Deno.test("strike price flag reads yes/no words and keeps default otherwise", () => {
  assertEquals(resolveConfig({ paywall_show_strike_price: "NO" }).showStrikePrice, false);
  assertEquals(resolveConfig({ paywall_show_strike_price: "1" }).showStrikePrice, true);
  assertEquals(resolveConfig({ paywall_show_strike_price: "maybe" }).showStrikePrice, false);
});

Deno.test("autopay text fills both price placeholders", () => {
  const c = resolveConfig({
    paywall_autopay_text: "{trial} now, {recurring}/mo, {recurring} again",
    cashfree_recurring_amount: "199",
  });
  assertEquals(c.autoPayStatement, "₹3 now, ₹199/mo, ₹199 again");
});

Deno.test("social proofs: list, blank hides", () => {
  assertEquals(resolveConfig({ paywall_social_proofs: "x | y" }).socialProofs, ["x", "y"]);
  assertEquals(resolveConfig({}).socialProofs, []);
});

Deno.test("mergeRows: null/undefined inherit, any string overrides", () => {
  const merged = mergeRows({ app_name: "Evos", theme_color: "#111111" }, {
    app_name: "Facebook",
    theme_color: null,
    paywall_subtitle: undefined,
  });
  assertEquals(merged, {
    app_name: "Facebook",
    theme_color: "#111111",
    login_slide_images: "",
    login_slide_titles: "",
  });
});

Deno.test("mergeRows: a source shows only its own login slides, never the global ones", () => {
  const global = { login_slide_images: "https://a.com/g.png", login_slide_titles: "Global" };
  const none = mergeRows(global, { login_slide_images: null, login_slide_titles: null });
  assertEquals(resolveConfig(none).loginSlides, []);
  const own = mergeRows(global, { login_slide_images: "https://a.com/p.png", login_slide_titles: "Partner" });
  assertEquals(own.login_slide_images, "https://a.com/p.png");
  assertEquals(own.login_slide_titles, "Partner");
});

Deno.test("parseColor accepts RRGGBB with or without #", () => {
  assertEquals(parseColor("#ab12CD"), "#AB12CD");
  assertEquals(parseColor("ab12cd"), "#AB12CD");
  assertEquals(parseColor("#abc"), null);
  assertEquals(parseColor(null), null);
});

Deno.test("formatRupees: whole numbers bare, others two decimals", () => {
  assertEquals(formatRupees(3), "₹3");
  assertEquals(formatRupees(2.5), "₹2.50");
  assertEquals(formatRupees(1299), "₹1299");
});

Deno.test("previewCardSize fits the ratio inside the box", () => {
  assertEquals(previewCardSize(312, 342, 1), { width: 312, height: 312 });
  assertEquals(previewCardSize(312, 342, 0.5625), { width: 342 * 0.5625, height: 342 });
  assertEquals(previewCardSize(312, 342, 16 / 9), { width: 312, height: 312 / (16 / 9) });
});

Deno.test("starIcons rounds to full/half/empty like the paywall", () => {
  assertEquals(starIcons("4.6"), ["star", "star", "star", "star", "star_half"]);
  assertEquals(starIcons("4.8"), ["star", "star", "star", "star", "star"]);
  assertEquals(starIcons("x"), Array(5).fill("star_outline"));
  assertEquals(starIcons("9"), Array(5).fill("star"));
});

Deno.test("iconFor: https image, known name (any case), else the fallback", () => {
  assertEquals(iconFor("https://x.com/i.png", "check"), { url: "https://x.com/i.png" });
  assertEquals(iconFor("Crown", "check"), { symbol: "workspace_premium" });
  assertEquals(iconFor("", "check"), { symbol: "check" });
  assertEquals(iconFor("nope", "auto_awesome"), { symbol: "auto_awesome" });
});

Deno.test("iconFor: inherited object names are not icons", () => {
  assertEquals(iconFor("constructor", "check"), { symbol: "check" });
  assertEquals(iconFor("__proto__", "check"), { symbol: "check" });
  assertEquals(iconFor("toString", "check"), { symbol: "check" });
});

Deno.test("the app's own words follow the language", () => {
  const c = resolveConfig({}, { language: "hi" });
  assertEquals(c.ctaText, APP_TEXTS.hi.ctaText);
  assertEquals(c.features, [...APP_TEXTS.hi.features]);
  assertEquals(c.paywallTitlePrefix, APP_TEXTS.hi.paywallTitle.replaceAll("{app}", "Ghar AI"));
  assertEquals(c.ctaLabel, APP_TEXTS.hi.ctaText.replaceAll("{trial}", "₹3"));
  assertEquals(
    c.autoPayStatement,
    APP_TEXTS.hi.autoPayMonth.replaceAll("{recurring}", "₹299"),
  );
  assertEquals(LANGUAGES, ["hi", "hinglish", "en", "mr", "te", "ta", "kn", "ml"]);
});

Deno.test("a filled language row wins; a blank one falls through", () => {
  const rows = {
    paywall_cta_text: "Try Now",
    paywall_cta_text_mr: "आता वापरा",
    paywall_cta_text_ta: "  ",
  };
  assertEquals(resolveConfig(rows, { language: "mr" }).ctaText, "आता वापरा");
  assertEquals(resolveConfig(rows, { language: "ta" }).ctaText, "Try Now");
  assertEquals(resolveConfig(rows, { language: "hi" }).ctaText, "Try Now");
});

Deno.test("only paywall rows and the slide titles are per language", () => {
  const rows = localizeRows(
    { app_name: "Ghar AI", app_name_hi: "घर", login_slide_titles_hi: "एक|दो" },
    "hi",
  );
  assertEquals(rows.app_name, "Ghar AI");
  assertEquals(rows.login_slide_titles, "एक|दो");
});

Deno.test("an on-demand weekly plan shows its own price and sentence", () => {
  const plan = { period: "week", trialAmount: 3, recurringAmount: 99 };
  const c = resolveConfig({ paywall_autopay_text: "{trial} now, {recurring} monthly." }, { plan });
  assertEquals(c.planPeriod, "week");
  assertEquals(c.recurringPriceLabel, "₹99");
  // Never the monthly wording.
  assertEquals(
    c.autoPayStatement,
    "then ₹99/week by UPI AutoPay · Cancel anytime",
  );
  const own = resolveConfig(
    {
      paywall_autopay_text_week: "{trial}, then {recurring} a week.",
      paywall_autopay_text_week_hi: "{trial}, फिर {recurring} हर हफ़्ते।",
    },
    { language: "hi", plan },
  );
  assertEquals(own.autoPayStatement, "₹3, फिर ₹99 हर हफ़्ते।");
});

Deno.test("an on-demand monthly plan takes its own row, else the plain one", () => {
  const plan = { period: "month", trialAmount: 3, recurringAmount: 249 };
  const plain = { paywall_autopay_text: "{trial} now, {recurring} monthly." };
  assertEquals(resolveConfig(plain, { plan }).autoPayStatement, "₹3 now, ₹249 monthly.");
  assertEquals(
    resolveConfig({ ...plain, paywall_autopay_text_month: "{recurring} after {trial}." }, { plan })
      .autoPayStatement,
    "₹249 after ₹3.",
  );
  // A legacy account ignores the month row, as in the app.
  assertEquals(
    resolveConfig({ ...plain, paywall_autopay_text_month: "unused" }).autoPayStatement,
    "₹3 now, ₹299 monthly.",
  );
});

Deno.test("app_texts.js holds exactly the app's ARB words", async () => {
  const keys = {
    paywallTitle: "paywallUnlock",
    ctaText: "paywallPayNow",
    upiSelectText: "paywallUpiSelect",
    upiSheetTitle: "paywallUpiSheetTitle",
    payingWith: "payingWith",
    autoPayMonth: "autoPayMonth",
    autoPayWeek: "autoPayWeek",
  };
  for (const [code, file] of Object.entries(ARB_FILES)) {
    const arb = JSON.parse(
      await Deno.readTextFile(new URL(`../../lib/l10n/${file}`, import.meta.url)),
    );
    for (const [js, key] of Object.entries(keys)) {
      assertEquals(APP_TEXTS[code][js], arb[key], `${code} ${key}`);
    }
    assertEquals(
      [...APP_TEXTS[code].features],
      [arb.paywallFeaturePlan, arb.paywallFeatureCost, arb.paywallFeatureShare, arb.paywallFeatureCancel],
      `${code} features`,
    );
    assertEquals(
      [...APP_TEXTS[code].perks],
      [arb.paywallPerkPlan, arb.paywallPerk3d, arb.paywallPerkPack],
      `${code} perks`,
    );
  }
});

Deno.test("the plan a new user is offered, as my_plan prices it", () => {
  assertEquals(planFor({}, "legacy"), null);
  assertEquals(planFor({ weekly_amount: "99" }, "week"),
    { period: "week", trialAmount: 3, recurringAmount: 99 });
  // No usable weekly amount: offered as a month, never an unpriced week.
  assertEquals(planFor({ weekly_amount: "", monthly_amount: "249" }, "week"),
    { period: "month", trialAmount: 3, recurringAmount: 249 });
  assertEquals(planFor({ cashfree_recurring_amount: "199" }, "month"),
    { period: "month", trialAmount: 3, recurringAmount: 199 });
});

Deno.test("login_otp_required: only the word false turns the SMS code off, as RemoteConfig", () => {
  for (const value of ["false", " FALSE ", "False"]) {
    assertEquals(resolveConfig({ login_otp_required: value }).loginOtpRequired, false, value);
  }
  for (const value of ["true", "", "no", "0", "maybe"]) {
    assertEquals(resolveConfig({ login_otp_required: value }).loginOtpRequired, true, value);
  }
});

Deno.test("gateway_checkout_enabled: only the word true lets the server pick, as RemoteConfig", () => {
  for (const value of ["true", " TRUE ", "True"]) {
    assertEquals(resolveConfig({ gateway_checkout_enabled: value }).gatewayCheckout, true, value);
  }
  for (const value of ["false", "", "yes", "1", "on"]) {
    assertEquals(resolveConfig({ gateway_checkout_enabled: value }).gatewayCheckout, false, value);
  }
  assertEquals(resolveConfig({}).gatewayCheckout, false);
});
