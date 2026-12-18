# Translations to review

Every word the app shows, in English and in each of the seven other languages (2026-12-16). The translations were written by an AI agent, not a native speaker: **have each language read by a native speaker before release**, starting with the rows marked **MONEY**.

- Generated from `lib/l10n/app_<lang>.arb`; the ARB files are the source. Fix a word there (then `flutter pub get`), not here, and regenerate this file.
- **New on 2026-12-17 (the house pack, one PDF of a plot):** `housePackButton`, `housePackMaking`, `housePackFailed`, `housePackTitle`, `housePackSubtitle` ("mistri" = mason, kept as the word builders use), `housePackPincode`, `housePackPlotSize`, `housePackDate`, `housePackFront`, `housePackMoreSides`, `housePackBackLeft`, `housePackRight`, `housePackInside`, `housePackRooms`, `housePackRoom`, `housePackSize`, `housePackArea`, `housePackNoCost`, `housePackPage` (keeps `{n}` and `{total}`). They are printed on the PDF's pages too, so check them there as well as on the button. None is a MONEY row. **Removed the same day** with the AI realistic picture (owner's decision): the twelve `houseRender*` keys.
- **New on 2026-12-17 (the 3D tab of a plan):** `house3dTab` ("3D", kept as "3D" in every language), `house3dInside` and `house3dOutside` (the switch between the roofless "dollhouse" view and the outside view), `house3dAllFloors` (after G, G+1…), `house3dHint` ("Drag to turn · pinch to zoom") and `house3dLabel` (read out by a screen reader). None is a MONEY row.
- **New or changed on 2026-12-17 (the simpler paywall), read these first:** `paywallUnlock` (new, the title "Unlock {app}"), **MONEY** `paywallPayNow` (new, the one button "Pay Now {trial}"), **MONEY** `autoPayMonth` and `autoPayWeek` (shortened to one line under the button, "then {recurring}/month by UPI AutoPay · Cancel anytime"; they no longer carry `{trial}`, which is on the button and in the large price). Removed: `paywallTitlePrefix`, `paywallTitleSuffix`, `paywallCta`.
- **New on 2026-12-17 (the "Paying with" row):** `payingWith`, the small label over the chosen UPI app's name above Pay Now ("Paying with / PhonePe"). Taken from the owner's AutoPay Alert app where it has the language (all but Hinglish and Malayalam, which are new).
- **MONEY** rows say what is charged and how often (the AutoPay lines, the pay button, price labels, the changed-price message, the cost estimate note). A translation must keep `{trial}` and `{recurring}` (or the other `{…}` placeholders) exactly, and must say every month / every week as the English does, and keep `UPI AutoPay`. The backend can override the paywall ones per language (`paywall_autopay_text_<code>`, see [09-deep-link-onboarding.md](09-deep-link-onboarding.md#languages-2026-12-16)).
- `{…}` are filled by the app: keep them, in any order the language needs.
- Hindi house-screen words (`house*`) are the ones shipped since 2026-12-14; the rest of Hindi is new.
- Not translated on purpose: country names in the country sheet, `Ghar AI`, `Spacewire`, `UPI AutoPay`, the app names PhonePe/Google Pay/Paytm/BHIM.
- 290 keys; 9 marked MONEY: `paywallPayNow`, `autoPayMonth`, `autoPayWeek`, `priceLabelMonth`, `priceLabelWeek`, `errPlanChanged`, `errDeclinedHint`, `errSlowNetworkHint`, `houseEstimateNote`.

## Hindi (`hi`, `app_hi.arb`)

| Key | English | Hindi |
|-----|---------|-------|
| `continueLabel` | Continue | आगे बढ़ें |
| `cancel` | Cancel | रहने दें |
| `close` | Close | बंद करें |
| `retry` | Try again | दोबारा कोशिश करें |
| `languageTitle` | Choose your language | अपनी भाषा चुनें |
| `languageSubtitle` | अपनी भाषा चुनें | Choose your language |
| `language` | Language | भाषा |
| `bootstrapFailed` | {app} couldn't start | {app} शुरू नहीं हो पाया |
| `phoneWelcome` | Welcome to {app} | {app} में आपका स्वागत है |
| `phoneSubtitle` | Enter your mobile number to sign in or create your account. | साइन इन करने या नया अकाउंट बनाने के लिए अपना मोबाइल नंबर डालें। |
| `phoneLabel` | Mobile number | मोबाइल नंबर |
| `phoneTestMode` | Test mode: no SMS is sent. | टेस्ट मोड: कोई SMS नहीं भेजा जाता। |
| `sendCode` | Send code | कोड भेजें |
| `phoneSmsNote` | We'll send a 6-digit code by SMS. | हम SMS से 6 अंकों का कोड भेजेंगे। |
| `phoneEmpty` | Enter your mobile number. | अपना मोबाइल नंबर डालें। |
| `phoneInvalidIndia` | Enter a valid 10-digit mobile number. | सही 10 अंकों का मोबाइल नंबर डालें। |
| `phoneInvalidOther` | Enter a valid mobile number. | सही मोबाइल नंबर डालें। |
| `countryLabel` | Country: {country}, +{code} | देश: {country}, +{code} |
| `countryTitle` | Choose your country | अपना देश चुनें |
| `countrySearchHint` | Search country or code | देश या कोड खोजें |
| `countryNoMatch` | No country matches "{query}". | "{query}" से कोई देश नहीं मिला। |
| `changeNumber` | Change number | नंबर बदलें |
| `otpTitle` | Enter the code | कोड डालें |
| `otpSentTo` | Sent by SMS to {phone} | {phone} पर SMS से भेजा गया |
| `otpResendIn` | Resend code in {time} | {time} में दोबारा भेजें |
| `otpResend` | Resend code | कोड दोबारा भेजें |
| `otpTestMode` | Test mode: no SMS is sent. The code is {code}. | टेस्ट मोड: कोई SMS नहीं भेजा जाता। कोड {code} है। |
| `verify` | Verify | पुष्टि करें |
| `otpFieldLabel` | 6-digit code | 6 अंकों का कोड |
| `legalConsentLead` | By continuing, you agree to our  | आगे बढ़कर आप हमारी  |
| `termsOfService` | Terms of Service | सेवा की शर्तें |
| `legalAnd` |  and  |  और  |
| `privacyPolicy` | Privacy Policy | गोपनीयता नीति |
| `legalConsentTail` | . |  स्वीकार करते हैं। |
| `refundPolicy` | Refund Policy | रिफ़ंड नीति |
| `cancellationPolicy` | Cancellation Policy | रद्द करने की नीति |
| `logoLabel` | {app} logo | {app} का लोगो |
| `paywallUnlock` | Unlock {app} | {app} अनलॉक करें |
| `paywallFeaturePlan` | House floor plan | घर का नक्शा |
| `paywallFeatureCost` | Cost estimate | खर्चे का अंदाज़ा |
| `paywallFeatureShare` | Save and share | सेव करें और भेजें |
| `paywallFeatureCancel` | Cancel anytime | कभी भी रद्द करें |
| **MONEY** `paywallPayNow` | Pay Now {trial} | अभी {trial} का भुगतान करें |
| `paywallUpiSelect` | Select UPI App | UPI ऐप चुनें |
| `paywallUpiSheetTitle` | Pay with UPI AutoPay | UPI AutoPay से भुगतान करें |
| `payingWith` | Paying with | पेमेंट इससे |
| **MONEY** `autoPayMonth` | then {recurring}/month by UPI AutoPay · Cancel anytime | फिर {recurring}/महीना UPI AutoPay से · कभी भी रद्द करें |
| **MONEY** `autoPayWeek` | then {recurring}/week by UPI AutoPay · Cancel anytime | फिर {recurring}/हफ़्ता UPI AutoPay से · कभी भी रद्द करें |
| **MONEY** `priceLabelMonth` | {trial} today, then {recurring} a month | आज {trial}, फिर हर महीने {recurring} |
| **MONEY** `priceLabelWeek` | {trial} today, then {recurring} a week | आज {trial}, फिर हर हफ़्ते {recurring} |
| `paywallTestMode` | Test mode: no payment is taken. | टेस्ट मोड: कोई पैसा नहीं कटता। |
| `ratingLabel` | Rated {value} out of 5. {caption} | 5 में से {value} रेटिंग। {caption} |
| `previewVideoLabel` | Preview video | झलक वीडियो |
| `payOpeningUpi` | Opening your UPI app | आपका UPI ऐप खुल रहा है |
| `payOpeningApp` | Opening {app} | {app} खुल रहा है |
| `payConfirming` | Confirming your payment | आपके भुगतान की पुष्टि हो रही है |
| `payPreparing` | Getting your payment ready | आपका भुगतान तैयार हो रहा है |
| `payKeepOpen` | This takes a few seconds. Please keep the app open. | इसमें कुछ सेकंड लगते हैं। कृपया ऐप खुला रखें। |
| `noUpiApp` | No UPI app was found on this phone. Install PhonePe, Google Pay, Paytm or BHIM, then come back. | इस फ़ोन में कोई UPI ऐप नहीं मिला। PhonePe, Google Pay, Paytm या BHIM डालें, फिर वापस आएं। |
| `errNetwork` | We couldn't reach the server. | सर्वर से जुड़ नहीं पाए। |
| `errNetworkHint` | Check your connection and try again. | कनेक्शन देखकर दोबारा कोशिश करें। |
| `errTooMany` | Too many attempts. | बहुत बार कोशिश हो गई। |
| `errTooManyHint` | Wait a minute, then try again. | एक मिनट रुककर दोबारा कोशिश करें। |
| `errWrongCode` | That code isn't right, or it has expired. | यह कोड सही नहीं है, या इसकी समय-सीमा खत्म हो गई है। |
| `errWrongCodeHint` | Check the SMS, or ask for a new code. | SMS देखें, या नया कोड मंगाएं। |
| `errSignedOut` | You have been signed out. Sign in again. | आप लॉग आउट हो गए हैं। दोबारा लॉग इन करें। |
| `errCountry` | We can't send codes to this country yet. | इस देश में अभी कोड नहीं भेज सकते। |
| `errCountryHint` | Use an Indian mobile number. | भारत का मोबाइल नंबर डालें। |
| `errAlreadySubscribed` | Your subscription is already active. | आपका सब्सक्रिप्शन पहले से चालू है। |
| **MONEY** `errPlanChanged` | The price has changed. Please check it and try again. | कीमत बदल गई है। कृपया देखकर दोबारा कोशिश करें। |
| `errServer` | Something went wrong on our side. Try again. | हमारी तरफ़ से कुछ गड़बड़ हो गई। दोबारा कोशिश करें। |
| `errCodeHint` | Error code: {code} | एरर कोड: {code} |
| `errUpiUnavailable` | That UPI app couldn't be opened. | वह UPI ऐप नहीं खुल पाया। |
| `errUpiUnavailableHint` | Choose another UPI app. | कोई दूसरा UPI ऐप चुनें। |
| `errDeclined` | The payment didn't go through. | भुगतान नहीं हो पाया। |
| **MONEY** `errDeclinedHint` | Nothing was charged. Try again, or use another UPI app. | कोई पैसा नहीं कटा। दोबारा कोशिश करें, या दूसरा UPI ऐप इस्तेमाल करें। |
| `errPending` | We're still confirming your payment. | हम अभी भी आपके भुगतान की पुष्टि कर रहे हैं। |
| `errPendingHint` | This can take a minute. If the payment went through, you will be let in on your own. | इसमें एक मिनट लग सकता है। अगर भुगतान हो गया है, तो आप अपने-आप अंदर पहुंच जाएंगे। |
| **MONEY** `errSlowNetworkHint` | Check your connection and try again. Nothing was charged. | कनेक्शन देखकर दोबारा कोशिश करें। कोई पैसा नहीं कटा। |
| `errUnsupported` | Payments are not available on this device. | इस फ़ोन पर भुगतान उपलब्ध नहीं है। |
| `errGeneric` | Something went wrong. | कुछ गड़बड़ हो गई। |
| `profileTitle` | Profile | प्रोफ़ाइल |
| `account` | Account | अकाउंट |
| `aboutApp` | About {app} | {app} के बारे में |
| `aboutSubtitle` | Contact us, terms and policies | संपर्क करें, शर्तें और नीतियां |
| `logOut` | Log out | लॉग आउट |
| `logOutTitle` | Log out? | लॉग आउट करें? |
| `logOutBody` | Your plans and costs are saved with your number and will be here when you sign back in. | आपके नक्शे और खर्चे आपके नंबर के साथ सेव हैं, दोबारा लॉग इन करने पर यहीं मिलेंगे। |
| `signedIn` | Signed in | लॉग इन है |
| `callUs` | Call us | हमें कॉल करें |
| `emailUs` | Email us | हमें ईमेल करें |
| `appVersion` | Version {version} ({build}) | वर्शन {version} ({build}) |
| `houseTabHome` | Home | होम |
| `houseTabHistory` | History | हिस्ट्री |
| `houseHomeTitle` | House plan | घर का नक्शा |
| `houseHomeSubtitle` | Fill in your plot to get a plan and what it will cost | प्लॉट की जानकारी भरें, नक्शा और खर्चा पाएं |
| `houseSettings` | Settings | सेटिंग्स |
| `housePlansLeft` | {n, plural, =1{1 plan left today} other{{n} plans left today}} | {n, plural, =1{आज 1 नक्शा बाकी} other{आज {n} नक्शे बाकी}} |
| `houseNoPlansLeft` | Today's limit reached | आज की सीमा पूरी |
| `houseFieldPincode` | Where you are building (pincode) | निर्माण की जगह (पिनकोड) |
| `houseFieldWidth` | Width at the front | आगे की चौड़ाई |
| `houseFieldWidthHint` | Along the road | सड़क की तरफ़ |
| `houseFieldLength` | Depth of the plot | प्लॉट की गहराई |
| `houseFieldLengthHint` | From the road to the back | सड़क से पीछे तक |
| `houseFeet` | ft | ft |
| `houseFieldFloors` | How many floors | कितनी मंज़िल |
| `houseFieldQuality` | Build quality | निर्माण की क्वालिटी |
| `houseQualityBasic` | Basic | बेसिक |
| `houseQualityStandard` | Standard | स्टैंडर्ड |
| `houseQualityPremium` | Premium | प्रीमियम |
| `houseFieldScope` | What you are building | क्या बनवाना है |
| `houseScopeFull` | Whole house | पूरा घर |
| `houseScopeStructure` | Structure only | सिर्फ़ ढांचा |
| `houseScopeFinishing` | Finishing only | सिर्फ़ फ़िनिशिंग |
| `houseMakeNaksha` | Make the house plan | घर का नक्शा बनाएं |
| `houseGetKharcha` | Get the building cost | बनाने का खर्चा जानें |
| `housePincodeError` | Enter a valid 6-digit pincode | 6 अंकों का सही पिनकोड लिखें |
| `houseSideError` | Enter a whole number from 10 to 200 | 10 से 200 के बीच पूरा नंबर लिखें |
| `houseMakingNakshaTitle` | Your house plan is being made… | आपके घर का नक्शा बन रहा है… |
| `houseMakingNakshaStep1` | Reading the size of the plot | प्लॉट का नाप देखा जा रहा है |
| `houseMakingNakshaStep2` | Choosing the rooms | कमरे चुने जा रहे हैं |
| `houseMakingNakshaStep3` | Fitting the rooms to the plot | कमरे प्लॉट में बिठाए जा रहे हैं |
| `houseMakingNakshaStep4` | Placing the doors | दरवाज़े लगाए जा रहे हैं |
| `houseMakingKharchaTitle` | Working out the cost… | खर्चा निकाला जा रहा है… |
| `houseMakingKharchaStep1` | Working out the built-up area | कुल एरिया निकाला जा रहा है |
| `houseMakingKharchaStep2` | Applying the rate | रेट लगाया जा रहा है |
| `houseMakingKharchaStep3` | Splitting the cost into heads | हिसाब बांटा जा रहा है |
| `houseMakingNote` | This can take about a minute. Please keep the screen open. | इसमें करीब एक मिनट लग सकता है। स्क्रीन खुली रखें। |
| `houseNaksha` | Plan | नक्शा |
| `houseKharcha` | Cost | खर्चा |
| `houseFloor0` | Ground floor | ग्राउंड फ़्लोर |
| `houseFloor1` | First floor | पहली मंज़िल |
| `houseFloor2` | Second floor | दूसरी मंज़िल |
| `houseFloor3` | Third floor | तीसरी मंज़िल |
| `houseFloorAbove` | Floor {n} | मंज़िल {n} |
| `houseRoad` | ROAD | सड़क |
| `houseChange` | Another design | दूसरा डिज़ाइन |
| `houseUsesOnePlan` | Uses 1 of today's plans | आज का 1 नक्शा लगेगा |
| `houseGetKharchaForThis` | Get the cost of building this | इसे बनाने का खर्चा जानें |
| `houseMakeNakshaForThis` | Make the plan for this | इसका नक्शा बनाएं |
| `houseViewNaksha` | View plan | नक्शा देखें |
| `houseViewKharcha` | View cost | खर्चा देखें |
| `houseShare` | Share | भेजें |
| `houseShareCaption` | Made with {app} | {app} से बनाया गया |
| `houseNoNakshaYet` | The plan for this plot has not been made yet | इस प्लॉट का नक्शा अभी नहीं बना |
| `houseNoKharchaYet` | The cost for this plot has not been worked out yet | इस प्लॉट का खर्चा अभी नहीं निकला |
| `houseNakshaInProgress` | In progress… | बन रहा है… |
| `houseNakshaFailed` | The plan could not be made. Please try again. | नक्शा अभी नहीं बन पाया। दोबारा कोशिश करें। |
| `houseConceptNote` | This is a first sketch, to get ideas from. Have an engineer or architect check it before you build. | यह एक शुरुआती नक्शा है, आइडिया के लिए। बनवाने से पहले इंजीनियर या आर्किटेक्ट से ज़रूर पास कराएं। |
| `houseEstimate` | Estimated cost | अंदाज़न खर्चा |
| `houseEstimateRange` | Between {low} and {high} | {low} से {high} के बीच |
| **MONEY** `houseEstimateNote` | This is an estimate, not a quotation. The real cost depends on the place, material prices and your contractor. | यह सिर्फ़ अंदाज़ा है, कोटेशन नहीं। असली खर्चा जगह, सामान के भाव और ठेकेदार के हिसाब से बदलेगा। |
| `houseStatArea` | Built-up area | कुल एरिया |
| `houseStatRate` | Rate | रेट |
| `houseStatFloors` | Floors | मंज़िलें |
| `houseBreakdown` | Where the money goes | खर्चा कहां-कहां |
| `houseSqft` | sq ft | वर्ग फ़ुट |
| `housePerSqft` | per sq ft | प्रति वर्ग फ़ुट |
| `houseLakh` | lakh | लाख |
| `houseCrore` | crore | करोड़ |
| `houseThousand` | thousand | हज़ार |
| `houseCostCement` | Cement | सीमेंट |
| `houseCostSteel` | Steel | सरिया (स्टील) |
| `houseCostSand` | Sand and aggregate | रेत और गिट्टी |
| `houseCostBricks` | Bricks / blocks | ईंट / ब्लॉक |
| `houseCostLabour` | Labour | मज़दूरी |
| `houseCostFlooring` | Flooring and tiles | फ़र्श और टाइल्स |
| `houseCostDoorsWindows` | Doors and windows | दरवाज़े और खिड़कियां |
| `houseCostElectrical` | Electrical | बिजली का काम |
| `houseCostPlumbing` | Plumbing and sanitary | प्लंबिंग और सैनिटरी |
| `houseCostPaint` | Putty and paint | पुट्टी और पेंट |
| `houseRoomLiving` | Living | बैठक |
| `houseRoomDining` | Dining | भोजन कक्ष |
| `houseRoomKitchen` | Kitchen | रसोई |
| `houseRoomBedroom` | Bedroom | बेडरूम |
| `houseRoomMasterBedroom` | Master bedroom | मास्टर बेडरूम |
| `houseRoomToilet` | Toilet | शौचालय |
| `houseRoomPooja` | Pooja | पूजा |
| `houseRoomParking` | Parking | पार्किंग |
| `houseRoomStore` | Store | स्टोर |
| `houseRoomUtility` | Utility | धुलाई |
| `houseRoomBalcony` | Balcony | बालकनी |
| `houseRoomStudy` | Study | स्टडी |
| `houseRoomLounge` | Lounge | लाउंज |
| `houseRoomShop` | Shop | दुकान |
| `houseRoomStairs` | Stairs | सीढ़ी |
| `houseRoomOther` | Room | कमरा |
| `houseHistoryTitle` | History | हिस्ट्री |
| `houseHistorySubtitle` | Your saved plans and costs | आपके बनाए नक्शे और खर्चे |
| `houseHistoryEmptyTitle` | Nothing here yet | अभी यहां कुछ नहीं है |
| `houseHistoryEmptyBody` | Plans and costs you make will be saved here. | आप जो नक्शे और खर्चे बनाएंगे, वे यहां रहेंगे। |
| `houseHistoryError` | Your history could not be opened | हिस्ट्री अभी नहीं खुल पाई |
| `houseToday` | Today | आज |
| `houseErrorDailyLimit` | You have reached today's limit. Come back tomorrow. | आज की सीमा पूरी हो गई। कल फिर बनाएं। |
| `houseErrorChangesUnavailable` | Changing a design is not available right now. | डिज़ाइन बदलना अभी उपलब्ध नहीं है। |
| `houseErrorChangesFailed` | The change could not be made just now. Your plan was given back; try again in a little while. | अभी बदलाव नहीं हो पाया। आपका नक्शा वापस कर दिया गया है, थोड़ी देर में फिर कोशिश करें। |
| `houseErrorChangesNotApplied` | That change could not be made to the plan. Say plainly which rooms to change and try again. | यह बदलाव नक्शे में नहीं हो पाया। कमरों के बारे में साफ़ लिखकर दोबारा बताएं। |
| `houseErrorFailed` | It could not be made right now. Please try again. | अभी नहीं बन पाया। दोबारा कोशिश करें। |
| `houseErrorNetwork` | No internet. Check your connection and try again. | इंटरनेट नहीं मिल रहा। कनेक्शन देखकर दोबारा कोशिश करें। |
| `houseErrorSignedOut` | You have been signed out. Sign in again. | आप लॉग आउट हो गए हैं। दोबारा लॉग इन करें। |
| `houseErrorSubscriptionRequired` | You need a subscription to make plans and costs. | नक्शा और खर्चा बनाने के लिए सब्सक्रिप्शन चाहिए। |
| `house3dTab` | 3D | 3D |
| `house3dInside` | Inside | अंदर से |
| `house3dOutside` | Outside | बाहर से |
| `house3dAllFloors` | All | सभी |
| `house3dHint` | Drag to turn · pinch to zoom | घुमाने के लिए उंगली से खींचें · ज़ूम के लिए दो उंगलियों से फैलाएं |
| `house3dLabel` | 3D model of the house | घर का 3D मॉडल |
| `housePackButton` | Share house pack (PDF) | घर का पैक (PDF) भेजें |
| `housePackMaking` | Making your house pack… | आपके घर का पैक बन रहा है… |
| `housePackFailed` | The house pack could not be made. Please try again. | घर का पैक नहीं बन पाया। कृपया फिर कोशिश करें। |
| `housePackTitle` | House pack | घर का पैक |
| `housePackSubtitle` | Plan, 3D views and cost of your house, to show your builder or mistri. | आपके घर का नक्शा, 3D तस्वीरें और खर्चा — अपने ठेकेदार या मिस्त्री को दिखाने के लिए। |
| `housePackPincode` | Pincode | पिनकोड |
| `housePackPlotSize` | Plot size | प्लॉट का साइज़ |
| `housePackDate` | Date | तारीख |
| `housePackFront` | Outside, from the road | बाहर से, सड़क की तरफ़ से |
| `housePackMoreSides` | Outside, from two more sides | बाहर से, दो और तरफ़ से |
| `housePackBackLeft` | From the back, left | पीछे, बाईं ओर से |
| `housePackRight` | From the right | दाईं ओर से |
| `housePackInside` | Inside, in 3D | अंदर से, 3D में |
| `housePackRooms` | Rooms | कमरे |
| `housePackRoom` | Room | कमरा |
| `housePackSize` | Size | साइज़ |
| `housePackArea` | Area | क्षेत्रफल |
| `housePackNoCost` | Cost: not worked out yet. Open the Cost tab in the app to get it. | खर्चा: अभी नहीं निकाला गया। ऐप में खर्चा टैब खोलकर निकालें। |
| `housePackPage` | Page {n} of {total} | पेज {n} / {total} |
| `houseChoicesTitle` | Your choices | आपकी पसंद |
| `houseChoiceAuto` | Auto | अपने-आप |
| `houseChoiceBedrooms` | Bedrooms | बेडरूम |
| `houseChoiceToilets` | Toilets | टॉयलेट |
| `houseToiletCommon` | Common only | सिर्फ़ कॉमन |
| `houseToiletOneAttached` | One attached | एक अटैच्ड |
| `houseToiletAllAttached` | All attached | सभी अटैच्ड |
| `houseChoiceParking` | Parking | पार्किंग |
| `houseParkingNone` | None | नहीं |
| `houseParkingBike` | Bike | बाइक |
| `houseParkingCar1` | 1 car | 1 कार |
| `houseParkingCar2` | 2 cars | 2 कार |
| `houseChoiceFacing` | Which side is the road? | सड़क किस दिशा में है? |
| `houseFacingN` | North | उत्तर |
| `houseFacingE` | East | पूर्व |
| `houseFacingS` | South | दक्षिण |
| `houseFacingW` | West | पश्चिम |
| `houseChoiceAlso` | Also want | और चाहिए |
| `houseChoiceVastu` | Follow Vastu | वास्तु के अनुसार |
| `houseChangeChoices` | Change choices | पसंद बदलें |
| `houseChoicesSheetTitle` | Change your choices | अपनी पसंद बदलें |
| `houseChoicesSheetConfirm` | Make new plan | नया नक्शा बनाएं |
| `houseDesignOf` | Design {n} of {total} | डिज़ाइन {n} / {total} |
| `houseNoteBedroomsShort` | Fewer bedrooms than you asked for fit on this plot. | इस प्लॉट पर आपके मांगे से कम बेडरूम बन पाए। |
| `houseNoteRoomDropped` | There was no room for: {room} | इसके लिए जगह नहीं बची: {room} |
| `houseNoteParkingReduced` | Less parking than you asked for fits on this plot. | इस प्लॉट पर मांगी से कम पार्किंग बन पाई। |
| `houseNoteVastu` | Vastu could not be followed for: {rule} | वास्तु का यह नियम नहीं माना जा सका: {rule} |
| `houseVastuKitchenSe` | kitchen in the south-east | रसोई दक्षिण-पूर्व में |
| `houseVastuMasterSw` | master bedroom in the south-west | मास्टर बेडरूम दक्षिण-पश्चिम में |
| `houseVastuPoojaNe` | pooja room in the north-east | पूजा घर उत्तर-पूर्व में |
| `houseVastuNoToiletNe` | no toilet in the north-east | उत्तर-पूर्व में टॉयलेट नहीं |
| `houseVastuStairsSw` | stairs in the south or west | सीढ़ी दक्षिण या पश्चिम में |
| `houseNoteNoPassage` | The plot is too narrow for a passage: the rooms open into each other. | प्लॉट गलियारे के लिए बहुत संकरा है: कमरे एक-दूसरे में खुलते हैं। |
| `houseNoteUpperUnplanned` | The plot is too small for stairs: the floors above are left open. | प्लॉट सीढ़ी के लिए बहुत छोटा है: ऊपर की मंज़िलें खुली छोड़ी गई हैं। |
| `houseRoomPassage` | Passage | गलियारा |
| `houseRoomPorch` | Porch | पोर्च |
| `houseRoomDress` | Dressing | ड्रेसिंग |
| `houseRoomOpenSpace` | Open space | खुली जगह |
| `houseRoomGarden` | Garden | बगीचा |
| `houseRoomTerrace` | Terrace | छत |
| `housePoojaRoom` | Pooja room | पूजा घर |
| `otpChange` | Change | बदलें |
| `otpAutoFill` | We fill it in for you when the SMS arrives | SMS आते ही कोड अपने-आप भर जाएगा |
| `otpNotReceived` | Didn’t get it? | कोड नहीं मिला? |
| `signInHeadline` | Your house plan, ready in a minute | आपके घर का नक्शा, एक मिनट में तैयार |
| `signInPitch` | Plan, 3D model and building cost for your plot. Made for Indian homes. | आपके प्लॉट का नक्शा, 3D मॉडल और बनाने का खर्च। भारतीय घरों के लिए। |
| `signInTile3d` | 3D model | 3D मॉडल |
| `houseSectionPlot` | 1 · Your plot | 1 · आपका प्लॉट |
| `houseSectionHome` | 2 · Your home | 2 · आपका घर |
| `houseMoreOptions` | More options · toilets, quality | और विकल्प · टॉयलेट, क्वालिटी |
| `houseFewerOptions` | Fewer options | कम विकल्प |
| `housePackCardTitle` | House pack for your builder | आपके मिस्त्री/ठेकेदार के लिए घर का पैक |
| `housePackCardBody` | Plan, 3D views and cost in one PDF | नक्शा, 3D तस्वीरें और खर्चा, एक PDF में |
| `housePackCardSend` | Send | भेजें |
| `paywallPerkPlan` | Floor plan in your language | आपकी भाषा में घर का नक्शा |
| `paywallPerk3d` | 3D model to share | शेयर करने के लिए 3D मॉडल |
| `paywallPerkPack` | Cost and a PDF for your builder | खर्चा और ठेकेदार के लिए PDF |
| `profileSignedInWith` | Signed in with your mobile number | आपके मोबाइल नंबर से साइन इन |
| `profilePremium` | Premium | प्रीमियम |
| `profilePlansLeftLabel` | {n, plural, =1{plan left today} other{plans left today}} | {n, plural, other{आज बचे नक्शे}} |
| `profilePlotsSavedLabel` | {n, plural, =1{plot saved} other{plots saved}} | {n, plural, other{सेव किए प्लॉट}} |
| `profileHelp` | Help: call or WhatsApp | मदद: कॉल या WhatsApp |
| `profileWhatsApp` | WhatsApp | WhatsApp |
| `profilePolicies` | Terms and policies | नियम और नीतियाँ |

## Hinglish (`hinglish`, `app_hi_Latn.arb`)

| Key | English | Hinglish |
|-----|---------|----------|
| `continueLabel` | Continue | Aage badhein |
| `cancel` | Cancel | Rehne dein |
| `close` | Close | Band karein |
| `retry` | Try again | Dobara koshish karein |
| `languageTitle` | Choose your language | Apni bhasha chunein |
| `languageSubtitle` | अपनी भाषा चुनें | Choose your language |
| `language` | Language | Bhasha |
| `bootstrapFailed` | {app} couldn't start | {app} shuru nahi ho paya |
| `phoneWelcome` | Welcome to {app} | {app} mein aapka swagat hai |
| `phoneSubtitle` | Enter your mobile number to sign in or create your account. | Sign in karne ya naya account banane ke liye apna mobile number daalein. |
| `phoneLabel` | Mobile number | Mobile number |
| `phoneTestMode` | Test mode: no SMS is sent. | Test mode: koi SMS nahi bheja jaata. |
| `sendCode` | Send code | Code bhejein |
| `phoneSmsNote` | We'll send a 6-digit code by SMS. | Hum SMS se 6 digit ka code bhejenge. |
| `phoneEmpty` | Enter your mobile number. | Apna mobile number daalein. |
| `phoneInvalidIndia` | Enter a valid 10-digit mobile number. | Sahi 10 digit ka mobile number daalein. |
| `phoneInvalidOther` | Enter a valid mobile number. | Sahi mobile number daalein. |
| `countryLabel` | Country: {country}, +{code} | Desh: {country}, +{code} |
| `countryTitle` | Choose your country | Apna desh chunein |
| `countrySearchHint` | Search country or code | Desh ya code dhoondhein |
| `countryNoMatch` | No country matches "{query}". | "{query}" se koi desh nahi mila. |
| `changeNumber` | Change number | Number badlein |
| `otpTitle` | Enter the code | Code daalein |
| `otpSentTo` | Sent by SMS to {phone} | {phone} par SMS se bheja gaya |
| `otpResendIn` | Resend code in {time} | {time} mein dobara bhejein |
| `otpResend` | Resend code | Code dobara bhejein |
| `otpTestMode` | Test mode: no SMS is sent. The code is {code}. | Test mode: koi SMS nahi bheja jaata. Code {code} hai. |
| `verify` | Verify | Verify karein |
| `otpFieldLabel` | 6-digit code | 6 digit ka code |
| `legalConsentLead` | By continuing, you agree to our  | Aage badhkar aap hamari  |
| `termsOfService` | Terms of Service | Terms of Service |
| `legalAnd` |  and  |  aur  |
| `privacyPolicy` | Privacy Policy | Privacy Policy |
| `legalConsentTail` | . |  sweekar karte hain. |
| `refundPolicy` | Refund Policy | Refund Policy |
| `cancellationPolicy` | Cancellation Policy | Cancellation Policy |
| `logoLabel` | {app} logo | {app} ka logo |
| `paywallUnlock` | Unlock {app} | {app} unlock karein |
| `paywallFeaturePlan` | House floor plan | Ghar ka naksha |
| `paywallFeatureCost` | Cost estimate | Kharche ka andaza |
| `paywallFeatureShare` | Save and share | Save karein aur bhejein |
| `paywallFeatureCancel` | Cancel anytime | Kabhi bhi cancel karein |
| **MONEY** `paywallPayNow` | Pay Now {trial} | Abhi {trial} pay karein |
| `paywallUpiSelect` | Select UPI App | UPI app chunein |
| `paywallUpiSheetTitle` | Pay with UPI AutoPay | UPI AutoPay se payment karein |
| `payingWith` | Paying with | Payment isse |
| **MONEY** `autoPayMonth` | then {recurring}/month by UPI AutoPay · Cancel anytime | Phir {recurring}/mahina UPI AutoPay se · Kabhi bhi cancel karein |
| **MONEY** `autoPayWeek` | then {recurring}/week by UPI AutoPay · Cancel anytime | Phir {recurring}/hafta UPI AutoPay se · Kabhi bhi cancel karein |
| **MONEY** `priceLabelMonth` | {trial} today, then {recurring} a month | Aaj {trial}, phir har mahine {recurring} |
| **MONEY** `priceLabelWeek` | {trial} today, then {recurring} a week | Aaj {trial}, phir har hafte {recurring} |
| `paywallTestMode` | Test mode: no payment is taken. | Test mode: koi paisa nahi katta. |
| `ratingLabel` | Rated {value} out of 5. {caption} | 5 mein se {value} rating. {caption} |
| `previewVideoLabel` | Preview video | Preview video |
| `payOpeningUpi` | Opening your UPI app | Aapka UPI app khul raha hai |
| `payOpeningApp` | Opening {app} | {app} khul raha hai |
| `payConfirming` | Confirming your payment | Aapke payment ki pushti ho rahi hai |
| `payPreparing` | Getting your payment ready | Aapka payment taiyaar ho raha hai |
| `payKeepOpen` | This takes a few seconds. Please keep the app open. | Ismein kuch second lagte hain. Kripya app khula rakhein. |
| `noUpiApp` | No UPI app was found on this phone. Install PhonePe, Google Pay, Paytm or BHIM, then come back. | Is phone mein koi UPI app nahi mila. PhonePe, Google Pay, Paytm ya BHIM daalein, phir wapas aayein. |
| `errNetwork` | We couldn't reach the server. | Server se jud nahi paaye. |
| `errNetworkHint` | Check your connection and try again. | Connection check karke dobara koshish karein. |
| `errTooMany` | Too many attempts. | Bahut baar koshish ho gayi. |
| `errTooManyHint` | Wait a minute, then try again. | Ek minute rukkar dobara koshish karein. |
| `errWrongCode` | That code isn't right, or it has expired. | Yeh code sahi nahi hai, ya iski samay-seema khatam ho gayi hai. |
| `errWrongCodeHint` | Check the SMS, or ask for a new code. | SMS dekhein, ya naya code mangaayein. |
| `errSignedOut` | You have been signed out. Sign in again. | Aap log out ho gaye hain. Dobara log in karein. |
| `errCountry` | We can't send codes to this country yet. | Is desh mein abhi code nahi bhej sakte. |
| `errCountryHint` | Use an Indian mobile number. | Bharat ka mobile number daalein. |
| `errAlreadySubscribed` | Your subscription is already active. | Aapka subscription pehle se chalu hai. |
| **MONEY** `errPlanChanged` | The price has changed. Please check it and try again. | Keemat badal gayi hai. Kripya dekhkar dobara koshish karein. |
| `errServer` | Something went wrong on our side. Try again. | Hamari taraf se kuch gadbad ho gayi. Dobara koshish karein. |
| `errCodeHint` | Error code: {code} | Error code: {code} |
| `errUpiUnavailable` | That UPI app couldn't be opened. | Woh UPI app nahi khul paya. |
| `errUpiUnavailableHint` | Choose another UPI app. | Koi doosra UPI app chunein. |
| `errDeclined` | The payment didn't go through. | Payment nahi ho paya. |
| **MONEY** `errDeclinedHint` | Nothing was charged. Try again, or use another UPI app. | Koi paisa nahi kata. Dobara koshish karein, ya doosra UPI app use karein. |
| `errPending` | We're still confirming your payment. | Hum abhi bhi aapke payment ki pushti kar rahe hain. |
| `errPendingHint` | This can take a minute. If the payment went through, you will be let in on your own. | Ismein ek minute lag sakta hai. Agar payment ho gaya hai, to aap apne-aap andar pahunch jaayenge. |
| **MONEY** `errSlowNetworkHint` | Check your connection and try again. Nothing was charged. | Connection check karke dobara koshish karein. Koi paisa nahi kata. |
| `errUnsupported` | Payments are not available on this device. | Is phone par payment uplabdh nahi hai. |
| `errGeneric` | Something went wrong. | Kuch gadbad ho gayi. |
| `profileTitle` | Profile | Profile |
| `account` | Account | Account |
| `aboutApp` | About {app} | {app} ke baare mein |
| `aboutSubtitle` | Contact us, terms and policies | Sampark karein, terms aur policies |
| `logOut` | Log out | Log out |
| `logOutTitle` | Log out? | Log out karein? |
| `logOutBody` | Your plans and costs are saved with your number and will be here when you sign back in. | Aapke naksha aur kharche aapke number ke saath save hain, dobara log in karne par yahin milenge. |
| `signedIn` | Signed in | Log in hai |
| `callUs` | Call us | Humein call karein |
| `emailUs` | Email us | Humein email karein |
| `appVersion` | Version {version} ({build}) | Version {version} ({build}) |
| `houseTabHome` | Home | Home |
| `houseTabHistory` | History | History |
| `houseHomeTitle` | House plan | Ghar ka naksha |
| `houseHomeSubtitle` | Fill in your plot to get a plan and what it will cost | Plot ki jaankari bharein, naksha aur kharcha paayein |
| `houseSettings` | Settings | Settings |
| `housePlansLeft` | {n, plural, =1{1 plan left today} other{{n} plans left today}} | {n, plural, =1{Aaj 1 naksha baaki} other{Aaj {n} naksha baaki}} |
| `houseNoPlansLeft` | Today's limit reached | Aaj ki seema poori |
| `houseFieldPincode` | Where you are building (pincode) | Nirmaan ki jagah (pincode) |
| `houseFieldWidth` | Width at the front | Aage ki chaudai |
| `houseFieldWidthHint` | Along the road | Sadak ki taraf |
| `houseFieldLength` | Depth of the plot | Plot ki gehraai |
| `houseFieldLengthHint` | From the road to the back | Sadak se peeche tak |
| `houseFeet` | ft | ft |
| `houseFieldFloors` | How many floors | Kitni manzil |
| `houseFieldQuality` | Build quality | Nirmaan ki quality |
| `houseQualityBasic` | Basic | Basic |
| `houseQualityStandard` | Standard | Standard |
| `houseQualityPremium` | Premium | Premium |
| `houseFieldScope` | What you are building | Kya banwana hai |
| `houseScopeFull` | Whole house | Poora ghar |
| `houseScopeStructure` | Structure only | Sirf dhaancha |
| `houseScopeFinishing` | Finishing only | Sirf finishing |
| `houseMakeNaksha` | Make the house plan | Ghar ka naksha banayein |
| `houseGetKharcha` | Get the building cost | Banane ka kharcha jaanein |
| `housePincodeError` | Enter a valid 6-digit pincode | 6 digit ka sahi pincode likhein |
| `houseSideError` | Enter a whole number from 10 to 200 | 10 se 200 ke beech poora number likhein |
| `houseMakingNakshaTitle` | Your house plan is being made… | Aapke ghar ka naksha ban raha hai… |
| `houseMakingNakshaStep1` | Reading the size of the plot | Plot ka naap dekha ja raha hai |
| `houseMakingNakshaStep2` | Choosing the rooms | Kamre chune ja rahe hain |
| `houseMakingNakshaStep3` | Fitting the rooms to the plot | Kamre plot mein bithaaye ja rahe hain |
| `houseMakingNakshaStep4` | Placing the doors | Darwaze lagaaye ja rahe hain |
| `houseMakingKharchaTitle` | Working out the cost… | Kharcha nikaala ja raha hai… |
| `houseMakingKharchaStep1` | Working out the built-up area | Kul area nikaala ja raha hai |
| `houseMakingKharchaStep2` | Applying the rate | Rate lagaaya ja raha hai |
| `houseMakingKharchaStep3` | Splitting the cost into heads | Hisaab baanta ja raha hai |
| `houseMakingNote` | This can take about a minute. Please keep the screen open. | Ismein kareeb ek minute lag sakta hai. Screen khuli rakhein. |
| `houseNaksha` | Plan | Naksha |
| `houseKharcha` | Cost | Kharcha |
| `houseFloor0` | Ground floor | Ground floor |
| `houseFloor1` | First floor | Pehli manzil |
| `houseFloor2` | Second floor | Doosri manzil |
| `houseFloor3` | Third floor | Teesri manzil |
| `houseFloorAbove` | Floor {n} | Manzil {n} |
| `houseRoad` | ROAD | SADAK |
| `houseChange` | Another design | Doosra design |
| `houseUsesOnePlan` | Uses 1 of today's plans | Aaj ka 1 naksha lagega |
| `houseGetKharchaForThis` | Get the cost of building this | Ise banane ka kharcha jaanein |
| `houseMakeNakshaForThis` | Make the plan for this | Iska naksha banayein |
| `houseViewNaksha` | View plan | Naksha dekhein |
| `houseViewKharcha` | View cost | Kharcha dekhein |
| `houseShare` | Share | Bhejein |
| `houseShareCaption` | Made with {app} | {app} se banaya gaya |
| `houseNoNakshaYet` | The plan for this plot has not been made yet | Is plot ka naksha abhi nahi bana |
| `houseNoKharchaYet` | The cost for this plot has not been worked out yet | Is plot ka kharcha abhi nahi nikla |
| `houseNakshaInProgress` | In progress… | Ban raha hai… |
| `houseNakshaFailed` | The plan could not be made. Please try again. | Naksha abhi nahi ban paya. Dobara koshish karein. |
| `houseConceptNote` | This is a first sketch, to get ideas from. Have an engineer or architect check it before you build. | Yeh ek shuruaati naksha hai, idea ke liye. Banwane se pehle engineer ya architect se zaroor pass karaayein. |
| `houseEstimate` | Estimated cost | Andazan kharcha |
| `houseEstimateRange` | Between {low} and {high} | {low} se {high} ke beech |
| **MONEY** `houseEstimateNote` | This is an estimate, not a quotation. The real cost depends on the place, material prices and your contractor. | Yeh sirf andaza hai, quotation nahi. Asli kharcha jagah, saamaan ke bhaav aur thekedaar ke hisaab se badlega. |
| `houseStatArea` | Built-up area | Kul area |
| `houseStatRate` | Rate | Rate |
| `houseStatFloors` | Floors | Manzilein |
| `houseBreakdown` | Where the money goes | Kharcha kahan-kahan |
| `houseSqft` | sq ft | sq ft |
| `housePerSqft` | per sq ft | prati sq ft |
| `houseLakh` | lakh | lakh |
| `houseCrore` | crore | crore |
| `houseThousand` | thousand | hazaar |
| `houseCostCement` | Cement | Cement |
| `houseCostSteel` | Steel | Sariya (steel) |
| `houseCostSand` | Sand and aggregate | Ret aur gitti |
| `houseCostBricks` | Bricks / blocks | Eent / block |
| `houseCostLabour` | Labour | Mazdoori |
| `houseCostFlooring` | Flooring and tiles | Farsh aur tiles |
| `houseCostDoorsWindows` | Doors and windows | Darwaze aur khidkiyan |
| `houseCostElectrical` | Electrical | Bijli ka kaam |
| `houseCostPlumbing` | Plumbing and sanitary | Plumbing aur sanitary |
| `houseCostPaint` | Putty and paint | Putty aur paint |
| `houseRoomLiving` | Living | Baithak |
| `houseRoomDining` | Dining | Dining |
| `houseRoomKitchen` | Kitchen | Rasoi |
| `houseRoomBedroom` | Bedroom | Bedroom |
| `houseRoomMasterBedroom` | Master bedroom | Master bedroom |
| `houseRoomToilet` | Toilet | Toilet |
| `houseRoomPooja` | Pooja | Pooja |
| `houseRoomParking` | Parking | Parking |
| `houseRoomStore` | Store | Store |
| `houseRoomUtility` | Utility | Dhulai |
| `houseRoomBalcony` | Balcony | Balcony |
| `houseRoomStudy` | Study | Study |
| `houseRoomLounge` | Lounge | Lounge |
| `houseRoomShop` | Shop | Dukaan |
| `houseRoomStairs` | Stairs | Seedhi |
| `houseRoomOther` | Room | Kamra |
| `houseHistoryTitle` | History | History |
| `houseHistorySubtitle` | Your saved plans and costs | Aapke banaaye naksha aur kharche |
| `houseHistoryEmptyTitle` | Nothing here yet | Abhi yahan kuch nahi hai |
| `houseHistoryEmptyBody` | Plans and costs you make will be saved here. | Aap jo naksha aur kharche banayenge, woh yahan rahenge. |
| `houseHistoryError` | Your history could not be opened | History abhi nahi khul paayi |
| `houseToday` | Today | Aaj |
| `houseErrorDailyLimit` | You have reached today's limit. Come back tomorrow. | Aaj ki seema poori ho gayi. Kal phir banayein. |
| `houseErrorChangesUnavailable` | Changing a design is not available right now. | Design badalna abhi uplabdh nahi hai. |
| `houseErrorChangesFailed` | The change could not be made just now. Your plan was given back; try again in a little while. | Abhi badlaav nahi ho paya. Aapka naksha wapas kar diya gaya hai, thodi der mein phir koshish karein. |
| `houseErrorChangesNotApplied` | That change could not be made to the plan. Say plainly which rooms to change and try again. | Yeh badlaav nakshe mein nahi ho paya. Kamron ke baare mein saaf likhkar dobara bataayein. |
| `houseErrorFailed` | It could not be made right now. Please try again. | Abhi nahi ban paya. Dobara koshish karein. |
| `houseErrorNetwork` | No internet. Check your connection and try again. | Internet nahi mil raha. Connection check karke dobara koshish karein. |
| `houseErrorSignedOut` | You have been signed out. Sign in again. | Aap log out ho gaye hain. Dobara log in karein. |
| `houseErrorSubscriptionRequired` | You need a subscription to make plans and costs. | Naksha aur kharcha banane ke liye subscription chahiye. |
| `house3dTab` | 3D | 3D |
| `house3dInside` | Inside | Andar se |
| `house3dOutside` | Outside | Bahar se |
| `house3dAllFloors` | All | Sab |
| `house3dHint` | Drag to turn · pinch to zoom | Ghumane ke liye ungli se kheenchein · zoom ke liye do ungliyon se failayein |
| `house3dLabel` | 3D model of the house | Ghar ka 3D model |
| `housePackButton` | Share house pack (PDF) | House pack (PDF) bhejein |
| `housePackMaking` | Making your house pack… | Aapka house pack ban raha hai… |
| `housePackFailed` | The house pack could not be made. Please try again. | House pack nahi ban paaya. Kripya phir koshish karein. |
| `housePackTitle` | House pack | House pack |
| `housePackSubtitle` | Plan, 3D views and cost of your house, to show your builder or mistri. | Aapke ghar ka naksha, 3D photos aur kharcha — apne thekedar ya mistri ko dikhane ke liye. |
| `housePackPincode` | Pincode | Pincode |
| `housePackPlotSize` | Plot size | Plot ka size |
| `housePackDate` | Date | Tareekh |
| `housePackFront` | Outside, from the road | Bahar se, sadak ki taraf se |
| `housePackMoreSides` | Outside, from two more sides | Bahar se, do aur taraf se |
| `housePackBackLeft` | From the back, left | Peeche, baayein se |
| `housePackRight` | From the right | Daayein se |
| `housePackInside` | Inside, in 3D | Andar se, 3D mein |
| `housePackRooms` | Rooms | Kamre |
| `housePackRoom` | Room | Kamra |
| `housePackSize` | Size | Size |
| `housePackArea` | Area | Area |
| `housePackNoCost` | Cost: not worked out yet. Open the Cost tab in the app to get it. | Kharcha: abhi nahi nikala gaya. App mein Kharcha tab kholkar nikalein. |
| `housePackPage` | Page {n} of {total} | Page {n} / {total} |
| `houseChoicesTitle` | Your choices | Aapki pasand |
| `houseChoiceAuto` | Auto | Auto |
| `houseChoiceBedrooms` | Bedrooms | Bedroom |
| `houseChoiceToilets` | Toilets | Toilet |
| `houseToiletCommon` | Common only | Sirf common |
| `houseToiletOneAttached` | One attached | Ek attached |
| `houseToiletAllAttached` | All attached | Sab attached |
| `houseChoiceParking` | Parking | Parking |
| `houseParkingNone` | None | Nahi |
| `houseParkingBike` | Bike | Bike |
| `houseParkingCar1` | 1 car | 1 car |
| `houseParkingCar2` | 2 cars | 2 car |
| `houseChoiceFacing` | Which side is the road? | Road kis disha mein hai? |
| `houseFacingN` | North | North |
| `houseFacingE` | East | East |
| `houseFacingS` | South | South |
| `houseFacingW` | West | West |
| `houseChoiceAlso` | Also want | Aur chahiye |
| `houseChoiceVastu` | Follow Vastu | Vastu ke hisaab se |
| `houseChangeChoices` | Change choices | Pasand badlein |
| `houseChoicesSheetTitle` | Change your choices | Apni pasand badlein |
| `houseChoicesSheetConfirm` | Make new plan | Naya naksha banayein |
| `houseDesignOf` | Design {n} of {total} | Design {n} / {total} |
| `houseNoteBedroomsShort` | Fewer bedrooms than you asked for fit on this plot. | Is plot par aapke maange se kam bedroom ban paaye. |
| `houseNoteRoomDropped` | There was no room for: {room} | Iske liye jagah nahi bachi: {room} |
| `houseNoteParkingReduced` | Less parking than you asked for fits on this plot. | Is plot par maangi se kam parking ban paayi. |
| `houseNoteVastu` | Vastu could not be followed for: {rule} | Vastu ka yeh niyam nahi maana ja saka: {rule} |
| `houseVastuKitchenSe` | kitchen in the south-east | kitchen south-east mein |
| `houseVastuMasterSw` | master bedroom in the south-west | master bedroom south-west mein |
| `houseVastuPoojaNe` | pooja room in the north-east | pooja room north-east mein |
| `houseVastuNoToiletNe` | no toilet in the north-east | north-east mein toilet nahi |
| `houseVastuStairsSw` | stairs in the south or west | stairs south ya west mein |
| `houseNoteNoPassage` | The plot is too narrow for a passage: the rooms open into each other. | Plot passage ke liye bahut patla hai: kamre ek-doosre mein khulte hain. |
| `houseNoteUpperUnplanned` | The plot is too small for stairs: the floors above are left open. | Plot stairs ke liye bahut chhota hai: upar ki manzilein khuli chhodi gayi hain. |
| `houseRoomPassage` | Passage | Passage |
| `houseRoomPorch` | Porch | Porch |
| `houseRoomDress` | Dressing | Dressing |
| `houseRoomOpenSpace` | Open space | Khuli jagah |
| `houseRoomGarden` | Garden | Garden |
| `houseRoomTerrace` | Terrace | Chhat |
| `housePoojaRoom` | Pooja room | Pooja room |
| `otpChange` | Change | Badlein |
| `otpAutoFill` | We fill it in for you when the SMS arrives | SMS aate hi code apne-aap bhar jayega |
| `otpNotReceived` | Didn’t get it? | Code nahi mila? |
| `signInHeadline` | Your house plan, ready in a minute | Aapke ghar ka naksha, ek minute mein taiyaar |
| `signInPitch` | Plan, 3D model and building cost for your plot. Made for Indian homes. | Aapke plot ka naksha, 3D model aur banane ka kharcha. Bharatiya gharon ke liye. |
| `signInTile3d` | 3D model | 3D model |
| `houseSectionPlot` | 1 · Your plot | 1 · Aapka plot |
| `houseSectionHome` | 2 · Your home | 2 · Aapka ghar |
| `houseMoreOptions` | More options · toilets, quality | Aur options · toilet, quality |
| `houseFewerOptions` | Fewer options | Kam options |
| `housePackCardTitle` | House pack for your builder | Aapke mistri/thekedar ke liye ghar ka pack |
| `housePackCardBody` | Plan, 3D views and cost in one PDF | Naksha, 3D tasveerein aur kharcha, ek PDF mein |
| `housePackCardSend` | Send | Bhejein |
| `paywallPerkPlan` | Floor plan in your language | Aapki bhasha mein ghar ka naksha |
| `paywallPerk3d` | 3D model to share | Share karne ke liye 3D model |
| `paywallPerkPack` | Cost and a PDF for your builder | Kharcha aur thekedar ke liye PDF |
| `profileSignedInWith` | Signed in with your mobile number | Aapke mobile number se sign in |
| `profilePremium` | Premium | Premium |
| `profilePlansLeftLabel` | {n, plural, =1{plan left today} other{plans left today}} | {n, plural, other{aaj bache naksha}} |
| `profilePlotsSavedLabel` | {n, plural, =1{plot saved} other{plots saved}} | {n, plural, other{save kiye plot}} |
| `profileHelp` | Help: call or WhatsApp | Madad: call ya WhatsApp |
| `profileWhatsApp` | WhatsApp | WhatsApp |
| `profilePolicies` | Terms and policies | Niyam aur policies |

## Marathi (`mr`, `app_mr.arb`)

| Key | English | Marathi |
|-----|---------|---------|
| `continueLabel` | Continue | पुढे चला |
| `cancel` | Cancel | राहू द्या |
| `close` | Close | बंद करा |
| `retry` | Try again | पुन्हा प्रयत्न करा |
| `languageTitle` | Choose your language | तुमची भाषा निवडा |
| `languageSubtitle` | अपनी भाषा चुनें | Choose your language |
| `language` | Language | भाषा |
| `bootstrapFailed` | {app} couldn't start | {app} सुरू होऊ शकले नाही |
| `phoneWelcome` | Welcome to {app} | {app} मध्ये तुमचे स्वागत आहे |
| `phoneSubtitle` | Enter your mobile number to sign in or create your account. | साइन इन करण्यासाठी किंवा नवीन अकाउंट तयार करण्यासाठी तुमचा मोबाइल नंबर टाका. |
| `phoneLabel` | Mobile number | मोबाइल नंबर |
| `phoneTestMode` | Test mode: no SMS is sent. | टेस्ट मोड: कोणताही SMS पाठवला जात नाही. |
| `sendCode` | Send code | कोड पाठवा |
| `phoneSmsNote` | We'll send a 6-digit code by SMS. | आम्ही SMS ने 6 अंकी कोड पाठवू. |
| `phoneEmpty` | Enter your mobile number. | तुमचा मोबाइल नंबर टाका. |
| `phoneInvalidIndia` | Enter a valid 10-digit mobile number. | योग्य 10 अंकी मोबाइल नंबर टाका. |
| `phoneInvalidOther` | Enter a valid mobile number. | योग्य मोबाइल नंबर टाका. |
| `countryLabel` | Country: {country}, +{code} | देश: {country}, +{code} |
| `countryTitle` | Choose your country | तुमचा देश निवडा |
| `countrySearchHint` | Search country or code | देश किंवा कोड शोधा |
| `countryNoMatch` | No country matches "{query}". | "{query}" शी जुळणारा देश नाही. |
| `changeNumber` | Change number | नंबर बदला |
| `otpTitle` | Enter the code | कोड टाका |
| `otpSentTo` | Sent by SMS to {phone} | {phone} वर SMS ने पाठवला |
| `otpResendIn` | Resend code in {time} | {time} नंतर पुन्हा पाठवा |
| `otpResend` | Resend code | कोड पुन्हा पाठवा |
| `otpTestMode` | Test mode: no SMS is sent. The code is {code}. | टेस्ट मोड: कोणताही SMS पाठवला जात नाही. कोड {code} आहे. |
| `verify` | Verify | पुष्टी करा |
| `otpFieldLabel` | 6-digit code | 6 अंकी कोड |
| `legalConsentLead` | By continuing, you agree to our  | पुढे जाऊन तुम्ही आमच्या  |
| `termsOfService` | Terms of Service | सेवेच्या अटी |
| `legalAnd` |  and  |  आणि  |
| `privacyPolicy` | Privacy Policy | गोपनीयता धोरण |
| `legalConsentTail` | . |  स्वीकारता. |
| `refundPolicy` | Refund Policy | परतावा धोरण |
| `cancellationPolicy` | Cancellation Policy | रद्द करण्याचे धोरण |
| `logoLabel` | {app} logo | {app} चा लोगो |
| `paywallUnlock` | Unlock {app} | {app} अनलॉक करा |
| `paywallFeaturePlan` | House floor plan | घराचा नकाशा |
| `paywallFeatureCost` | Cost estimate | खर्चाचा अंदाज |
| `paywallFeatureShare` | Save and share | सेव्ह करा आणि पाठवा |
| `paywallFeatureCancel` | Cancel anytime | कधीही रद्द करा |
| **MONEY** `paywallPayNow` | Pay Now {trial} | आता {trial} भरा |
| `paywallUpiSelect` | Select UPI App | UPI ॲप निवडा |
| `paywallUpiSheetTitle` | Pay with UPI AutoPay | UPI AutoPay ने पेमेंट करा |
| `payingWith` | Paying with | पेमेंट याद्वारे |
| **MONEY** `autoPayMonth` | then {recurring}/month by UPI AutoPay · Cancel anytime | नंतर {recurring}/महिना UPI AutoPay ने · कधीही रद्द करा |
| **MONEY** `autoPayWeek` | then {recurring}/week by UPI AutoPay · Cancel anytime | नंतर {recurring}/आठवडा UPI AutoPay ने · कधीही रद्द करा |
| **MONEY** `priceLabelMonth` | {trial} today, then {recurring} a month | आज {trial}, नंतर दर महिन्याला {recurring} |
| **MONEY** `priceLabelWeek` | {trial} today, then {recurring} a week | आज {trial}, नंतर दर आठवड्याला {recurring} |
| `paywallTestMode` | Test mode: no payment is taken. | टेस्ट मोड: कोणतेही पैसे कापले जात नाहीत. |
| `ratingLabel` | Rated {value} out of 5. {caption} | 5 पैकी {value} रेटिंग. {caption} |
| `previewVideoLabel` | Preview video | झलक व्हिडिओ |
| `payOpeningUpi` | Opening your UPI app | तुमचे UPI ॲप उघडत आहे |
| `payOpeningApp` | Opening {app} | {app} उघडत आहे |
| `payConfirming` | Confirming your payment | तुमच्या पेमेंटची पुष्टी होत आहे |
| `payPreparing` | Getting your payment ready | तुमचे पेमेंट तयार होत आहे |
| `payKeepOpen` | This takes a few seconds. Please keep the app open. | याला काही सेकंद लागतात. कृपया ॲप उघडे ठेवा. |
| `noUpiApp` | No UPI app was found on this phone. Install PhonePe, Google Pay, Paytm or BHIM, then come back. | या फोनमध्ये कोणतेही UPI ॲप सापडले नाही. PhonePe, Google Pay, Paytm किंवा BHIM इन्स्टॉल करा, मग परत या. |
| `errNetwork` | We couldn't reach the server. | सर्व्हरशी जोडता आले नाही. |
| `errNetworkHint` | Check your connection and try again. | कनेक्शन तपासून पुन्हा प्रयत्न करा. |
| `errTooMany` | Too many attempts. | खूप वेळा प्रयत्न झाले. |
| `errTooManyHint` | Wait a minute, then try again. | एक मिनिट थांबून पुन्हा प्रयत्न करा. |
| `errWrongCode` | That code isn't right, or it has expired. | हा कोड बरोबर नाही, किंवा त्याची मुदत संपली आहे. |
| `errWrongCodeHint` | Check the SMS, or ask for a new code. | SMS तपासा, किंवा नवीन कोड मागवा. |
| `errSignedOut` | You have been signed out. Sign in again. | तुम्ही लॉग आउट झाला आहात. पुन्हा लॉग इन करा. |
| `errCountry` | We can't send codes to this country yet. | या देशात आत्ता कोड पाठवता येत नाही. |
| `errCountryHint` | Use an Indian mobile number. | भारताचा मोबाइल नंबर वापरा. |
| `errAlreadySubscribed` | Your subscription is already active. | तुमचे सबस्क्रिप्शन आधीच चालू आहे. |
| **MONEY** `errPlanChanged` | The price has changed. Please check it and try again. | किंमत बदलली आहे. कृपया तपासून पुन्हा प्रयत्न करा. |
| `errServer` | Something went wrong on our side. Try again. | आमच्याकडून काहीतरी चूक झाली. पुन्हा प्रयत्न करा. |
| `errCodeHint` | Error code: {code} | एरर कोड: {code} |
| `errUpiUnavailable` | That UPI app couldn't be opened. | ते UPI ॲप उघडता आले नाही. |
| `errUpiUnavailableHint` | Choose another UPI app. | दुसरे UPI ॲप निवडा. |
| `errDeclined` | The payment didn't go through. | पेमेंट झाले नाही. |
| **MONEY** `errDeclinedHint` | Nothing was charged. Try again, or use another UPI app. | कोणतेही पैसे कापले गेले नाहीत. पुन्हा प्रयत्न करा, किंवा दुसरे UPI ॲप वापरा. |
| `errPending` | We're still confirming your payment. | आम्ही अजून तुमच्या पेमेंटची पुष्टी करत आहोत. |
| `errPendingHint` | This can take a minute. If the payment went through, you will be let in on your own. | याला एक मिनिट लागू शकतो. पेमेंट झाले असल्यास तुम्ही आपोआप आत जाल. |
| **MONEY** `errSlowNetworkHint` | Check your connection and try again. Nothing was charged. | कनेक्शन तपासून पुन्हा प्रयत्न करा. कोणतेही पैसे कापले गेले नाहीत. |
| `errUnsupported` | Payments are not available on this device. | या फोनवर पेमेंट उपलब्ध नाही. |
| `errGeneric` | Something went wrong. | काहीतरी चूक झाली. |
| `profileTitle` | Profile | प्रोफाइल |
| `account` | Account | अकाउंट |
| `aboutApp` | About {app} | {app} बद्दल |
| `aboutSubtitle` | Contact us, terms and policies | संपर्क, अटी आणि धोरणे |
| `logOut` | Log out | लॉग आउट |
| `logOutTitle` | Log out? | लॉग आउट करायचे? |
| `logOutBody` | Your plans and costs are saved with your number and will be here when you sign back in. | तुमचे नकाशे आणि खर्च तुमच्या नंबरसोबत सेव्ह आहेत, पुन्हा लॉग इन केल्यावर इथेच मिळतील. |
| `signedIn` | Signed in | लॉग इन आहे |
| `callUs` | Call us | आम्हाला कॉल करा |
| `emailUs` | Email us | आम्हाला ईमेल करा |
| `appVersion` | Version {version} ({build}) | व्हर्जन {version} ({build}) |
| `houseTabHome` | Home | होम |
| `houseTabHistory` | History | हिस्ट्री |
| `houseHomeTitle` | House plan | घराचा नकाशा |
| `houseHomeSubtitle` | Fill in your plot to get a plan and what it will cost | प्लॉटची माहिती भरा, नकाशा आणि खर्च मिळवा |
| `houseSettings` | Settings | सेटिंग्ज |
| `housePlansLeft` | {n, plural, =1{1 plan left today} other{{n} plans left today}} | {n, plural, =1{आज 1 नकाशा बाकी} other{आज {n} नकाशे बाकी}} |
| `houseNoPlansLeft` | Today's limit reached | आजची मर्यादा पूर्ण |
| `houseFieldPincode` | Where you are building (pincode) | बांधकामाची जागा (पिनकोड) |
| `houseFieldWidth` | Width at the front | पुढची रुंदी |
| `houseFieldWidthHint` | Along the road | रस्त्याच्या बाजूला |
| `houseFieldLength` | Depth of the plot | प्लॉटची खोली |
| `houseFieldLengthHint` | From the road to the back | रस्त्यापासून मागेपर्यंत |
| `houseFeet` | ft | ft |
| `houseFieldFloors` | How many floors | किती मजले |
| `houseFieldQuality` | Build quality | बांधकामाची क्वालिटी |
| `houseQualityBasic` | Basic | बेसिक |
| `houseQualityStandard` | Standard | स्टँडर्ड |
| `houseQualityPremium` | Premium | प्रीमियम |
| `houseFieldScope` | What you are building | काय बांधायचे आहे |
| `houseScopeFull` | Whole house | पूर्ण घर |
| `houseScopeStructure` | Structure only | फक्त ढाचा |
| `houseScopeFinishing` | Finishing only | फक्त फिनिशिंग |
| `houseMakeNaksha` | Make the house plan | घराचा नकाशा बनवा |
| `houseGetKharcha` | Get the building cost | बांधकामाचा खर्च जाणून घ्या |
| `housePincodeError` | Enter a valid 6-digit pincode | योग्य 6 अंकी पिनकोड लिहा |
| `houseSideError` | Enter a whole number from 10 to 200 | 10 ते 200 मधील पूर्ण संख्या लिहा |
| `houseMakingNakshaTitle` | Your house plan is being made… | तुमच्या घराचा नकाशा तयार होत आहे… |
| `houseMakingNakshaStep1` | Reading the size of the plot | प्लॉटचे माप पाहिले जात आहे |
| `houseMakingNakshaStep2` | Choosing the rooms | खोल्या निवडल्या जात आहेत |
| `houseMakingNakshaStep3` | Fitting the rooms to the plot | खोल्या प्लॉटमध्ये बसवल्या जात आहेत |
| `houseMakingNakshaStep4` | Placing the doors | दरवाजे लावले जात आहेत |
| `houseMakingKharchaTitle` | Working out the cost… | खर्च काढला जात आहे… |
| `houseMakingKharchaStep1` | Working out the built-up area | एकूण क्षेत्रफळ काढले जात आहे |
| `houseMakingKharchaStep2` | Applying the rate | दर लावला जात आहे |
| `houseMakingKharchaStep3` | Splitting the cost into heads | हिशोब विभागला जात आहे |
| `houseMakingNote` | This can take about a minute. Please keep the screen open. | याला सुमारे एक मिनिट लागू शकतो. स्क्रीन उघडी ठेवा. |
| `houseNaksha` | Plan | नकाशा |
| `houseKharcha` | Cost | खर्च |
| `houseFloor0` | Ground floor | तळमजला |
| `houseFloor1` | First floor | पहिला मजला |
| `houseFloor2` | Second floor | दुसरा मजला |
| `houseFloor3` | Third floor | तिसरा मजला |
| `houseFloorAbove` | Floor {n} | मजला {n} |
| `houseRoad` | ROAD | रस्ता |
| `houseChange` | Another design | दुसरे डिझाइन |
| `houseUsesOnePlan` | Uses 1 of today's plans | आजचा 1 नकाशा वापरला जाईल |
| `houseGetKharchaForThis` | Get the cost of building this | हे बांधण्याचा खर्च जाणून घ्या |
| `houseMakeNakshaForThis` | Make the plan for this | याचा नकाशा बनवा |
| `houseViewNaksha` | View plan | नकाशा पाहा |
| `houseViewKharcha` | View cost | खर्च पाहा |
| `houseShare` | Share | पाठवा |
| `houseShareCaption` | Made with {app} | {app} ने बनवले |
| `houseNoNakshaYet` | The plan for this plot has not been made yet | या प्लॉटचा नकाशा अजून बनलेला नाही |
| `houseNoKharchaYet` | The cost for this plot has not been worked out yet | या प्लॉटचा खर्च अजून काढलेला नाही |
| `houseNakshaInProgress` | In progress… | बनत आहे… |
| `houseNakshaFailed` | The plan could not be made. Please try again. | नकाशा आत्ता बनू शकला नाही. पुन्हा प्रयत्न करा. |
| `houseConceptNote` | This is a first sketch, to get ideas from. Have an engineer or architect check it before you build. | हा कल्पनेसाठी बनवलेला सुरुवातीचा नकाशा आहे. बांधकामापूर्वी इंजिनिअर किंवा आर्किटेक्टकडून नक्की तपासून घ्या. |
| `houseEstimate` | Estimated cost | अंदाजे खर्च |
| `houseEstimateRange` | Between {low} and {high} | {low} ते {high} दरम्यान |
| **MONEY** `houseEstimateNote` | This is an estimate, not a quotation. The real cost depends on the place, material prices and your contractor. | हा फक्त अंदाज आहे, कोटेशन नाही. खरा खर्च जागा, साहित्याचे भाव आणि कंत्राटदारानुसार बदलेल. |
| `houseStatArea` | Built-up area | एकूण क्षेत्रफळ |
| `houseStatRate` | Rate | दर |
| `houseStatFloors` | Floors | मजले |
| `houseBreakdown` | Where the money goes | खर्च कुठे-कुठे |
| `houseSqft` | sq ft | चौ. फूट |
| `housePerSqft` | per sq ft | प्रति चौ. फूट |
| `houseLakh` | lakh | लाख |
| `houseCrore` | crore | कोटी |
| `houseThousand` | thousand | हजार |
| `houseCostCement` | Cement | सिमेंट |
| `houseCostSteel` | Steel | सळई (स्टील) |
| `houseCostSand` | Sand and aggregate | वाळू आणि खडी |
| `houseCostBricks` | Bricks / blocks | विटा / ब्लॉक |
| `houseCostLabour` | Labour | मजुरी |
| `houseCostFlooring` | Flooring and tiles | फरशी आणि टाइल्स |
| `houseCostDoorsWindows` | Doors and windows | दरवाजे आणि खिडक्या |
| `houseCostElectrical` | Electrical | वीजकाम |
| `houseCostPlumbing` | Plumbing and sanitary | प्लंबिंग आणि सॅनिटरी |
| `houseCostPaint` | Putty and paint | पुट्टी आणि रंग |
| `houseRoomLiving` | Living | दिवाणखाना |
| `houseRoomDining` | Dining | जेवणाची खोली |
| `houseRoomKitchen` | Kitchen | स्वयंपाकघर |
| `houseRoomBedroom` | Bedroom | बेडरूम |
| `houseRoomMasterBedroom` | Master bedroom | मास्टर बेडरूम |
| `houseRoomToilet` | Toilet | शौचालय |
| `houseRoomPooja` | Pooja | देवघर |
| `houseRoomParking` | Parking | पार्किंग |
| `houseRoomStore` | Store | स्टोअर |
| `houseRoomUtility` | Utility | धुलाई |
| `houseRoomBalcony` | Balcony | बाल्कनी |
| `houseRoomStudy` | Study | अभ्यासिका |
| `houseRoomLounge` | Lounge | लाउंज |
| `houseRoomShop` | Shop | दुकान |
| `houseRoomStairs` | Stairs | जिना |
| `houseRoomOther` | Room | खोली |
| `houseHistoryTitle` | History | हिस्ट्री |
| `houseHistorySubtitle` | Your saved plans and costs | तुम्ही बनवलेले नकाशे आणि खर्च |
| `houseHistoryEmptyTitle` | Nothing here yet | इथे अजून काही नाही |
| `houseHistoryEmptyBody` | Plans and costs you make will be saved here. | तुम्ही बनवलेले नकाशे आणि खर्च इथे राहतील. |
| `houseHistoryError` | Your history could not be opened | हिस्ट्री आत्ता उघडता आली नाही |
| `houseToday` | Today | आज |
| `houseErrorDailyLimit` | You have reached today's limit. Come back tomorrow. | आजची मर्यादा पूर्ण झाली. उद्या पुन्हा बनवा. |
| `houseErrorChangesUnavailable` | Changing a design is not available right now. | डिझाइन बदलणे आत्ता उपलब्ध नाही. |
| `houseErrorChangesFailed` | The change could not be made just now. Your plan was given back; try again in a little while. | आत्ता बदल होऊ शकला नाही. तुमचा नकाशा परत दिला आहे, थोड्या वेळाने पुन्हा प्रयत्न करा. |
| `houseErrorChangesNotApplied` | That change could not be made to the plan. Say plainly which rooms to change and try again. | हा बदल नकाशात करता आला नाही. कोणत्या खोल्या बदलायच्या ते स्पष्ट लिहून पुन्हा सांगा. |
| `houseErrorFailed` | It could not be made right now. Please try again. | आत्ता बनू शकले नाही. पुन्हा प्रयत्न करा. |
| `houseErrorNetwork` | No internet. Check your connection and try again. | इंटरनेट नाही. कनेक्शन तपासून पुन्हा प्रयत्न करा. |
| `houseErrorSignedOut` | You have been signed out. Sign in again. | तुम्ही लॉग आउट झाला आहात. पुन्हा लॉग इन करा. |
| `houseErrorSubscriptionRequired` | You need a subscription to make plans and costs. | नकाशा आणि खर्च बनवण्यासाठी सबस्क्रिप्शन हवे. |
| `house3dTab` | 3D | 3D |
| `house3dInside` | Inside | आतून |
| `house3dOutside` | Outside | बाहेरून |
| `house3dAllFloors` | All | सर्व |
| `house3dHint` | Drag to turn · pinch to zoom | फिरवण्यासाठी बोटाने ओढा · झूमसाठी दोन बोटांनी पसरवा |
| `house3dLabel` | 3D model of the house | घराचे 3D मॉडेल |
| `housePackButton` | Share house pack (PDF) | घराचा पॅक (PDF) पाठवा |
| `housePackMaking` | Making your house pack… | तुमचा घराचा पॅक तयार होत आहे… |
| `housePackFailed` | The house pack could not be made. Please try again. | घराचा पॅक तयार होऊ शकला नाही. कृपया पुन्हा प्रयत्न करा. |
| `housePackTitle` | House pack | घराचा पॅक |
| `housePackSubtitle` | Plan, 3D views and cost of your house, to show your builder or mistri. | तुमच्या घराचा नकाशा, 3D चित्रे आणि खर्च — तुमच्या ठेकेदाराला किंवा मिस्त्रीला दाखवण्यासाठी. |
| `housePackPincode` | Pincode | पिनकोड |
| `housePackPlotSize` | Plot size | प्लॉटचा आकार |
| `housePackDate` | Date | तारीख |
| `housePackFront` | Outside, from the road | बाहेरून, रस्त्याकडून |
| `housePackMoreSides` | Outside, from two more sides | बाहेरून, आणखी दोन बाजूंनी |
| `housePackBackLeft` | From the back, left | मागून, डावीकडून |
| `housePackRight` | From the right | उजवीकडून |
| `housePackInside` | Inside, in 3D | आतून, 3D मध्ये |
| `housePackRooms` | Rooms | खोल्या |
| `housePackRoom` | Room | खोली |
| `housePackSize` | Size | आकार |
| `housePackArea` | Area | क्षेत्रफळ |
| `housePackNoCost` | Cost: not worked out yet. Open the Cost tab in the app to get it. | खर्च: अजून काढलेला नाही. ॲपमध्ये खर्च टॅब उघडून काढा. |
| `housePackPage` | Page {n} of {total} | पान {n} / {total} |
| `houseChoicesTitle` | Your choices | तुमच्या निवडी |
| `houseChoiceAuto` | Auto | आपोआप |
| `houseChoiceBedrooms` | Bedrooms | बेडरूम |
| `houseChoiceToilets` | Toilets | टॉयलेट |
| `houseToiletCommon` | Common only | फक्त कॉमन |
| `houseToiletOneAttached` | One attached | एक अटॅच्ड |
| `houseToiletAllAttached` | All attached | सर्व अटॅच्ड |
| `houseChoiceParking` | Parking | पार्किंग |
| `houseParkingNone` | None | नाही |
| `houseParkingBike` | Bike | बाईक |
| `houseParkingCar1` | 1 car | 1 कार |
| `houseParkingCar2` | 2 cars | 2 कार |
| `houseChoiceFacing` | Which side is the road? | रस्ता कोणत्या दिशेला आहे? |
| `houseFacingN` | North | उत्तर |
| `houseFacingE` | East | पूर्व |
| `houseFacingS` | South | दक्षिण |
| `houseFacingW` | West | पश्चिम |
| `houseChoiceAlso` | Also want | आणखी हवे |
| `houseChoiceVastu` | Follow Vastu | वास्तुनुसार |
| `houseChangeChoices` | Change choices | निवडी बदला |
| `houseChoicesSheetTitle` | Change your choices | तुमच्या निवडी बदला |
| `houseChoicesSheetConfirm` | Make new plan | नवीन नकाशा बनवा |
| `houseDesignOf` | Design {n} of {total} | डिझाइन {n} / {total} |
| `houseNoteBedroomsShort` | Fewer bedrooms than you asked for fit on this plot. | या प्लॉटवर तुम्ही मागितल्यापेक्षा कमी बेडरूम बसले. |
| `houseNoteRoomDropped` | There was no room for: {room} | यासाठी जागा उरली नाही: {room} |
| `houseNoteParkingReduced` | Less parking than you asked for fits on this plot. | या प्लॉटवर मागितल्यापेक्षा कमी पार्किंग बसली. |
| `houseNoteVastu` | Vastu could not be followed for: {rule} | वास्तूचा हा नियम पाळता आला नाही: {rule} |
| `houseVastuKitchenSe` | kitchen in the south-east | स्वयंपाकघर आग्नेयेला |
| `houseVastuMasterSw` | master bedroom in the south-west | मास्टर बेडरूम नैऋत्येला |
| `houseVastuPoojaNe` | pooja room in the north-east | देवघर ईशान्येला |
| `houseVastuNoToiletNe` | no toilet in the north-east | ईशान्येला टॉयलेट नको |
| `houseVastuStairsSw` | stairs in the south or west | जिना दक्षिण किंवा पश्चिमेला |
| `houseNoteNoPassage` | The plot is too narrow for a passage: the rooms open into each other. | प्लॉट पॅसेजसाठी खूप अरुंद आहे: खोल्या एकमेकांत उघडतात. |
| `houseNoteUpperUnplanned` | The plot is too small for stairs: the floors above are left open. | प्लॉट जिन्यासाठी खूप लहान आहे: वरचे मजले मोकळे सोडले आहेत. |
| `houseRoomPassage` | Passage | पॅसेज |
| `houseRoomPorch` | Porch | पोर्च |
| `houseRoomDress` | Dressing | ड्रेसिंग |
| `houseRoomOpenSpace` | Open space | मोकळी जागा |
| `houseRoomGarden` | Garden | बाग |
| `houseRoomTerrace` | Terrace | गच्ची |
| `housePoojaRoom` | Pooja room | देवघर |
| `otpChange` | Change | बदला |
| `otpAutoFill` | We fill it in for you when the SMS arrives | SMS येताच कोड आपोआप भरला जाईल |
| `otpNotReceived` | Didn’t get it? | कोड मिळाला नाही? |
| `signInHeadline` | Your house plan, ready in a minute | तुमच्या घराचा नकाशा, एका मिनिटात तयार |
| `signInPitch` | Plan, 3D model and building cost for your plot. Made for Indian homes. | तुमच्या प्लॉटचा नकाशा, 3D मॉडेल आणि बांधकामाचा खर्च. भारतीय घरांसाठी. |
| `signInTile3d` | 3D model | 3D मॉडेल |
| `houseSectionPlot` | 1 · Your plot | 1 · तुमचा प्लॉट |
| `houseSectionHome` | 2 · Your home | 2 · तुमचे घर |
| `houseMoreOptions` | More options · toilets, quality | अधिक पर्याय · टॉयलेट, दर्जा |
| `houseFewerOptions` | Fewer options | कमी पर्याय |
| `housePackCardTitle` | House pack for your builder | तुमच्या बांधकाम करणाऱ्यासाठी घराचा पॅक |
| `housePackCardBody` | Plan, 3D views and cost in one PDF | नकाशा, 3D चित्रे आणि खर्च, एका PDF मध्ये |
| `housePackCardSend` | Send | पाठवा |
| `paywallPerkPlan` | Floor plan in your language | तुमच्या भाषेत घराचा नकाशा |
| `paywallPerk3d` | 3D model to share | शेअर करण्यासाठी 3D मॉडेल |
| `paywallPerkPack` | Cost and a PDF for your builder | खर्च आणि बांधकामासाठी PDF |
| `profileSignedInWith` | Signed in with your mobile number | तुमच्या मोबाइल नंबरने साइन इन |
| `profilePremium` | Premium | प्रीमियम |
| `profilePlansLeftLabel` | {n, plural, =1{plan left today} other{plans left today}} | {n, plural, other{आज उरलेले नकाशे}} |
| `profilePlotsSavedLabel` | {n, plural, =1{plot saved} other{plots saved}} | {n, plural, other{सेव्ह केलेले प्लॉट}} |
| `profileHelp` | Help: call or WhatsApp | मदत: कॉल किंवा WhatsApp |
| `profileWhatsApp` | WhatsApp | WhatsApp |
| `profilePolicies` | Terms and policies | अटी आणि धोरणे |

## Telugu (`te`, `app_te.arb`)

| Key | English | Telugu |
|-----|---------|--------|
| `continueLabel` | Continue | కొనసాగించండి |
| `cancel` | Cancel | రద్దు చేయండి |
| `close` | Close | మూసివేయండి |
| `retry` | Try again | మళ్లీ ప్రయత్నించండి |
| `languageTitle` | Choose your language | మీ భాషను ఎంచుకోండి |
| `languageSubtitle` | अपनी भाषा चुनें | Choose your language |
| `language` | Language | భాష |
| `bootstrapFailed` | {app} couldn't start | {app} ప్రారంభం కాలేదు |
| `phoneWelcome` | Welcome to {app} | {app} కి స్వాగతం |
| `phoneSubtitle` | Enter your mobile number to sign in or create your account. | సైన్ ఇన్ చేయడానికి లేదా కొత్త ఖాతా తెరవడానికి మీ మొబైల్ నంబర్ నమోదు చేయండి. |
| `phoneLabel` | Mobile number | మొబైల్ నంబర్ |
| `phoneTestMode` | Test mode: no SMS is sent. | టెస్ట్ మోడ్: SMS పంపబడదు. |
| `sendCode` | Send code | కోడ్ పంపండి |
| `phoneSmsNote` | We'll send a 6-digit code by SMS. | మేము SMS ద్వారా 6 అంకెల కోడ్ పంపుతాము. |
| `phoneEmpty` | Enter your mobile number. | మీ మొబైల్ నంబర్ నమోదు చేయండి. |
| `phoneInvalidIndia` | Enter a valid 10-digit mobile number. | సరైన 10 అంకెల మొబైల్ నంబర్ నమోదు చేయండి. |
| `phoneInvalidOther` | Enter a valid mobile number. | సరైన మొబైల్ నంబర్ నమోదు చేయండి. |
| `countryLabel` | Country: {country}, +{code} | దేశం: {country}, +{code} |
| `countryTitle` | Choose your country | మీ దేశాన్ని ఎంచుకోండి |
| `countrySearchHint` | Search country or code | దేశం లేదా కోడ్ వెతకండి |
| `countryNoMatch` | No country matches "{query}". | "{query}" కి సరిపోయే దేశం లేదు. |
| `changeNumber` | Change number | నంబర్ మార్చండి |
| `otpTitle` | Enter the code | కోడ్ నమోదు చేయండి |
| `otpSentTo` | Sent by SMS to {phone} | {phone} కి SMS ద్వారా పంపాము |
| `otpResendIn` | Resend code in {time} | {time} లో మళ్లీ పంపండి |
| `otpResend` | Resend code | కోడ్ మళ్లీ పంపండి |
| `otpTestMode` | Test mode: no SMS is sent. The code is {code}. | టెస్ట్ మోడ్: SMS పంపబడదు. కోడ్ {code}. |
| `verify` | Verify | ధృవీకరించండి |
| `otpFieldLabel` | 6-digit code | 6 అంకెల కోడ్ |
| `legalConsentLead` | By continuing, you agree to our  | కొనసాగడం ద్వారా మీరు మా  |
| `termsOfService` | Terms of Service | సేవా నిబంధనలు |
| `legalAnd` |  and  |  మరియు  |
| `privacyPolicy` | Privacy Policy | గోప్యతా విధానం |
| `legalConsentTail` | . |  అంగీకరిస్తున్నారు. |
| `refundPolicy` | Refund Policy | రీఫండ్ విధానం |
| `cancellationPolicy` | Cancellation Policy | రద్దు విధానం |
| `logoLabel` | {app} logo | {app} లోగో |
| `paywallUnlock` | Unlock {app} | {app} అన్‌లాక్ చేయండి |
| `paywallFeaturePlan` | House floor plan | ఇంటి ప్లాన్ |
| `paywallFeatureCost` | Cost estimate | ఖర్చు అంచనా |
| `paywallFeatureShare` | Save and share | సేవ్ చేసి పంపండి |
| `paywallFeatureCancel` | Cancel anytime | ఎప్పుడైనా రద్దు చేయండి |
| **MONEY** `paywallPayNow` | Pay Now {trial} | ఇప్పుడే {trial} చెల్లించండి |
| `paywallUpiSelect` | Select UPI App | UPI యాప్ ఎంచుకోండి |
| `paywallUpiSheetTitle` | Pay with UPI AutoPay | UPI AutoPay తో చెల్లించండి |
| `payingWith` | Paying with | చెల్లింపు దీనితో |
| **MONEY** `autoPayMonth` | then {recurring}/month by UPI AutoPay · Cancel anytime | తర్వాత {recurring}/నెల UPI AutoPay ద్వారా · ఎప్పుడైనా రద్దు చేయవచ్చు |
| **MONEY** `autoPayWeek` | then {recurring}/week by UPI AutoPay · Cancel anytime | తర్వాత {recurring}/వారం UPI AutoPay ద్వారా · ఎప్పుడైనా రద్దు చేయవచ్చు |
| **MONEY** `priceLabelMonth` | {trial} today, then {recurring} a month | ఈరోజు {trial}, తర్వాత నెలకు {recurring} |
| **MONEY** `priceLabelWeek` | {trial} today, then {recurring} a week | ఈరోజు {trial}, తర్వాత వారానికి {recurring} |
| `paywallTestMode` | Test mode: no payment is taken. | టెస్ట్ మోడ్: డబ్బు కట్ అవ్వదు. |
| `ratingLabel` | Rated {value} out of 5. {caption} | 5 కి {value} రేటింగ్. {caption} |
| `previewVideoLabel` | Preview video | ప్రివ్యూ వీడియో |
| `payOpeningUpi` | Opening your UPI app | మీ UPI యాప్ తెరుచుకుంటోంది |
| `payOpeningApp` | Opening {app} | {app} తెరుచుకుంటోంది |
| `payConfirming` | Confirming your payment | మీ చెల్లింపును నిర్ధారిస్తున్నాం |
| `payPreparing` | Getting your payment ready | మీ చెల్లింపు సిద్ధమవుతోంది |
| `payKeepOpen` | This takes a few seconds. Please keep the app open. | దీనికి కొన్ని సెకన్లు పడుతుంది. దయచేసి యాప్ తెరిచే ఉంచండి. |
| `noUpiApp` | No UPI app was found on this phone. Install PhonePe, Google Pay, Paytm or BHIM, then come back. | ఈ ఫోన్‌లో UPI యాప్ ఏదీ లేదు. PhonePe, Google Pay, Paytm లేదా BHIM ఇన్‌స్టాల్ చేసి తిరిగి రండి. |
| `errNetwork` | We couldn't reach the server. | సర్వర్‌ను చేరుకోలేకపోయాం. |
| `errNetworkHint` | Check your connection and try again. | కనెక్షన్ చెక్ చేసి మళ్లీ ప్రయత్నించండి. |
| `errTooMany` | Too many attempts. | చాలా సార్లు ప్రయత్నించారు. |
| `errTooManyHint` | Wait a minute, then try again. | ఒక నిమిషం ఆగి మళ్లీ ప్రయత్నించండి. |
| `errWrongCode` | That code isn't right, or it has expired. | ఈ కోడ్ సరైనది కాదు, లేదా దాని గడువు ముగిసింది. |
| `errWrongCodeHint` | Check the SMS, or ask for a new code. | SMS చూడండి, లేదా కొత్త కోడ్ అడగండి. |
| `errSignedOut` | You have been signed out. Sign in again. | మీరు లాగ్ అవుట్ అయ్యారు. మళ్లీ సైన్ ఇన్ చేయండి. |
| `errCountry` | We can't send codes to this country yet. | ఈ దేశానికి ఇంకా కోడ్ పంపలేము. |
| `errCountryHint` | Use an Indian mobile number. | భారతీయ మొబైల్ నంబర్ వాడండి. |
| `errAlreadySubscribed` | Your subscription is already active. | మీ సబ్‌స్క్రిప్షన్ ఇప్పటికే యాక్టివ్‌గా ఉంది. |
| **MONEY** `errPlanChanged` | The price has changed. Please check it and try again. | ధర మారింది. దయచేసి చూసి మళ్లీ ప్రయత్నించండి. |
| `errServer` | Something went wrong on our side. Try again. | మా వైపు ఏదో తప్పు జరిగింది. మళ్లీ ప్రయత్నించండి. |
| `errCodeHint` | Error code: {code} | ఎర్రర్ కోడ్: {code} |
| `errUpiUnavailable` | That UPI app couldn't be opened. | ఆ UPI యాప్ తెరుచుకోలేదు. |
| `errUpiUnavailableHint` | Choose another UPI app. | వేరే UPI యాప్ ఎంచుకోండి. |
| `errDeclined` | The payment didn't go through. | చెల్లింపు జరగలేదు. |
| **MONEY** `errDeclinedHint` | Nothing was charged. Try again, or use another UPI app. | డబ్బు ఏమీ కట్ కాలేదు. మళ్లీ ప్రయత్నించండి, లేదా వేరే UPI యాప్ వాడండి. |
| `errPending` | We're still confirming your payment. | మీ చెల్లింపును ఇంకా నిర్ధారిస్తున్నాం. |
| `errPendingHint` | This can take a minute. If the payment went through, you will be let in on your own. | దీనికి ఒక నిమిషం పట్టవచ్చు. చెల్లింపు జరిగితే, మీరు ఆటోమేటిక్‌గా లోపలికి వెళ్తారు. |
| **MONEY** `errSlowNetworkHint` | Check your connection and try again. Nothing was charged. | కనెక్షన్ చెక్ చేసి మళ్లీ ప్రయత్నించండి. డబ్బు ఏమీ కట్ కాలేదు. |
| `errUnsupported` | Payments are not available on this device. | ఈ ఫోన్‌లో చెల్లింపులు అందుబాటులో లేవు. |
| `errGeneric` | Something went wrong. | ఏదో తప్పు జరిగింది. |
| `profileTitle` | Profile | ప్రొఫైల్ |
| `account` | Account | ఖాతా |
| `aboutApp` | About {app} | {app} గురించి |
| `aboutSubtitle` | Contact us, terms and policies | మమ్మల్ని సంప్రదించండి, నిబంధనలు, విధానాలు |
| `logOut` | Log out | లాగ్ అవుట్ |
| `logOutTitle` | Log out? | లాగ్ అవుట్ చేయాలా? |
| `logOutBody` | Your plans and costs are saved with your number and will be here when you sign back in. | మీ ప్లాన్‌లు, ఖర్చులు మీ నంబర్‌తో సేవ్ అయ్యాయి. మళ్లీ సైన్ ఇన్ చేసినప్పుడు ఇక్కడే ఉంటాయి. |
| `signedIn` | Signed in | సైన్ ఇన్ అయ్యారు |
| `callUs` | Call us | మాకు కాల్ చేయండి |
| `emailUs` | Email us | మాకు ఈమెయిల్ చేయండి |
| `appVersion` | Version {version} ({build}) | వెర్షన్ {version} ({build}) |
| `houseTabHome` | Home | హోమ్ |
| `houseTabHistory` | History | హిస్టరీ |
| `houseHomeTitle` | House plan | ఇంటి ప్లాన్ |
| `houseHomeSubtitle` | Fill in your plot to get a plan and what it will cost | మీ ప్లాట్ వివరాలు నింపండి, ప్లాన్ మరియు ఖర్చు పొందండి |
| `houseSettings` | Settings | సెట్టింగ్‌లు |
| `housePlansLeft` | {n, plural, =1{1 plan left today} other{{n} plans left today}} | {n, plural, =1{ఈరోజు ఇంకా 1 ప్లాన్} other{ఈరోజు ఇంకా {n} ప్లాన్‌లు}} |
| `houseNoPlansLeft` | Today's limit reached | ఈరోజు పరిమితి ముగిసింది |
| `houseFieldPincode` | Where you are building (pincode) | కట్టే స్థలం (పిన్‌కోడ్) |
| `houseFieldWidth` | Width at the front | ముందు వెడల్పు |
| `houseFieldWidthHint` | Along the road | రోడ్డు వైపు |
| `houseFieldLength` | Depth of the plot | ప్లాట్ లోతు |
| `houseFieldLengthHint` | From the road to the back | రోడ్డు నుండి వెనుక వరకు |
| `houseFeet` | ft | ft |
| `houseFieldFloors` | How many floors | ఎన్ని అంతస్తులు |
| `houseFieldQuality` | Build quality | నిర్మాణ నాణ్యత |
| `houseQualityBasic` | Basic | బేసిక్ |
| `houseQualityStandard` | Standard | స్టాండర్డ్ |
| `houseQualityPremium` | Premium | ప్రీమియం |
| `houseFieldScope` | What you are building | ఏమి కట్టిస్తున్నారు |
| `houseScopeFull` | Whole house | పూర్తి ఇల్లు |
| `houseScopeStructure` | Structure only | నిర్మాణం మాత్రమే |
| `houseScopeFinishing` | Finishing only | ఫినిషింగ్ మాత్రమే |
| `houseMakeNaksha` | Make the house plan | ఇంటి ప్లాన్ చేయండి |
| `houseGetKharcha` | Get the building cost | నిర్మాణ ఖర్చు తెలుసుకోండి |
| `housePincodeError` | Enter a valid 6-digit pincode | సరైన 6 అంకెల పిన్‌కోడ్ రాయండి |
| `houseSideError` | Enter a whole number from 10 to 200 | 10 నుండి 200 మధ్య పూర్ణ సంఖ్య రాయండి |
| `houseMakingNakshaTitle` | Your house plan is being made… | మీ ఇంటి ప్లాన్ తయారవుతోంది… |
| `houseMakingNakshaStep1` | Reading the size of the plot | ప్లాట్ కొలతలు చూస్తున్నాం |
| `houseMakingNakshaStep2` | Choosing the rooms | గదులను ఎంచుకుంటున్నాం |
| `houseMakingNakshaStep3` | Fitting the rooms to the plot | గదులను ప్లాట్‌లో అమరుస్తున్నాం |
| `houseMakingNakshaStep4` | Placing the doors | తలుపులు పెడుతున్నాం |
| `houseMakingKharchaTitle` | Working out the cost… | ఖర్చు లెక్కిస్తున్నాం… |
| `houseMakingKharchaStep1` | Working out the built-up area | మొత్తం విస్తీర్ణం లెక్కిస్తున్నాం |
| `houseMakingKharchaStep2` | Applying the rate | రేటు వేస్తున్నాం |
| `houseMakingKharchaStep3` | Splitting the cost into heads | ఖర్చును భాగాలుగా విభజిస్తున్నాం |
| `houseMakingNote` | This can take about a minute. Please keep the screen open. | దీనికి సుమారు ఒక నిమిషం పట్టవచ్చు. దయచేసి స్క్రీన్ తెరిచే ఉంచండి. |
| `houseNaksha` | Plan | ప్లాన్ |
| `houseKharcha` | Cost | ఖర్చు |
| `houseFloor0` | Ground floor | గ్రౌండ్ ఫ్లోర్ |
| `houseFloor1` | First floor | మొదటి అంతస్తు |
| `houseFloor2` | Second floor | రెండవ అంతస్తు |
| `houseFloor3` | Third floor | మూడవ అంతస్తు |
| `houseFloorAbove` | Floor {n} | అంతస్తు {n} |
| `houseRoad` | ROAD | రోడ్డు |
| `houseChange` | Another design | వేరే డిజైన్ |
| `houseUsesOnePlan` | Uses 1 of today's plans | ఈరోజు ప్లాన్‌లలో 1 వాడబడుతుంది |
| `houseGetKharchaForThis` | Get the cost of building this | దీన్ని కట్టే ఖర్చు తెలుసుకోండి |
| `houseMakeNakshaForThis` | Make the plan for this | దీనికి ప్లాన్ చేయండి |
| `houseViewNaksha` | View plan | ప్లాన్ చూడండి |
| `houseViewKharcha` | View cost | ఖర్చు చూడండి |
| `houseShare` | Share | పంపండి |
| `houseShareCaption` | Made with {app} | {app} తో తయారైంది |
| `houseNoNakshaYet` | The plan for this plot has not been made yet | ఈ ప్లాట్ ప్లాన్ ఇంకా తయారవలేదు |
| `houseNoKharchaYet` | The cost for this plot has not been worked out yet | ఈ ప్లాట్ ఖర్చు ఇంకా లెక్కించలేదు |
| `houseNakshaInProgress` | In progress… | తయారవుతోంది… |
| `houseNakshaFailed` | The plan could not be made. Please try again. | ప్లాన్ తయారు కాలేదు. మళ్లీ ప్రయత్నించండి. |
| `houseConceptNote` | This is a first sketch, to get ideas from. Have an engineer or architect check it before you build. | ఇది ఆలోచనల కోసం మొదటి స్కెచ్ మాత్రమే. కట్టే ముందు ఇంజనీర్ లేదా ఆర్కిటెక్ట్‌తో తప్పకుండా చెక్ చేయించండి. |
| `houseEstimate` | Estimated cost | అంచనా ఖర్చు |
| `houseEstimateRange` | Between {low} and {high} | {low} నుండి {high} మధ్య |
| **MONEY** `houseEstimateNote` | This is an estimate, not a quotation. The real cost depends on the place, material prices and your contractor. | ఇది అంచనా మాత్రమే, కొటేషన్ కాదు. అసలు ఖర్చు ప్రదేశం, సామాను ధరలు, మీ కాంట్రాక్టర్‌పై ఆధారపడి మారుతుంది. |
| `houseStatArea` | Built-up area | మొత్తం విస్తీర్ణం |
| `houseStatRate` | Rate | రేటు |
| `houseStatFloors` | Floors | అంతస్తులు |
| `houseBreakdown` | Where the money goes | డబ్బు ఎక్కడెక్కడ |
| `houseSqft` | sq ft | చ. అడుగులు |
| `housePerSqft` | per sq ft | చ. అడుగుకు |
| `houseLakh` | lakh | లక్షలు |
| `houseCrore` | crore | కోట్లు |
| `houseThousand` | thousand | వేలు |
| `houseCostCement` | Cement | సిమెంట్ |
| `houseCostSteel` | Steel | స్టీల్ (కడ్డీలు) |
| `houseCostSand` | Sand and aggregate | ఇసుక మరియు కంకర |
| `houseCostBricks` | Bricks / blocks | ఇటుకలు / బ్లాక్‌లు |
| `houseCostLabour` | Labour | కూలీ |
| `houseCostFlooring` | Flooring and tiles | ఫ్లోరింగ్ మరియు టైల్స్ |
| `houseCostDoorsWindows` | Doors and windows | తలుపులు మరియు కిటికీలు |
| `houseCostElectrical` | Electrical | ఎలక్ట్రికల్ పని |
| `houseCostPlumbing` | Plumbing and sanitary | ప్లంబింగ్ మరియు శానిటరీ |
| `houseCostPaint` | Putty and paint | పుట్టీ మరియు పెయింట్ |
| `houseRoomLiving` | Living | హాల్ |
| `houseRoomDining` | Dining | భోజనాల గది |
| `houseRoomKitchen` | Kitchen | వంటగది |
| `houseRoomBedroom` | Bedroom | బెడ్‌రూమ్ |
| `houseRoomMasterBedroom` | Master bedroom | మాస్టర్ బెడ్‌రూమ్ |
| `houseRoomToilet` | Toilet | టాయిలెట్ |
| `houseRoomPooja` | Pooja | పూజ గది |
| `houseRoomParking` | Parking | పార్కింగ్ |
| `houseRoomStore` | Store | స్టోర్ |
| `houseRoomUtility` | Utility | యుటిలిటీ |
| `houseRoomBalcony` | Balcony | బాల్కనీ |
| `houseRoomStudy` | Study | స్టడీ |
| `houseRoomLounge` | Lounge | లాంజ్ |
| `houseRoomShop` | Shop | దుకాణం |
| `houseRoomStairs` | Stairs | మెట్లు |
| `houseRoomOther` | Room | గది |
| `houseHistoryTitle` | History | హిస్టరీ |
| `houseHistorySubtitle` | Your saved plans and costs | మీరు సేవ్ చేసిన ప్లాన్‌లు, ఖర్చులు |
| `houseHistoryEmptyTitle` | Nothing here yet | ఇక్కడ ఇంకా ఏమీ లేదు |
| `houseHistoryEmptyBody` | Plans and costs you make will be saved here. | మీరు చేసే ప్లాన్‌లు, ఖర్చులు ఇక్కడ సేవ్ అవుతాయి. |
| `houseHistoryError` | Your history could not be opened | హిస్టరీ తెరవలేకపోయాం |
| `houseToday` | Today | ఈరోజు |
| `houseErrorDailyLimit` | You have reached today's limit. Come back tomorrow. | ఈరోజు పరిమితి ముగిసింది. రేపు మళ్లీ రండి. |
| `houseErrorChangesUnavailable` | Changing a design is not available right now. | డిజైన్ మార్చడం ప్రస్తుతం అందుబాటులో లేదు. |
| `houseErrorChangesFailed` | The change could not be made just now. Your plan was given back; try again in a little while. | ఇప్పుడు మార్పు చేయలేకపోయాం. మీ ప్లాన్ తిరిగి ఇవ్వబడింది, కాసేపాగి మళ్లీ ప్రయత్నించండి. |
| `houseErrorChangesNotApplied` | That change could not be made to the plan. Say plainly which rooms to change and try again. | ఆ మార్పు ప్లాన్‌లో చేయలేకపోయాం. ఏ గదులు మార్చాలో స్పష్టంగా రాసి మళ్లీ ప్రయత్నించండి. |
| `houseErrorFailed` | It could not be made right now. Please try again. | ఇప్పుడు తయారు కాలేదు. మళ్లీ ప్రయత్నించండి. |
| `houseErrorNetwork` | No internet. Check your connection and try again. | ఇంటర్నెట్ లేదు. కనెక్షన్ చెక్ చేసి మళ్లీ ప్రయత్నించండి. |
| `houseErrorSignedOut` | You have been signed out. Sign in again. | మీరు లాగ్ అవుట్ అయ్యారు. మళ్లీ సైన్ ఇన్ చేయండి. |
| `houseErrorSubscriptionRequired` | You need a subscription to make plans and costs. | ప్లాన్‌లు, ఖర్చులు చేయడానికి సబ్‌స్క్రిప్షన్ కావాలి. |
| `house3dTab` | 3D | 3D |
| `house3dInside` | Inside | లోపల |
| `house3dOutside` | Outside | బయట |
| `house3dAllFloors` | All | అన్నీ |
| `house3dHint` | Drag to turn · pinch to zoom | తిప్పడానికి వేలితో లాగండి · జూమ్ కోసం రెండు వేళ్లతో విడదీయండి |
| `house3dLabel` | 3D model of the house | ఇంటి 3D మోడల్ |
| `housePackButton` | Share house pack (PDF) | ఇంటి ప్యాక్ (PDF) పంపండి |
| `housePackMaking` | Making your house pack… | మీ ఇంటి ప్యాక్ తయారవుతోంది… |
| `housePackFailed` | The house pack could not be made. Please try again. | ఇంటి ప్యాక్ తయారు కాలేదు. దయచేసి మళ్ళీ ప్రయత్నించండి. |
| `housePackTitle` | House pack | ఇంటి ప్యాక్ |
| `housePackSubtitle` | Plan, 3D views and cost of your house, to show your builder or mistri. | మీ ఇంటి ప్లాన్, 3D చిత్రాలు మరియు ఖర్చు — మీ బిల్డర్‌కు లేదా మేస్త్రికి చూపించడానికి. |
| `housePackPincode` | Pincode | పిన్‌కోడ్ |
| `housePackPlotSize` | Plot size | ప్లాట్ సైజు |
| `housePackDate` | Date | తేదీ |
| `housePackFront` | Outside, from the road | బయట నుండి, రోడ్డు వైపు నుండి |
| `housePackMoreSides` | Outside, from two more sides | బయట నుండి, మరో రెండు వైపుల నుండి |
| `housePackBackLeft` | From the back, left | వెనుక, ఎడమ వైపు నుండి |
| `housePackRight` | From the right | కుడి వైపు నుండి |
| `housePackInside` | Inside, in 3D | లోపల, 3Dలో |
| `housePackRooms` | Rooms | గదులు |
| `housePackRoom` | Room | గది |
| `housePackSize` | Size | సైజు |
| `housePackArea` | Area | విస్తీర్ణం |
| `housePackNoCost` | Cost: not worked out yet. Open the Cost tab in the app to get it. | ఖర్చు: ఇంకా లెక్కించలేదు. యాప్‌లో ఖర్చు ట్యాబ్ తెరిచి పొందండి. |
| `housePackPage` | Page {n} of {total} | పేజీ {n} / {total} |
| `houseChoicesTitle` | Your choices | మీ ఎంపికలు |
| `houseChoiceAuto` | Auto | ఆటో |
| `houseChoiceBedrooms` | Bedrooms | బెడ్‌రూమ్‌లు |
| `houseChoiceToilets` | Toilets | టాయిలెట్లు |
| `houseToiletCommon` | Common only | కామన్ మాత్రమే |
| `houseToiletOneAttached` | One attached | ఒకటి అటాచ్డ్ |
| `houseToiletAllAttached` | All attached | అన్నీ అటాచ్డ్ |
| `houseChoiceParking` | Parking | పార్కింగ్ |
| `houseParkingNone` | None | వద్దు |
| `houseParkingBike` | Bike | బైక్ |
| `houseParkingCar1` | 1 car | 1 కారు |
| `houseParkingCar2` | 2 cars | 2 కార్లు |
| `houseChoiceFacing` | Which side is the road? | రోడ్డు ఏ దిశలో ఉంది? |
| `houseFacingN` | North | ఉత్తరం |
| `houseFacingE` | East | తూర్పు |
| `houseFacingS` | South | దక్షిణం |
| `houseFacingW` | West | పడమర |
| `houseChoiceAlso` | Also want | ఇంకా కావాలి |
| `houseChoiceVastu` | Follow Vastu | వాస్తు ప్రకారం |
| `houseChangeChoices` | Change choices | ఎంపికలు మార్చండి |
| `houseChoicesSheetTitle` | Change your choices | మీ ఎంపికలను మార్చండి |
| `houseChoicesSheetConfirm` | Make new plan | కొత్త ప్లాన్ చేయండి |
| `houseDesignOf` | Design {n} of {total} | డిజైన్ {n} / {total} |
| `houseNoteBedroomsShort` | Fewer bedrooms than you asked for fit on this plot. | ఈ ప్లాట్‌లో మీరు అడిగిన దానికంటే తక్కువ బెడ్‌రూమ్‌లు సరిపోయాయి. |
| `houseNoteRoomDropped` | There was no room for: {room} | దీనికి స్థలం సరిపోలేదు: {room} |
| `houseNoteParkingReduced` | Less parking than you asked for fits on this plot. | ఈ ప్లాట్‌లో అడిగిన దానికంటే తక్కువ పార్కింగ్ సరిపోయింది. |
| `houseNoteVastu` | Vastu could not be followed for: {rule} | ఈ వాస్తు నియమం పాటించలేకపోయాం: {rule} |
| `houseVastuKitchenSe` | kitchen in the south-east | ఆగ్నేయంలో వంటగది |
| `houseVastuMasterSw` | master bedroom in the south-west | నైరుతిలో మాస్టర్ బెడ్‌రూమ్ |
| `houseVastuPoojaNe` | pooja room in the north-east | ఈశాన్యంలో పూజ గది |
| `houseVastuNoToiletNe` | no toilet in the north-east | ఈశాన్యంలో టాయిలెట్ ఉండకూడదు |
| `houseVastuStairsSw` | stairs in the south or west | దక్షిణం లేదా పడమరలో మెట్లు |
| `houseNoteNoPassage` | The plot is too narrow for a passage: the rooms open into each other. | ప్లాట్ నడవకు చాలా ఇరుకుగా ఉంది: గదులు ఒకదానిలోకి ఒకటి తెరుచుకుంటాయి. |
| `houseNoteUpperUnplanned` | The plot is too small for stairs: the floors above are left open. | ప్లాట్ మెట్లకు చాలా చిన్నది: పై అంతస్తులు ఖాళీగా వదిలేశాం. |
| `houseRoomPassage` | Passage | నడవ |
| `houseRoomPorch` | Porch | పోర్టికో |
| `houseRoomDress` | Dressing | డ్రెస్సింగ్ |
| `houseRoomOpenSpace` | Open space | ఖాళీ స్థలం |
| `houseRoomGarden` | Garden | తోట |
| `houseRoomTerrace` | Terrace | టెర్రస్ |
| `housePoojaRoom` | Pooja room | పూజ గది |
| `otpChange` | Change | మార్చండి |
| `otpAutoFill` | We fill it in for you when the SMS arrives | SMS రాగానే కోడ్ దానంతట అదే నిండుతుంది |
| `otpNotReceived` | Didn’t get it? | కోడ్ రాలేదా? |
| `signInHeadline` | Your house plan, ready in a minute | మీ ఇంటి ప్లాన్, ఒక్క నిమిషంలో సిద్ధం |
| `signInPitch` | Plan, 3D model and building cost for your plot. Made for Indian homes. | మీ ప్లాట్‌కు ప్లాన్, 3D మోడల్ మరియు నిర్మాణ ఖర్చు. భారతీయ ఇళ్ల కోసం. |
| `signInTile3d` | 3D model | 3D మోడల్ |
| `houseSectionPlot` | 1 · Your plot | 1 · మీ ప్లాట్ |
| `houseSectionHome` | 2 · Your home | 2 · మీ ఇల్లు |
| `houseMoreOptions` | More options · toilets, quality | మరిన్ని ఎంపికలు · టాయిలెట్లు, నాణ్యత |
| `houseFewerOptions` | Fewer options | తక్కువ ఎంపికలు |
| `housePackCardTitle` | House pack for your builder | మీ బిల్డర్ కోసం ఇంటి ప్యాక్ |
| `housePackCardBody` | Plan, 3D views and cost in one PDF | ప్లాన్, 3D చిత్రాలు మరియు ఖర్చు, ఒకే PDFలో |
| `housePackCardSend` | Send | పంపండి |
| `paywallPerkPlan` | Floor plan in your language | మీ భాషలో ఇంటి ప్లాన్ |
| `paywallPerk3d` | 3D model to share | షేర్ చేయడానికి 3D మోడల్ |
| `paywallPerkPack` | Cost and a PDF for your builder | ఖర్చు మరియు బిల్డర్ కోసం PDF |
| `profileSignedInWith` | Signed in with your mobile number | మీ మొబైల్ నంబర్‌తో సైన్ ఇన్ |
| `profilePremium` | Premium | ప్రీమియం |
| `profilePlansLeftLabel` | {n, plural, =1{plan left today} other{plans left today}} | {n, plural, other{ఈరోజు మిగిలిన ప్లాన్లు}} |
| `profilePlotsSavedLabel` | {n, plural, =1{plot saved} other{plots saved}} | {n, plural, other{సేవ్ చేసిన ప్లాట్లు}} |
| `profileHelp` | Help: call or WhatsApp | సహాయం: కాల్ లేదా WhatsApp |
| `profileWhatsApp` | WhatsApp | WhatsApp |
| `profilePolicies` | Terms and policies | నిబంధనలు మరియు విధానాలు |

## Tamil (`ta`, `app_ta.arb`)

| Key | English | Tamil |
|-----|---------|-------|
| `continueLabel` | Continue | தொடரவும் |
| `cancel` | Cancel | ரத்து செய் |
| `close` | Close | மூடு |
| `retry` | Try again | மீண்டும் முயலவும் |
| `languageTitle` | Choose your language | உங்கள் மொழியைத் தேர்வு செய்யவும் |
| `languageSubtitle` | अपनी भाषा चुनें | Choose your language |
| `language` | Language | மொழி |
| `bootstrapFailed` | {app} couldn't start | {app} தொடங்கவில்லை |
| `phoneWelcome` | Welcome to {app} | {app}-க்கு வரவேற்கிறோம் |
| `phoneSubtitle` | Enter your mobile number to sign in or create your account. | உள்நுழைய அல்லது புதிய கணக்கு உருவாக்க உங்கள் மொபைல் எண்ணை உள்ளிடவும். |
| `phoneLabel` | Mobile number | மொபைல் எண் |
| `phoneTestMode` | Test mode: no SMS is sent. | சோதனை முறை: SMS அனுப்பப்படாது. |
| `sendCode` | Send code | குறியீட்டை அனுப்பு |
| `phoneSmsNote` | We'll send a 6-digit code by SMS. | SMS மூலம் 6 இலக்க குறியீட்டை அனுப்புவோம். |
| `phoneEmpty` | Enter your mobile number. | உங்கள் மொபைல் எண்ணை உள்ளிடவும். |
| `phoneInvalidIndia` | Enter a valid 10-digit mobile number. | சரியான 10 இலக்க மொபைல் எண்ணை உள்ளிடவும். |
| `phoneInvalidOther` | Enter a valid mobile number. | சரியான மொபைல் எண்ணை உள்ளிடவும். |
| `countryLabel` | Country: {country}, +{code} | நாடு: {country}, +{code} |
| `countryTitle` | Choose your country | உங்கள் நாட்டைத் தேர்வு செய்யவும் |
| `countrySearchHint` | Search country or code | நாடு அல்லது குறியீட்டைத் தேடவும் |
| `countryNoMatch` | No country matches "{query}". | "{query}" உடன் பொருந்தும் நாடு இல்லை. |
| `changeNumber` | Change number | எண்ணை மாற்று |
| `otpTitle` | Enter the code | குறியீட்டை உள்ளிடவும் |
| `otpSentTo` | Sent by SMS to {phone} | {phone} எண்ணுக்கு SMS மூலம் அனுப்பப்பட்டது |
| `otpResendIn` | Resend code in {time} | {time} இல் மீண்டும் அனுப்பலாம் |
| `otpResend` | Resend code | குறியீட்டை மீண்டும் அனுப்பு |
| `otpTestMode` | Test mode: no SMS is sent. The code is {code}. | சோதனை முறை: SMS அனுப்பப்படாது. குறியீடு {code}. |
| `verify` | Verify | சரிபார் |
| `otpFieldLabel` | 6-digit code | 6 இலக்க குறியீடு |
| `legalConsentLead` | By continuing, you agree to our  | தொடர்வதன் மூலம், எங்கள்  |
| `termsOfService` | Terms of Service | சேவை விதிமுறைகள் |
| `legalAnd` |  and  |  மற்றும்  |
| `privacyPolicy` | Privacy Policy | தனியுரிமைக் கொள்கை |
| `legalConsentTail` | . |  ஆகியவற்றை ஏற்கிறீர்கள். |
| `refundPolicy` | Refund Policy | பணத்திருப்பக் கொள்கை |
| `cancellationPolicy` | Cancellation Policy | ரத்துக் கொள்கை |
| `logoLabel` | {app} logo | {app} லோகோ |
| `paywallUnlock` | Unlock {app} | {app}-ஐ அன்லாக் செய்யுங்கள் |
| `paywallFeaturePlan` | House floor plan | வீட்டு வரைபடம் |
| `paywallFeatureCost` | Cost estimate | செலவு மதிப்பீடு |
| `paywallFeatureShare` | Save and share | சேமித்துப் பகிரவும் |
| `paywallFeatureCancel` | Cancel anytime | எப்போது வேண்டுமானாலும் ரத்து |
| **MONEY** `paywallPayNow` | Pay Now {trial} | இப்போது {trial} செலுத்துங்கள் |
| `paywallUpiSelect` | Select UPI App | UPI ஆப்பைத் தேர்வு செய்யவும் |
| `paywallUpiSheetTitle` | Pay with UPI AutoPay | UPI AutoPay மூலம் செலுத்தவும் |
| `payingWith` | Paying with | பணம் செலுத்துவது |
| **MONEY** `autoPayMonth` | then {recurring}/month by UPI AutoPay · Cancel anytime | பிறகு {recurring}/மாதம் UPI AutoPay மூலம் · எப்போது வேண்டுமானாலும் ரத்து செய்யலாம் |
| **MONEY** `autoPayWeek` | then {recurring}/week by UPI AutoPay · Cancel anytime | பிறகு {recurring}/வாரம் UPI AutoPay மூலம் · எப்போது வேண்டுமானாலும் ரத்து செய்யலாம் |
| **MONEY** `priceLabelMonth` | {trial} today, then {recurring} a month | இன்று {trial}, பிறகு மாதம் {recurring} |
| **MONEY** `priceLabelWeek` | {trial} today, then {recurring} a week | இன்று {trial}, பிறகு வாரம் {recurring} |
| `paywallTestMode` | Test mode: no payment is taken. | சோதனை முறை: பணம் எடுக்கப்படாது. |
| `ratingLabel` | Rated {value} out of 5. {caption} | 5-க்கு {value} மதிப்பீடு. {caption} |
| `previewVideoLabel` | Preview video | முன்னோட்ட வீடியோ |
| `payOpeningUpi` | Opening your UPI app | உங்கள் UPI ஆப் திறக்கிறது |
| `payOpeningApp` | Opening {app} | {app} திறக்கிறது |
| `payConfirming` | Confirming your payment | உங்கள் பணம் செலுத்தலை உறுதிசெய்கிறோம் |
| `payPreparing` | Getting your payment ready | உங்கள் பணம் செலுத்தல் தயாராகிறது |
| `payKeepOpen` | This takes a few seconds. Please keep the app open. | இதற்கு சில விநாடிகள் ஆகும். ஆப்பைத் திறந்தே வைக்கவும். |
| `noUpiApp` | No UPI app was found on this phone. Install PhonePe, Google Pay, Paytm or BHIM, then come back. | இந்த போனில் UPI ஆப் எதுவும் இல்லை. PhonePe, Google Pay, Paytm அல்லது BHIM-ஐ நிறுவிவிட்டு திரும்ப வாருங்கள். |
| `errNetwork` | We couldn't reach the server. | சர்வரை அடைய முடியவில்லை. |
| `errNetworkHint` | Check your connection and try again. | இணைப்பைச் சரிபார்த்து மீண்டும் முயலவும். |
| `errTooMany` | Too many attempts. | பல முறை முயன்றுவிட்டீர்கள். |
| `errTooManyHint` | Wait a minute, then try again. | ஒரு நிமிடம் காத்திருந்து மீண்டும் முயலவும். |
| `errWrongCode` | That code isn't right, or it has expired. | இந்தக் குறியீடு சரியில்லை, அல்லது காலாவதியாகிவிட்டது. |
| `errWrongCodeHint` | Check the SMS, or ask for a new code. | SMS-ஐப் பார்க்கவும், அல்லது புதிய குறியீடு கேட்கவும். |
| `errSignedOut` | You have been signed out. Sign in again. | நீங்கள் வெளியேற்றப்பட்டீர்கள். மீண்டும் உள்நுழையவும். |
| `errCountry` | We can't send codes to this country yet. | இந்த நாட்டுக்கு இன்னும் குறியீடு அனுப்ப முடியாது. |
| `errCountryHint` | Use an Indian mobile number. | இந்திய மொபைல் எண்ணைப் பயன்படுத்தவும். |
| `errAlreadySubscribed` | Your subscription is already active. | உங்கள் சந்தா ஏற்கனவே செயலில் உள்ளது. |
| **MONEY** `errPlanChanged` | The price has changed. Please check it and try again. | விலை மாறிவிட்டது. சரிபார்த்து மீண்டும் முயலவும். |
| `errServer` | Something went wrong on our side. Try again. | எங்கள் பக்கம் ஏதோ தவறு நடந்தது. மீண்டும் முயலவும். |
| `errCodeHint` | Error code: {code} | பிழைக் குறியீடு: {code} |
| `errUpiUnavailable` | That UPI app couldn't be opened. | அந்த UPI ஆப்பைத் திறக்க முடியவில்லை. |
| `errUpiUnavailableHint` | Choose another UPI app. | வேறு UPI ஆப்பைத் தேர்வு செய்யவும். |
| `errDeclined` | The payment didn't go through. | பணம் செலுத்தல் நடக்கவில்லை. |
| **MONEY** `errDeclinedHint` | Nothing was charged. Try again, or use another UPI app. | பணம் எதுவும் எடுக்கப்படவில்லை. மீண்டும் முயலவும், அல்லது வேறு UPI ஆப்பைப் பயன்படுத்தவும். |
| `errPending` | We're still confirming your payment. | உங்கள் பணம் செலுத்தலை இன்னும் உறுதிசெய்து வருகிறோம். |
| `errPendingHint` | This can take a minute. If the payment went through, you will be let in on your own. | இதற்கு ஒரு நிமிடம் ஆகலாம். பணம் செலுத்தப்பட்டிருந்தால், நீங்கள் தானாக உள்ளே செல்வீர்கள். |
| **MONEY** `errSlowNetworkHint` | Check your connection and try again. Nothing was charged. | இணைப்பைச் சரிபார்த்து மீண்டும் முயலவும். பணம் எதுவும் எடுக்கப்படவில்லை. |
| `errUnsupported` | Payments are not available on this device. | இந்த போனில் பணம் செலுத்தல் கிடைக்காது. |
| `errGeneric` | Something went wrong. | ஏதோ தவறு நடந்தது. |
| `profileTitle` | Profile | சுயவிவரம் |
| `account` | Account | கணக்கு |
| `aboutApp` | About {app} | {app} பற்றி |
| `aboutSubtitle` | Contact us, terms and policies | எங்களைத் தொடர்புகொள்ள, விதிமுறைகள், கொள்கைகள் |
| `logOut` | Log out | வெளியேறு |
| `logOutTitle` | Log out? | வெளியேறவா? |
| `logOutBody` | Your plans and costs are saved with your number and will be here when you sign back in. | உங்கள் வரைபடங்களும் செலவுகளும் உங்கள் எண்ணுடன் சேமிக்கப்பட்டுள்ளன. மீண்டும் உள்நுழைந்தால் இங்கேயே இருக்கும். |
| `signedIn` | Signed in | உள்நுழைந்துள்ளீர்கள் |
| `callUs` | Call us | எங்களை அழைக்கவும் |
| `emailUs` | Email us | எங்களுக்கு மின்னஞ்சல் அனுப்பவும் |
| `appVersion` | Version {version} ({build}) | பதிப்பு {version} ({build}) |
| `houseTabHome` | Home | முகப்பு |
| `houseTabHistory` | History | வரலாறு |
| `houseHomeTitle` | House plan | வீட்டு வரைபடம் |
| `houseHomeSubtitle` | Fill in your plot to get a plan and what it will cost | மனை விவரங்களை நிரப்பி, வரைபடமும் செலவும் பெறுங்கள் |
| `houseSettings` | Settings | அமைப்புகள் |
| `housePlansLeft` | {n, plural, =1{1 plan left today} other{{n} plans left today}} | {n, plural, =1{இன்று 1 வரைபடம் மீதம்} other{இன்று {n} வரைபடங்கள் மீதம்}} |
| `houseNoPlansLeft` | Today's limit reached | இன்றைய வரம்பு முடிந்தது |
| `houseFieldPincode` | Where you are building (pincode) | கட்டும் இடம் (பின்கோடு) |
| `houseFieldWidth` | Width at the front | முன்பக்க அகலம் |
| `houseFieldWidthHint` | Along the road | சாலையை ஒட்டி |
| `houseFieldLength` | Depth of the plot | மனையின் நீளம் |
| `houseFieldLengthHint` | From the road to the back | சாலையிலிருந்து பின்புறம் வரை |
| `houseFeet` | ft | ft |
| `houseFieldFloors` | How many floors | எத்தனை தளங்கள் |
| `houseFieldQuality` | Build quality | கட்டுமானத் தரம் |
| `houseQualityBasic` | Basic | அடிப்படை |
| `houseQualityStandard` | Standard | நிலையான |
| `houseQualityPremium` | Premium | பிரீமியம் |
| `houseFieldScope` | What you are building | என்ன கட்டுகிறீர்கள் |
| `houseScopeFull` | Whole house | முழு வீடு |
| `houseScopeStructure` | Structure only | கட்டமைப்பு மட்டும் |
| `houseScopeFinishing` | Finishing only | ஃபினிஷிங் மட்டும் |
| `houseMakeNaksha` | Make the house plan | வீட்டு வரைபடம் உருவாக்கு |
| `houseGetKharcha` | Get the building cost | கட்டுமானச் செலவை அறியவும் |
| `housePincodeError` | Enter a valid 6-digit pincode | சரியான 6 இலக்க பின்கோடை எழுதவும் |
| `houseSideError` | Enter a whole number from 10 to 200 | 10 முதல் 200 வரை ஒரு முழு எண்ணை எழுதவும் |
| `houseMakingNakshaTitle` | Your house plan is being made… | உங்கள் வீட்டு வரைபடம் உருவாகிறது… |
| `houseMakingNakshaStep1` | Reading the size of the plot | மனையின் அளவு பார்க்கப்படுகிறது |
| `houseMakingNakshaStep2` | Choosing the rooms | அறைகள் தேர்வு செய்யப்படுகின்றன |
| `houseMakingNakshaStep3` | Fitting the rooms to the plot | அறைகள் மனையில் பொருத்தப்படுகின்றன |
| `houseMakingNakshaStep4` | Placing the doors | கதவுகள் வைக்கப்படுகின்றன |
| `houseMakingKharchaTitle` | Working out the cost… | செலவு கணக்கிடப்படுகிறது… |
| `houseMakingKharchaStep1` | Working out the built-up area | மொத்தப் பரப்பு கணக்கிடப்படுகிறது |
| `houseMakingKharchaStep2` | Applying the rate | விலை விகிதம் பயன்படுத்தப்படுகிறது |
| `houseMakingKharchaStep3` | Splitting the cost into heads | செலவு பிரிக்கப்படுகிறது |
| `houseMakingNote` | This can take about a minute. Please keep the screen open. | இதற்கு சுமார் ஒரு நிமிடம் ஆகலாம். திரையைத் திறந்தே வைக்கவும். |
| `houseNaksha` | Plan | வரைபடம் |
| `houseKharcha` | Cost | செலவு |
| `houseFloor0` | Ground floor | தரைத் தளம் |
| `houseFloor1` | First floor | முதல் தளம் |
| `houseFloor2` | Second floor | இரண்டாம் தளம் |
| `houseFloor3` | Third floor | மூன்றாம் தளம் |
| `houseFloorAbove` | Floor {n} | தளம் {n} |
| `houseRoad` | ROAD | சாலை |
| `houseChange` | Another design | வேறு வடிவமைப்பு |
| `houseUsesOnePlan` | Uses 1 of today's plans | இன்றைய வரைபடங்களில் 1 பயன்படும் |
| `houseGetKharchaForThis` | Get the cost of building this | இதைக் கட்டும் செலவை அறியவும் |
| `houseMakeNakshaForThis` | Make the plan for this | இதற்கு வரைபடம் உருவாக்கு |
| `houseViewNaksha` | View plan | வரைபடம் பார் |
| `houseViewKharcha` | View cost | செலவு பார் |
| `houseShare` | Share | பகிர் |
| `houseShareCaption` | Made with {app} | {app} மூலம் உருவாக்கப்பட்டது |
| `houseNoNakshaYet` | The plan for this plot has not been made yet | இந்த மனையின் வரைபடம் இன்னும் உருவாக்கப்படவில்லை |
| `houseNoKharchaYet` | The cost for this plot has not been worked out yet | இந்த மனையின் செலவு இன்னும் கணக்கிடப்படவில்லை |
| `houseNakshaInProgress` | In progress… | உருவாகிறது… |
| `houseNakshaFailed` | The plan could not be made. Please try again. | வரைபடம் உருவாக்க முடியவில்லை. மீண்டும் முயலவும். |
| `houseConceptNote` | This is a first sketch, to get ideas from. Have an engineer or architect check it before you build. | இது யோசனைகளுக்கான முதல் வரைவு மட்டுமே. கட்டும் முன் ஒரு பொறியாளர் அல்லது கட்டடக் கலைஞரிடம் கட்டாயம் சரிபார்க்கவும். |
| `houseEstimate` | Estimated cost | மதிப்பிடப்பட்ட செலவு |
| `houseEstimateRange` | Between {low} and {high} | {low} முதல் {high} வரை |
| **MONEY** `houseEstimateNote` | This is an estimate, not a quotation. The real cost depends on the place, material prices and your contractor. | இது மதிப்பீடு மட்டுமே, விலைப்புள்ளி அல்ல. உண்மையான செலவு இடம், பொருள் விலை, உங்கள் ஒப்பந்ததாரரைப் பொறுத்து மாறும். |
| `houseStatArea` | Built-up area | மொத்தப் பரப்பு |
| `houseStatRate` | Rate | விகிதம் |
| `houseStatFloors` | Floors | தளங்கள் |
| `houseBreakdown` | Where the money goes | பணம் எங்கே செல்கிறது |
| `houseSqft` | sq ft | ச.அடி |
| `housePerSqft` | per sq ft | ஒரு ச.அடிக்கு |
| `houseLakh` | lakh | லட்சம் |
| `houseCrore` | crore | கோடி |
| `houseThousand` | thousand | ஆயிரம் |
| `houseCostCement` | Cement | சிமெண்ட் |
| `houseCostSteel` | Steel | கம்பி (ஸ்டீல்) |
| `houseCostSand` | Sand and aggregate | மணல் மற்றும் ஜல்லி |
| `houseCostBricks` | Bricks / blocks | செங்கல் / பிளாக் |
| `houseCostLabour` | Labour | கூலி |
| `houseCostFlooring` | Flooring and tiles | தரை மற்றும் டைல்ஸ் |
| `houseCostDoorsWindows` | Doors and windows | கதவுகள் மற்றும் ஜன்னல்கள் |
| `houseCostElectrical` | Electrical | மின் வேலை |
| `houseCostPlumbing` | Plumbing and sanitary | பிளம்பிங் மற்றும் சானிட்டரி |
| `houseCostPaint` | Putty and paint | புட்டி மற்றும் பெயிண்ட் |
| `houseRoomLiving` | Living | வரவேற்பறை |
| `houseRoomDining` | Dining | சாப்பாட்டு அறை |
| `houseRoomKitchen` | Kitchen | சமையலறை |
| `houseRoomBedroom` | Bedroom | படுக்கையறை |
| `houseRoomMasterBedroom` | Master bedroom | முதன்மைப் படுக்கையறை |
| `houseRoomToilet` | Toilet | கழிவறை |
| `houseRoomPooja` | Pooja | பூஜை அறை |
| `houseRoomParking` | Parking | பார்க்கிங் |
| `houseRoomStore` | Store | ஸ்டோர் |
| `houseRoomUtility` | Utility | யுட்டிலிட்டி |
| `houseRoomBalcony` | Balcony | பால்கனி |
| `houseRoomStudy` | Study | படிப்பறை |
| `houseRoomLounge` | Lounge | லவுஞ்ச் |
| `houseRoomShop` | Shop | கடை |
| `houseRoomStairs` | Stairs | படிக்கட்டு |
| `houseRoomOther` | Room | அறை |
| `houseHistoryTitle` | History | வரலாறு |
| `houseHistorySubtitle` | Your saved plans and costs | நீங்கள் சேமித்த வரைபடங்களும் செலவுகளும் |
| `houseHistoryEmptyTitle` | Nothing here yet | இங்கே இன்னும் எதுவும் இல்லை |
| `houseHistoryEmptyBody` | Plans and costs you make will be saved here. | நீங்கள் உருவாக்கும் வரைபடங்களும் செலவுகளும் இங்கே சேமிக்கப்படும். |
| `houseHistoryError` | Your history could not be opened | வரலாற்றைத் திறக்க முடியவில்லை |
| `houseToday` | Today | இன்று |
| `houseErrorDailyLimit` | You have reached today's limit. Come back tomorrow. | இன்றைய வரம்பை அடைந்துவிட்டீர்கள். நாளை மீண்டும் வாருங்கள். |
| `houseErrorChangesUnavailable` | Changing a design is not available right now. | வடிவமைப்பை மாற்றுவது இப்போது கிடைக்கவில்லை. |
| `houseErrorChangesFailed` | The change could not be made just now. Your plan was given back; try again in a little while. | இப்போது மாற்றம் செய்ய முடியவில்லை. உங்கள் வரைபடம் திருப்பித் தரப்பட்டது, சிறிது நேரம் கழித்து முயலவும். |
| `houseErrorChangesNotApplied` | That change could not be made to the plan. Say plainly which rooms to change and try again. | அந்த மாற்றத்தை வரைபடத்தில் செய்ய முடியவில்லை. எந்த அறைகளை மாற்ற வேண்டும் என்று தெளிவாக எழுதி மீண்டும் முயலவும். |
| `houseErrorFailed` | It could not be made right now. Please try again. | இப்போது உருவாக்க முடியவில்லை. மீண்டும் முயலவும். |
| `houseErrorNetwork` | No internet. Check your connection and try again. | இணையம் இல்லை. இணைப்பைச் சரிபார்த்து மீண்டும் முயலவும். |
| `houseErrorSignedOut` | You have been signed out. Sign in again. | நீங்கள் வெளியேற்றப்பட்டீர்கள். மீண்டும் உள்நுழையவும். |
| `houseErrorSubscriptionRequired` | You need a subscription to make plans and costs. | வரைபடங்களும் செலவுகளும் உருவாக்க சந்தா தேவை. |
| `house3dTab` | 3D | 3D |
| `house3dInside` | Inside | உள்ளே |
| `house3dOutside` | Outside | வெளியே |
| `house3dAllFloors` | All | அனைத்தும் |
| `house3dHint` | Drag to turn · pinch to zoom | சுழற்ற விரலால் இழுக்கவும் · பெரிதாக்க இரண்டு விரல்களால் விரிக்கவும் |
| `house3dLabel` | 3D model of the house | வீட்டின் 3D மாதிரி |
| `housePackButton` | Share house pack (PDF) | வீட்டுத் தொகுப்பை (PDF) பகிர் |
| `housePackMaking` | Making your house pack… | உங்கள் வீட்டுத் தொகுப்பு தயாராகிறது… |
| `housePackFailed` | The house pack could not be made. Please try again. | வீட்டுத் தொகுப்பை உருவாக்க முடியவில்லை. மீண்டும் முயற்சிக்கவும். |
| `housePackTitle` | House pack | வீட்டுத் தொகுப்பு |
| `housePackSubtitle` | Plan, 3D views and cost of your house, to show your builder or mistri. | உங்கள் வீட்டின் வரைபடம், 3D படங்கள் மற்றும் செலவு — உங்கள் கட்டுநர் அல்லது மேஸ்திரியிடம் காட்ட. |
| `housePackPincode` | Pincode | பின்கோடு |
| `housePackPlotSize` | Plot size | மனையின் அளவு |
| `housePackDate` | Date | தேதி |
| `housePackFront` | Outside, from the road | வெளியே, சாலையிலிருந்து |
| `housePackMoreSides` | Outside, from two more sides | வெளியே, இன்னும் இரண்டு பக்கங்களிலிருந்து |
| `housePackBackLeft` | From the back, left | பின்புறம், இடது பக்கத்திலிருந்து |
| `housePackRight` | From the right | வலது பக்கத்திலிருந்து |
| `housePackInside` | Inside, in 3D | உள்ளே, 3D-இல் |
| `housePackRooms` | Rooms | அறைகள் |
| `housePackRoom` | Room | அறை |
| `housePackSize` | Size | அளவு |
| `housePackArea` | Area | பரப்பளவு |
| `housePackNoCost` | Cost: not worked out yet. Open the Cost tab in the app to get it. | செலவு: இன்னும் கணக்கிடப்படவில்லை. செயலியில் செலவு தாவலைத் திறந்து பெறுங்கள். |
| `housePackPage` | Page {n} of {total} | பக்கம் {n} / {total} |
| `houseChoicesTitle` | Your choices | உங்கள் தேர்வுகள் |
| `houseChoiceAuto` | Auto | தானாக |
| `houseChoiceBedrooms` | Bedrooms | படுக்கையறைகள் |
| `houseChoiceToilets` | Toilets | கழிவறைகள் |
| `houseToiletCommon` | Common only | பொது மட்டும் |
| `houseToiletOneAttached` | One attached | ஒன்று இணைந்தது |
| `houseToiletAllAttached` | All attached | அனைத்தும் இணைந்தவை |
| `houseChoiceParking` | Parking | பார்க்கிங் |
| `houseParkingNone` | None | வேண்டாம் |
| `houseParkingBike` | Bike | பைக் |
| `houseParkingCar1` | 1 car | 1 கார் |
| `houseParkingCar2` | 2 cars | 2 கார்கள் |
| `houseChoiceFacing` | Which side is the road? | சாலை எந்த திசையில் உள்ளது? |
| `houseFacingN` | North | வடக்கு |
| `houseFacingE` | East | கிழக்கு |
| `houseFacingS` | South | தெற்கு |
| `houseFacingW` | West | மேற்கு |
| `houseChoiceAlso` | Also want | மேலும் வேண்டும் |
| `houseChoiceVastu` | Follow Vastu | வாஸ்து படி |
| `houseChangeChoices` | Change choices | தேர்வுகளை மாற்று |
| `houseChoicesSheetTitle` | Change your choices | உங்கள் தேர்வுகளை மாற்றுங்கள் |
| `houseChoicesSheetConfirm` | Make new plan | புதிய வரைபடம் உருவாக்கு |
| `houseDesignOf` | Design {n} of {total} | வடிவமைப்பு {n} / {total} |
| `houseNoteBedroomsShort` | Fewer bedrooms than you asked for fit on this plot. | இந்த மனையில் நீங்கள் கேட்டதைவிட குறைவான படுக்கையறைகளே பொருந்தின. |
| `houseNoteRoomDropped` | There was no room for: {room} | இதற்கு இடம் இல்லை: {room} |
| `houseNoteParkingReduced` | Less parking than you asked for fits on this plot. | இந்த மனையில் கேட்டதைவிட குறைவான பார்க்கிங்கே பொருந்தியது. |
| `houseNoteVastu` | Vastu could not be followed for: {rule} | இந்த வாஸ்து விதியைப் பின்பற்ற முடியவில்லை: {rule} |
| `houseVastuKitchenSe` | kitchen in the south-east | தென்கிழக்கில் சமையலறை |
| `houseVastuMasterSw` | master bedroom in the south-west | தென்மேற்கில் முதன்மைப் படுக்கையறை |
| `houseVastuPoojaNe` | pooja room in the north-east | வடகிழக்கில் பூஜை அறை |
| `houseVastuNoToiletNe` | no toilet in the north-east | வடகிழக்கில் கழிவறை கூடாது |
| `houseVastuStairsSw` | stairs in the south or west | தெற்கு அல்லது மேற்கில் படிக்கட்டு |
| `houseNoteNoPassage` | The plot is too narrow for a passage: the rooms open into each other. | மனை நடைபாதைக்கு மிகவும் குறுகலாக உள்ளது: அறைகள் ஒன்றுக்குள் ஒன்று திறக்கின்றன. |
| `houseNoteUpperUnplanned` | The plot is too small for stairs: the floors above are left open. | மனை படிக்கட்டுக்கு மிகவும் சிறியது: மேல் தளங்கள் திறந்தபடி விடப்பட்டுள்ளன. |
| `houseRoomPassage` | Passage | நடைபாதை |
| `houseRoomPorch` | Porch | போர்ட்டிகோ |
| `houseRoomDress` | Dressing | உடை அறை |
| `houseRoomOpenSpace` | Open space | திறந்த வெளி |
| `houseRoomGarden` | Garden | தோட்டம் |
| `houseRoomTerrace` | Terrace | மொட்டை மாடி |
| `housePoojaRoom` | Pooja room | பூஜை அறை |
| `otpChange` | Change | மாற்று |
| `otpAutoFill` | We fill it in for you when the SMS arrives | SMS வந்ததும் குறியீடு தானாக நிரப்பப்படும் |
| `otpNotReceived` | Didn’t get it? | குறியீடு வரவில்லையா? |
| `signInHeadline` | Your house plan, ready in a minute | உங்கள் வீட்டின் வரைபடம், ஒரு நிமிடத்தில் தயார் |
| `signInPitch` | Plan, 3D model and building cost for your plot. Made for Indian homes. | உங்கள் மனைக்கு வரைபடம், 3D மாதிரி மற்றும் கட்டுமானச் செலவு. இந்திய வீடுகளுக்காக. |
| `signInTile3d` | 3D model | 3D மாதிரி |
| `houseSectionPlot` | 1 · Your plot | 1 · உங்கள் மனை |
| `houseSectionHome` | 2 · Your home | 2 · உங்கள் வீடு |
| `houseMoreOptions` | More options · toilets, quality | மேலும் தேர்வுகள் · கழிப்பறைகள், தரம் |
| `houseFewerOptions` | Fewer options | குறைவான தேர்வுகள் |
| `housePackCardTitle` | House pack for your builder | உங்கள் கட்டுநருக்கான வீட்டுத் தொகுப்பு |
| `housePackCardBody` | Plan, 3D views and cost in one PDF | வரைபடம், 3D படங்கள், செலவு, ஒரே PDF-ல் |
| `housePackCardSend` | Send | அனுப்பு |
| `paywallPerkPlan` | Floor plan in your language | உங்கள் மொழியில் வீட்டு வரைபடம் |
| `paywallPerk3d` | 3D model to share | பகிர 3D மாதிரி |
| `paywallPerkPack` | Cost and a PDF for your builder | செலவு மற்றும் கட்டுநருக்கு PDF |
| `profileSignedInWith` | Signed in with your mobile number | உங்கள் மொபைல் எண்ணில் உள்நுழைந்துள்ளீர்கள் |
| `profilePremium` | Premium | பிரீமியம் |
| `profilePlansLeftLabel` | {n, plural, =1{plan left today} other{plans left today}} | {n, plural, other{இன்று மீதமுள்ள வரைபடங்கள்}} |
| `profilePlotsSavedLabel` | {n, plural, =1{plot saved} other{plots saved}} | {n, plural, other{சேமித்த மனைகள்}} |
| `profileHelp` | Help: call or WhatsApp | உதவி: அழைப்பு அல்லது WhatsApp |
| `profileWhatsApp` | WhatsApp | WhatsApp |
| `profilePolicies` | Terms and policies | விதிமுறைகள் மற்றும் கொள்கைகள் |

## Kannada (`kn`, `app_kn.arb`)

| Key | English | Kannada |
|-----|---------|---------|
| `continueLabel` | Continue | ಮುಂದುವರಿಸಿ |
| `cancel` | Cancel | ರದ್ದುಮಾಡಿ |
| `close` | Close | ಮುಚ್ಚಿ |
| `retry` | Try again | ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ |
| `languageTitle` | Choose your language | ನಿಮ್ಮ ಭಾಷೆ ಆಯ್ಕೆಮಾಡಿ |
| `languageSubtitle` | अपनी भाषा चुनें | Choose your language |
| `language` | Language | ಭಾಷೆ |
| `bootstrapFailed` | {app} couldn't start | {app} ಪ್ರಾರಂಭವಾಗಲಿಲ್ಲ |
| `phoneWelcome` | Welcome to {app} | {app} ಗೆ ಸ್ವಾಗತ |
| `phoneSubtitle` | Enter your mobile number to sign in or create your account. | ಸೈನ್ ಇನ್ ಮಾಡಲು ಅಥವಾ ಹೊಸ ಖಾತೆ ತೆರೆಯಲು ನಿಮ್ಮ ಮೊಬೈಲ್ ನಂಬರ್ ಹಾಕಿ. |
| `phoneLabel` | Mobile number | ಮೊಬೈಲ್ ನಂಬರ್ |
| `phoneTestMode` | Test mode: no SMS is sent. | ಟೆಸ್ಟ್ ಮೋಡ್: SMS ಕಳುಹಿಸುವುದಿಲ್ಲ. |
| `sendCode` | Send code | ಕೋಡ್ ಕಳುಹಿಸಿ |
| `phoneSmsNote` | We'll send a 6-digit code by SMS. | ನಾವು SMS ಮೂಲಕ 6 ಅಂಕಿಯ ಕೋಡ್ ಕಳುಹಿಸುತ್ತೇವೆ. |
| `phoneEmpty` | Enter your mobile number. | ನಿಮ್ಮ ಮೊಬೈಲ್ ನಂಬರ್ ಹಾಕಿ. |
| `phoneInvalidIndia` | Enter a valid 10-digit mobile number. | ಸರಿಯಾದ 10 ಅಂಕಿಯ ಮೊಬೈಲ್ ನಂಬರ್ ಹಾಕಿ. |
| `phoneInvalidOther` | Enter a valid mobile number. | ಸರಿಯಾದ ಮೊಬೈಲ್ ನಂಬರ್ ಹಾಕಿ. |
| `countryLabel` | Country: {country}, +{code} | ದೇಶ: {country}, +{code} |
| `countryTitle` | Choose your country | ನಿಮ್ಮ ದೇಶ ಆಯ್ಕೆಮಾಡಿ |
| `countrySearchHint` | Search country or code | ದೇಶ ಅಥವಾ ಕೋಡ್ ಹುಡುಕಿ |
| `countryNoMatch` | No country matches "{query}". | "{query}" ಗೆ ಹೊಂದುವ ದೇಶವಿಲ್ಲ. |
| `changeNumber` | Change number | ನಂಬರ್ ಬದಲಿಸಿ |
| `otpTitle` | Enter the code | ಕೋಡ್ ಹಾಕಿ |
| `otpSentTo` | Sent by SMS to {phone} | {phone} ಗೆ SMS ಮೂಲಕ ಕಳುಹಿಸಲಾಗಿದೆ |
| `otpResendIn` | Resend code in {time} | {time} ನಂತರ ಮತ್ತೆ ಕಳುಹಿಸಿ |
| `otpResend` | Resend code | ಕೋಡ್ ಮತ್ತೆ ಕಳುಹಿಸಿ |
| `otpTestMode` | Test mode: no SMS is sent. The code is {code}. | ಟೆಸ್ಟ್ ಮೋಡ್: SMS ಕಳುಹಿಸುವುದಿಲ್ಲ. ಕೋಡ್ {code}. |
| `verify` | Verify | ಪರಿಶೀಲಿಸಿ |
| `otpFieldLabel` | 6-digit code | 6 ಅಂಕಿಯ ಕೋಡ್ |
| `legalConsentLead` | By continuing, you agree to our  | ಮುಂದುವರಿದರೆ ನೀವು ನಮ್ಮ  |
| `termsOfService` | Terms of Service | ಸೇವಾ ನಿಯಮಗಳು |
| `legalAnd` |  and  |  ಮತ್ತು  |
| `privacyPolicy` | Privacy Policy | ಗೌಪ್ಯತಾ ನೀತಿ |
| `legalConsentTail` | . |  ಒಪ್ಪುತ್ತೀರಿ. |
| `refundPolicy` | Refund Policy | ಮರುಪಾವತಿ ನೀತಿ |
| `cancellationPolicy` | Cancellation Policy | ರದ್ದತಿ ನೀತಿ |
| `logoLabel` | {app} logo | {app} ಲೋಗೋ |
| `paywallUnlock` | Unlock {app} | {app} ಅನ್‌ಲಾಕ್ ಮಾಡಿ |
| `paywallFeaturePlan` | House floor plan | ಮನೆಯ ನಕ್ಷೆ |
| `paywallFeatureCost` | Cost estimate | ಖರ್ಚಿನ ಅಂದಾಜು |
| `paywallFeatureShare` | Save and share | ಸೇವ್ ಮಾಡಿ ಹಂಚಿಕೊಳ್ಳಿ |
| `paywallFeatureCancel` | Cancel anytime | ಯಾವಾಗ ಬೇಕಾದರೂ ರದ್ದು |
| **MONEY** `paywallPayNow` | Pay Now {trial} | ಈಗ {trial} ಪಾವತಿಸಿ |
| `paywallUpiSelect` | Select UPI App | UPI ಆ್ಯಪ್ ಆಯ್ಕೆಮಾಡಿ |
| `paywallUpiSheetTitle` | Pay with UPI AutoPay | UPI AutoPay ಮೂಲಕ ಪಾವತಿಸಿ |
| `payingWith` | Paying with | ಪಾವತಿ ಇದರಿಂದ |
| **MONEY** `autoPayMonth` | then {recurring}/month by UPI AutoPay · Cancel anytime | ನಂತರ {recurring}/ತಿಂಗಳು UPI AutoPay ಮೂಲಕ · ಯಾವಾಗ ಬೇಕಾದರೂ ರದ್ದುಮಾಡಿ |
| **MONEY** `autoPayWeek` | then {recurring}/week by UPI AutoPay · Cancel anytime | ನಂತರ {recurring}/ವಾರ UPI AutoPay ಮೂಲಕ · ಯಾವಾಗ ಬೇಕಾದರೂ ರದ್ದುಮಾಡಿ |
| **MONEY** `priceLabelMonth` | {trial} today, then {recurring} a month | ಇಂದು {trial}, ನಂತರ ತಿಂಗಳಿಗೆ {recurring} |
| **MONEY** `priceLabelWeek` | {trial} today, then {recurring} a week | ಇಂದು {trial}, ನಂತರ ವಾರಕ್ಕೆ {recurring} |
| `paywallTestMode` | Test mode: no payment is taken. | ಟೆಸ್ಟ್ ಮೋಡ್: ಹಣ ಕಡಿತವಾಗುವುದಿಲ್ಲ. |
| `ratingLabel` | Rated {value} out of 5. {caption} | 5 ರಲ್ಲಿ {value} ರೇಟಿಂಗ್. {caption} |
| `previewVideoLabel` | Preview video | ಮುನ್ನೋಟ ವೀಡಿಯೊ |
| `payOpeningUpi` | Opening your UPI app | ನಿಮ್ಮ UPI ಆ್ಯಪ್ ತೆರೆಯುತ್ತಿದೆ |
| `payOpeningApp` | Opening {app} | {app} ತೆರೆಯುತ್ತಿದೆ |
| `payConfirming` | Confirming your payment | ನಿಮ್ಮ ಪಾವತಿಯನ್ನು ಖಚಿತಪಡಿಸುತ್ತಿದ್ದೇವೆ |
| `payPreparing` | Getting your payment ready | ನಿಮ್ಮ ಪಾವತಿ ಸಿದ್ಧವಾಗುತ್ತಿದೆ |
| `payKeepOpen` | This takes a few seconds. Please keep the app open. | ಇದಕ್ಕೆ ಕೆಲವು ಸೆಕೆಂಡುಗಳು ಬೇಕು. ದಯವಿಟ್ಟು ಆ್ಯಪ್ ತೆರೆದೇ ಇಡಿ. |
| `noUpiApp` | No UPI app was found on this phone. Install PhonePe, Google Pay, Paytm or BHIM, then come back. | ಈ ಫೋನ್‌ನಲ್ಲಿ ಯಾವುದೇ UPI ಆ್ಯಪ್ ಸಿಗಲಿಲ್ಲ. PhonePe, Google Pay, Paytm ಅಥವಾ BHIM ಇನ್‌ಸ್ಟಾಲ್ ಮಾಡಿ, ನಂತರ ಮರಳಿ ಬನ್ನಿ. |
| `errNetwork` | We couldn't reach the server. | ಸರ್ವರ್ ತಲುಪಲು ಆಗಲಿಲ್ಲ. |
| `errNetworkHint` | Check your connection and try again. | ಸಂಪರ್ಕ ಪರಿಶೀಲಿಸಿ ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ. |
| `errTooMany` | Too many attempts. | ತುಂಬಾ ಸಲ ಪ್ರಯತ್ನಿಸಿದ್ದೀರಿ. |
| `errTooManyHint` | Wait a minute, then try again. | ಒಂದು ನಿಮಿಷ ಕಾದು ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ. |
| `errWrongCode` | That code isn't right, or it has expired. | ಈ ಕೋಡ್ ಸರಿಯಿಲ್ಲ, ಅಥವಾ ಅದರ ಅವಧಿ ಮುಗಿದಿದೆ. |
| `errWrongCodeHint` | Check the SMS, or ask for a new code. | SMS ನೋಡಿ, ಅಥವಾ ಹೊಸ ಕೋಡ್ ಕೇಳಿ. |
| `errSignedOut` | You have been signed out. Sign in again. | ನೀವು ಲಾಗ್ ಔಟ್ ಆಗಿದ್ದೀರಿ. ಮತ್ತೆ ಸೈನ್ ಇನ್ ಮಾಡಿ. |
| `errCountry` | We can't send codes to this country yet. | ಈ ದೇಶಕ್ಕೆ ಇನ್ನೂ ಕೋಡ್ ಕಳುಹಿಸಲು ಆಗುವುದಿಲ್ಲ. |
| `errCountryHint` | Use an Indian mobile number. | ಭಾರತದ ಮೊಬೈಲ್ ನಂಬರ್ ಬಳಸಿ. |
| `errAlreadySubscribed` | Your subscription is already active. | ನಿಮ್ಮ ಚಂದಾದಾರಿಕೆ ಈಗಾಗಲೇ ಸಕ್ರಿಯವಾಗಿದೆ. |
| **MONEY** `errPlanChanged` | The price has changed. Please check it and try again. | ಬೆಲೆ ಬದಲಾಗಿದೆ. ದಯವಿಟ್ಟು ನೋಡಿ ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ. |
| `errServer` | Something went wrong on our side. Try again. | ನಮ್ಮ ಕಡೆಯಿಂದ ಏನೋ ತಪ್ಪಾಗಿದೆ. ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ. |
| `errCodeHint` | Error code: {code} | ದೋಷ ಕೋಡ್: {code} |
| `errUpiUnavailable` | That UPI app couldn't be opened. | ಆ UPI ಆ್ಯಪ್ ತೆರೆಯಲು ಆಗಲಿಲ್ಲ. |
| `errUpiUnavailableHint` | Choose another UPI app. | ಬೇರೆ UPI ಆ್ಯಪ್ ಆಯ್ಕೆಮಾಡಿ. |
| `errDeclined` | The payment didn't go through. | ಪಾವತಿ ಆಗಲಿಲ್ಲ. |
| **MONEY** `errDeclinedHint` | Nothing was charged. Try again, or use another UPI app. | ಯಾವುದೇ ಹಣ ಕಡಿತವಾಗಿಲ್ಲ. ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ, ಅಥವಾ ಬೇರೆ UPI ಆ್ಯಪ್ ಬಳಸಿ. |
| `errPending` | We're still confirming your payment. | ನಿಮ್ಮ ಪಾವತಿಯನ್ನು ಇನ್ನೂ ಖಚಿತಪಡಿಸುತ್ತಿದ್ದೇವೆ. |
| `errPendingHint` | This can take a minute. If the payment went through, you will be let in on your own. | ಇದಕ್ಕೆ ಒಂದು ನಿಮಿಷ ಆಗಬಹುದು. ಪಾವತಿ ಆಗಿದ್ದರೆ, ನೀವು ತಾನಾಗಿಯೇ ಒಳಗೆ ಹೋಗುತ್ತೀರಿ. |
| **MONEY** `errSlowNetworkHint` | Check your connection and try again. Nothing was charged. | ಸಂಪರ್ಕ ಪರಿಶೀಲಿಸಿ ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ. ಯಾವುದೇ ಹಣ ಕಡಿತವಾಗಿಲ್ಲ. |
| `errUnsupported` | Payments are not available on this device. | ಈ ಫೋನ್‌ನಲ್ಲಿ ಪಾವತಿ ಲಭ್ಯವಿಲ್ಲ. |
| `errGeneric` | Something went wrong. | ಏನೋ ತಪ್ಪಾಗಿದೆ. |
| `profileTitle` | Profile | ಪ್ರೊಫೈಲ್ |
| `account` | Account | ಖಾತೆ |
| `aboutApp` | About {app} | {app} ಬಗ್ಗೆ |
| `aboutSubtitle` | Contact us, terms and policies | ನಮ್ಮನ್ನು ಸಂಪರ್ಕಿಸಿ, ನಿಯಮಗಳು ಮತ್ತು ನೀತಿಗಳು |
| `logOut` | Log out | ಲಾಗ್ ಔಟ್ |
| `logOutTitle` | Log out? | ಲಾಗ್ ಔಟ್ ಮಾಡಬೇಕೇ? |
| `logOutBody` | Your plans and costs are saved with your number and will be here when you sign back in. | ನಿಮ್ಮ ನಕ್ಷೆಗಳು ಮತ್ತು ಖರ್ಚುಗಳು ನಿಮ್ಮ ನಂಬರ್ ಜೊತೆ ಸೇವ್ ಆಗಿವೆ. ಮತ್ತೆ ಸೈನ್ ಇನ್ ಮಾಡಿದಾಗ ಇಲ್ಲೇ ಇರುತ್ತವೆ. |
| `signedIn` | Signed in | ಸೈನ್ ಇನ್ ಆಗಿದೆ |
| `callUs` | Call us | ನಮಗೆ ಕರೆ ಮಾಡಿ |
| `emailUs` | Email us | ನಮಗೆ ಇಮೇಲ್ ಮಾಡಿ |
| `appVersion` | Version {version} ({build}) | ಆವೃತ್ತಿ {version} ({build}) |
| `houseTabHome` | Home | ಹೋಮ್ |
| `houseTabHistory` | History | ಇತಿಹಾಸ |
| `houseHomeTitle` | House plan | ಮನೆಯ ನಕ್ಷೆ |
| `houseHomeSubtitle` | Fill in your plot to get a plan and what it will cost | ನಿಮ್ಮ ನಿವೇಶನದ ವಿವರ ತುಂಬಿ, ನಕ್ಷೆ ಮತ್ತು ಖರ್ಚು ಪಡೆಯಿರಿ |
| `houseSettings` | Settings | ಸೆಟ್ಟಿಂಗ್‌ಗಳು |
| `housePlansLeft` | {n, plural, =1{1 plan left today} other{{n} plans left today}} | {n, plural, =1{ಇಂದು 1 ನಕ್ಷೆ ಬಾಕಿ} other{ಇಂದು {n} ನಕ್ಷೆಗಳು ಬಾಕಿ}} |
| `houseNoPlansLeft` | Today's limit reached | ಇಂದಿನ ಮಿತಿ ಮುಗಿದಿದೆ |
| `houseFieldPincode` | Where you are building (pincode) | ಕಟ್ಟುವ ಸ್ಥಳ (ಪಿನ್‌ಕೋಡ್) |
| `houseFieldWidth` | Width at the front | ಮುಂಭಾಗದ ಅಗಲ |
| `houseFieldWidthHint` | Along the road | ರಸ್ತೆಯ ಕಡೆ |
| `houseFieldLength` | Depth of the plot | ನಿವೇಶನದ ಉದ್ದ |
| `houseFieldLengthHint` | From the road to the back | ರಸ್ತೆಯಿಂದ ಹಿಂಭಾಗದವರೆಗೆ |
| `houseFeet` | ft | ft |
| `houseFieldFloors` | How many floors | ಎಷ್ಟು ಮಹಡಿಗಳು |
| `houseFieldQuality` | Build quality | ನಿರ್ಮಾಣ ಗುಣಮಟ್ಟ |
| `houseQualityBasic` | Basic | ಬೇಸಿಕ್ |
| `houseQualityStandard` | Standard | ಸ್ಟ್ಯಾಂಡರ್ಡ್ |
| `houseQualityPremium` | Premium | ಪ್ರೀಮಿಯಂ |
| `houseFieldScope` | What you are building | ಏನು ಕಟ್ಟಿಸುತ್ತಿದ್ದೀರಿ |
| `houseScopeFull` | Whole house | ಪೂರ್ತಿ ಮನೆ |
| `houseScopeStructure` | Structure only | ಕಟ್ಟಡ ರಚನೆ ಮಾತ್ರ |
| `houseScopeFinishing` | Finishing only | ಫಿನಿಶಿಂಗ್ ಮಾತ್ರ |
| `houseMakeNaksha` | Make the house plan | ಮನೆಯ ನಕ್ಷೆ ಮಾಡಿ |
| `houseGetKharcha` | Get the building cost | ಕಟ್ಟುವ ಖರ್ಚು ತಿಳಿಯಿರಿ |
| `housePincodeError` | Enter a valid 6-digit pincode | ಸರಿಯಾದ 6 ಅಂಕಿಯ ಪಿನ್‌ಕೋಡ್ ಬರೆಯಿರಿ |
| `houseSideError` | Enter a whole number from 10 to 200 | 10 ರಿಂದ 200 ರ ನಡುವಿನ ಪೂರ್ಣ ಸಂಖ್ಯೆ ಬರೆಯಿರಿ |
| `houseMakingNakshaTitle` | Your house plan is being made… | ನಿಮ್ಮ ಮನೆಯ ನಕ್ಷೆ ತಯಾರಾಗುತ್ತಿದೆ… |
| `houseMakingNakshaStep1` | Reading the size of the plot | ನಿವೇಶನದ ಅಳತೆ ನೋಡಲಾಗುತ್ತಿದೆ |
| `houseMakingNakshaStep2` | Choosing the rooms | ಕೋಣೆಗಳನ್ನು ಆಯ್ಕೆಮಾಡಲಾಗುತ್ತಿದೆ |
| `houseMakingNakshaStep3` | Fitting the rooms to the plot | ಕೋಣೆಗಳನ್ನು ನಿವೇಶನದಲ್ಲಿ ಹೊಂದಿಸಲಾಗುತ್ತಿದೆ |
| `houseMakingNakshaStep4` | Placing the doors | ಬಾಗಿಲುಗಳನ್ನು ಇಡಲಾಗುತ್ತಿದೆ |
| `houseMakingKharchaTitle` | Working out the cost… | ಖರ್ಚು ಲೆಕ್ಕ ಹಾಕಲಾಗುತ್ತಿದೆ… |
| `houseMakingKharchaStep1` | Working out the built-up area | ಒಟ್ಟು ವಿಸ್ತೀರ್ಣ ಲೆಕ್ಕ ಹಾಕಲಾಗುತ್ತಿದೆ |
| `houseMakingKharchaStep2` | Applying the rate | ದರ ಅನ್ವಯಿಸಲಾಗುತ್ತಿದೆ |
| `houseMakingKharchaStep3` | Splitting the cost into heads | ಖರ್ಚನ್ನು ವಿಭಾಗಿಸಲಾಗುತ್ತಿದೆ |
| `houseMakingNote` | This can take about a minute. Please keep the screen open. | ಇದಕ್ಕೆ ಸುಮಾರು ಒಂದು ನಿಮಿಷ ಆಗಬಹುದು. ದಯವಿಟ್ಟು ಸ್ಕ್ರೀನ್ ತೆರೆದೇ ಇಡಿ. |
| `houseNaksha` | Plan | ನಕ್ಷೆ |
| `houseKharcha` | Cost | ಖರ್ಚು |
| `houseFloor0` | Ground floor | ನೆಲ ಮಹಡಿ |
| `houseFloor1` | First floor | ಮೊದಲ ಮಹಡಿ |
| `houseFloor2` | Second floor | ಎರಡನೇ ಮಹಡಿ |
| `houseFloor3` | Third floor | ಮೂರನೇ ಮಹಡಿ |
| `houseFloorAbove` | Floor {n} | ಮಹಡಿ {n} |
| `houseRoad` | ROAD | ರಸ್ತೆ |
| `houseChange` | Another design | ಬೇರೆ ವಿನ್ಯಾಸ |
| `houseUsesOnePlan` | Uses 1 of today's plans | ಇಂದಿನ ನಕ್ಷೆಗಳಲ್ಲಿ 1 ಬಳಸಲಾಗುತ್ತದೆ |
| `houseGetKharchaForThis` | Get the cost of building this | ಇದನ್ನು ಕಟ್ಟುವ ಖರ್ಚು ತಿಳಿಯಿರಿ |
| `houseMakeNakshaForThis` | Make the plan for this | ಇದರ ನಕ್ಷೆ ಮಾಡಿ |
| `houseViewNaksha` | View plan | ನಕ್ಷೆ ನೋಡಿ |
| `houseViewKharcha` | View cost | ಖರ್ಚು ನೋಡಿ |
| `houseShare` | Share | ಹಂಚಿಕೊಳ್ಳಿ |
| `houseShareCaption` | Made with {app} | {app} ಮೂಲಕ ಮಾಡಲಾಗಿದೆ |
| `houseNoNakshaYet` | The plan for this plot has not been made yet | ಈ ನಿವೇಶನದ ನಕ್ಷೆ ಇನ್ನೂ ಮಾಡಿಲ್ಲ |
| `houseNoKharchaYet` | The cost for this plot has not been worked out yet | ಈ ನಿವೇಶನದ ಖರ್ಚು ಇನ್ನೂ ಲೆಕ್ಕ ಹಾಕಿಲ್ಲ |
| `houseNakshaInProgress` | In progress… | ತಯಾರಾಗುತ್ತಿದೆ… |
| `houseNakshaFailed` | The plan could not be made. Please try again. | ನಕ್ಷೆ ಮಾಡಲು ಆಗಲಿಲ್ಲ. ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ. |
| `houseConceptNote` | This is a first sketch, to get ideas from. Have an engineer or architect check it before you build. | ಇದು ಆಲೋಚನೆಗಾಗಿ ಮೊದಲ ರೇಖಾಚಿತ್ರ ಮಾತ್ರ. ಕಟ್ಟುವ ಮೊದಲು ಎಂಜಿನಿಯರ್ ಅಥವಾ ಆರ್ಕಿಟೆಕ್ಟ್ ಬಳಿ ಖಂಡಿತ ಪರಿಶೀಲಿಸಿ. |
| `houseEstimate` | Estimated cost | ಅಂದಾಜು ಖರ್ಚು |
| `houseEstimateRange` | Between {low} and {high} | {low} ರಿಂದ {high} ನಡುವೆ |
| **MONEY** `houseEstimateNote` | This is an estimate, not a quotation. The real cost depends on the place, material prices and your contractor. | ಇದು ಅಂದಾಜು ಮಾತ್ರ, ಕೊಟೇಶನ್ ಅಲ್ಲ. ನಿಜವಾದ ಖರ್ಚು ಸ್ಥಳ, ಸಾಮಗ್ರಿ ಬೆಲೆ ಮತ್ತು ನಿಮ್ಮ ಗುತ್ತಿಗೆದಾರರ ಮೇಲೆ ಬದಲಾಗುತ್ತದೆ. |
| `houseStatArea` | Built-up area | ಒಟ್ಟು ವಿಸ್ತೀರ್ಣ |
| `houseStatRate` | Rate | ದರ |
| `houseStatFloors` | Floors | ಮಹಡಿಗಳು |
| `houseBreakdown` | Where the money goes | ಹಣ ಎಲ್ಲೆಲ್ಲಿ |
| `houseSqft` | sq ft | ಚ. ಅಡಿ |
| `housePerSqft` | per sq ft | ಪ್ರತಿ ಚ. ಅಡಿಗೆ |
| `houseLakh` | lakh | ಲಕ್ಷ |
| `houseCrore` | crore | ಕೋಟಿ |
| `houseThousand` | thousand | ಸಾವಿರ |
| `houseCostCement` | Cement | ಸಿಮೆಂಟ್ |
| `houseCostSteel` | Steel | ಕಬ್ಬಿಣ (ಸ್ಟೀಲ್) |
| `houseCostSand` | Sand and aggregate | ಮರಳು ಮತ್ತು ಜಲ್ಲಿ |
| `houseCostBricks` | Bricks / blocks | ಇಟ್ಟಿಗೆ / ಬ್ಲಾಕ್ |
| `houseCostLabour` | Labour | ಕೂಲಿ |
| `houseCostFlooring` | Flooring and tiles | ನೆಲಹಾಸು ಮತ್ತು ಟೈಲ್ಸ್ |
| `houseCostDoorsWindows` | Doors and windows | ಬಾಗಿಲು ಮತ್ತು ಕಿಟಕಿಗಳು |
| `houseCostElectrical` | Electrical | ವಿದ್ಯುತ್ ಕೆಲಸ |
| `houseCostPlumbing` | Plumbing and sanitary | ಪ್ಲಂಬಿಂಗ್ ಮತ್ತು ಸ್ಯಾನಿಟರಿ |
| `houseCostPaint` | Putty and paint | ಪುಟ್ಟಿ ಮತ್ತು ಪೇಂಟ್ |
| `houseRoomLiving` | Living | ಹಾಲ್ |
| `houseRoomDining` | Dining | ಊಟದ ಕೋಣೆ |
| `houseRoomKitchen` | Kitchen | ಅಡುಗೆಮನೆ |
| `houseRoomBedroom` | Bedroom | ಬೆಡ್‌ರೂಮ್ |
| `houseRoomMasterBedroom` | Master bedroom | ಮಾಸ್ಟರ್ ಬೆಡ್‌ರೂಮ್ |
| `houseRoomToilet` | Toilet | ಶೌಚಾಲಯ |
| `houseRoomPooja` | Pooja | ದೇವರ ಕೋಣೆ |
| `houseRoomParking` | Parking | ಪಾರ್ಕಿಂಗ್ |
| `houseRoomStore` | Store | ಸ್ಟೋರ್ |
| `houseRoomUtility` | Utility | ಯುಟಿಲಿಟಿ |
| `houseRoomBalcony` | Balcony | ಬಾಲ್ಕನಿ |
| `houseRoomStudy` | Study | ಅಧ್ಯಯನ ಕೋಣೆ |
| `houseRoomLounge` | Lounge | ಲೌಂಜ್ |
| `houseRoomShop` | Shop | ಅಂಗಡಿ |
| `houseRoomStairs` | Stairs | ಮೆಟ್ಟಿಲು |
| `houseRoomOther` | Room | ಕೋಣೆ |
| `houseHistoryTitle` | History | ಇತಿಹಾಸ |
| `houseHistorySubtitle` | Your saved plans and costs | ನೀವು ಸೇವ್ ಮಾಡಿದ ನಕ್ಷೆಗಳು ಮತ್ತು ಖರ್ಚುಗಳು |
| `houseHistoryEmptyTitle` | Nothing here yet | ಇಲ್ಲಿ ಇನ್ನೂ ಏನೂ ಇಲ್ಲ |
| `houseHistoryEmptyBody` | Plans and costs you make will be saved here. | ನೀವು ಮಾಡುವ ನಕ್ಷೆಗಳು ಮತ್ತು ಖರ್ಚುಗಳು ಇಲ್ಲಿ ಸೇವ್ ಆಗುತ್ತವೆ. |
| `houseHistoryError` | Your history could not be opened | ಇತಿಹಾಸ ತೆರೆಯಲು ಆಗಲಿಲ್ಲ |
| `houseToday` | Today | ಇಂದು |
| `houseErrorDailyLimit` | You have reached today's limit. Come back tomorrow. | ಇಂದಿನ ಮಿತಿ ಮುಗಿದಿದೆ. ನಾಳೆ ಮತ್ತೆ ಬನ್ನಿ. |
| `houseErrorChangesUnavailable` | Changing a design is not available right now. | ವಿನ್ಯಾಸ ಬದಲಿಸುವುದು ಈಗ ಲಭ್ಯವಿಲ್ಲ. |
| `houseErrorChangesFailed` | The change could not be made just now. Your plan was given back; try again in a little while. | ಈಗ ಬದಲಾವಣೆ ಮಾಡಲು ಆಗಲಿಲ್ಲ. ನಿಮ್ಮ ನಕ್ಷೆಯನ್ನು ಹಿಂತಿರುಗಿಸಲಾಗಿದೆ, ಸ್ವಲ್ಪ ಸಮಯದ ನಂತರ ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ. |
| `houseErrorChangesNotApplied` | That change could not be made to the plan. Say plainly which rooms to change and try again. | ಆ ಬದಲಾವಣೆಯನ್ನು ನಕ್ಷೆಯಲ್ಲಿ ಮಾಡಲು ಆಗಲಿಲ್ಲ. ಯಾವ ಕೋಣೆಗಳನ್ನು ಬದಲಿಸಬೇಕು ಎಂದು ಸ್ಪಷ್ಟವಾಗಿ ಬರೆದು ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ. |
| `houseErrorFailed` | It could not be made right now. Please try again. | ಈಗ ಮಾಡಲು ಆಗಲಿಲ್ಲ. ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ. |
| `houseErrorNetwork` | No internet. Check your connection and try again. | ಇಂಟರ್ನೆಟ್ ಇಲ್ಲ. ಸಂಪರ್ಕ ಪರಿಶೀಲಿಸಿ ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ. |
| `houseErrorSignedOut` | You have been signed out. Sign in again. | ನೀವು ಲಾಗ್ ಔಟ್ ಆಗಿದ್ದೀರಿ. ಮತ್ತೆ ಸೈನ್ ಇನ್ ಮಾಡಿ. |
| `houseErrorSubscriptionRequired` | You need a subscription to make plans and costs. | ನಕ್ಷೆ ಮತ್ತು ಖರ್ಚು ಮಾಡಲು ಚಂದಾದಾರಿಕೆ ಬೇಕು. |
| `house3dTab` | 3D | 3D |
| `house3dInside` | Inside | ಒಳಗೆ |
| `house3dOutside` | Outside | ಹೊರಗೆ |
| `house3dAllFloors` | All | ಎಲ್ಲಾ |
| `house3dHint` | Drag to turn · pinch to zoom | ತಿರುಗಿಸಲು ಬೆರಳಿನಿಂದ ಎಳೆಯಿರಿ · ಜೂಮ್‌ಗಾಗಿ ಎರಡು ಬೆರಳುಗಳಿಂದ ಹರಡಿ |
| `house3dLabel` | 3D model of the house | ಮನೆಯ 3D ಮಾದರಿ |
| `housePackButton` | Share house pack (PDF) | ಮನೆಯ ಪ್ಯಾಕ್ (PDF) ಹಂಚಿಕೊಳ್ಳಿ |
| `housePackMaking` | Making your house pack… | ನಿಮ್ಮ ಮನೆಯ ಪ್ಯಾಕ್ ತಯಾರಾಗುತ್ತಿದೆ… |
| `housePackFailed` | The house pack could not be made. Please try again. | ಮನೆಯ ಪ್ಯಾಕ್ ಮಾಡಲು ಆಗಲಿಲ್ಲ. ದಯವಿಟ್ಟು ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ. |
| `housePackTitle` | House pack | ಮನೆಯ ಪ್ಯಾಕ್ |
| `housePackSubtitle` | Plan, 3D views and cost of your house, to show your builder or mistri. | ನಿಮ್ಮ ಮನೆಯ ನಕ್ಷೆ, 3D ಚಿತ್ರಗಳು ಮತ್ತು ಖರ್ಚು — ನಿಮ್ಮ ಬಿಲ್ಡರ್ ಅಥವಾ ಮೇಸ್ತ್ರಿಗೆ ತೋರಿಸಲು. |
| `housePackPincode` | Pincode | ಪಿನ್‌ಕೋಡ್ |
| `housePackPlotSize` | Plot size | ಸೈಟ್ ಅಳತೆ |
| `housePackDate` | Date | ದಿನಾಂಕ |
| `housePackFront` | Outside, from the road | ಹೊರಗೆ, ರಸ್ತೆಯ ಕಡೆಯಿಂದ |
| `housePackMoreSides` | Outside, from two more sides | ಹೊರಗೆ, ಇನ್ನೆರಡು ಕಡೆಗಳಿಂದ |
| `housePackBackLeft` | From the back, left | ಹಿಂದೆ, ಎಡಗಡೆಯಿಂದ |
| `housePackRight` | From the right | ಬಲಗಡೆಯಿಂದ |
| `housePackInside` | Inside, in 3D | ಒಳಗೆ, 3D ಯಲ್ಲಿ |
| `housePackRooms` | Rooms | ಕೋಣೆಗಳು |
| `housePackRoom` | Room | ಕೋಣೆ |
| `housePackSize` | Size | ಅಳತೆ |
| `housePackArea` | Area | ವಿಸ್ತೀರ್ಣ |
| `housePackNoCost` | Cost: not worked out yet. Open the Cost tab in the app to get it. | ಖರ್ಚು: ಇನ್ನೂ ಲೆಕ್ಕ ಹಾಕಿಲ್ಲ. ಆ್ಯಪ್‌ನಲ್ಲಿ ಖರ್ಚು ಟ್ಯಾಬ್ ತೆರೆದು ಪಡೆಯಿರಿ. |
| `housePackPage` | Page {n} of {total} | ಪುಟ {n} / {total} |
| `houseChoicesTitle` | Your choices | ನಿಮ್ಮ ಆಯ್ಕೆಗಳು |
| `houseChoiceAuto` | Auto | ಸ್ವಯಂ |
| `houseChoiceBedrooms` | Bedrooms | ಬೆಡ್‌ರೂಮ್‌ಗಳು |
| `houseChoiceToilets` | Toilets | ಶೌಚಾಲಯಗಳು |
| `houseToiletCommon` | Common only | ಸಾಮಾನ್ಯ ಮಾತ್ರ |
| `houseToiletOneAttached` | One attached | ಒಂದು ಅಟ್ಯಾಚ್ಡ್ |
| `houseToiletAllAttached` | All attached | ಎಲ್ಲವೂ ಅಟ್ಯಾಚ್ಡ್ |
| `houseChoiceParking` | Parking | ಪಾರ್ಕಿಂಗ್ |
| `houseParkingNone` | None | ಬೇಡ |
| `houseParkingBike` | Bike | ಬೈಕ್ |
| `houseParkingCar1` | 1 car | 1 ಕಾರು |
| `houseParkingCar2` | 2 cars | 2 ಕಾರುಗಳು |
| `houseChoiceFacing` | Which side is the road? | ರಸ್ತೆ ಯಾವ ದಿಕ್ಕಿನಲ್ಲಿದೆ? |
| `houseFacingN` | North | ಉತ್ತರ |
| `houseFacingE` | East | ಪೂರ್ವ |
| `houseFacingS` | South | ದಕ್ಷಿಣ |
| `houseFacingW` | West | ಪಶ್ಚಿಮ |
| `houseChoiceAlso` | Also want | ಇನ್ನೂ ಬೇಕು |
| `houseChoiceVastu` | Follow Vastu | ವಾಸ್ತು ಪ್ರಕಾರ |
| `houseChangeChoices` | Change choices | ಆಯ್ಕೆಗಳನ್ನು ಬದಲಿಸಿ |
| `houseChoicesSheetTitle` | Change your choices | ನಿಮ್ಮ ಆಯ್ಕೆಗಳನ್ನು ಬದಲಿಸಿ |
| `houseChoicesSheetConfirm` | Make new plan | ಹೊಸ ನಕ್ಷೆ ಮಾಡಿ |
| `houseDesignOf` | Design {n} of {total} | ವಿನ್ಯಾಸ {n} / {total} |
| `houseNoteBedroomsShort` | Fewer bedrooms than you asked for fit on this plot. | ಈ ಪ್ಲಾಟ್‌ನಲ್ಲಿ ನೀವು ಕೇಳಿದ್ದಕ್ಕಿಂತ ಕಡಿಮೆ ಬೆಡ್‌ರೂಮ್‌ಗಳು ಸರಿಹೊಂದಿದವು. |
| `houseNoteRoomDropped` | There was no room for: {room} | ಇದಕ್ಕೆ ಜಾಗ ಸಾಲಲಿಲ್ಲ: {room} |
| `houseNoteParkingReduced` | Less parking than you asked for fits on this plot. | ಈ ಪ್ಲಾಟ್‌ನಲ್ಲಿ ಕೇಳಿದ್ದಕ್ಕಿಂತ ಕಡಿಮೆ ಪಾರ್ಕಿಂಗ್ ಸರಿಹೊಂದಿತು. |
| `houseNoteVastu` | Vastu could not be followed for: {rule} | ಈ ವಾಸ್ತು ನಿಯಮ ಪಾಲಿಸಲಾಗಲಿಲ್ಲ: {rule} |
| `houseVastuKitchenSe` | kitchen in the south-east | ಆಗ್ನೇಯದಲ್ಲಿ ಅಡುಗೆಮನೆ |
| `houseVastuMasterSw` | master bedroom in the south-west | ನೈಋತ್ಯದಲ್ಲಿ ಮಾಸ್ಟರ್ ಬೆಡ್‌ರೂಮ್ |
| `houseVastuPoojaNe` | pooja room in the north-east | ಈಶಾನ್ಯದಲ್ಲಿ ಪೂಜಾ ಕೋಣೆ |
| `houseVastuNoToiletNe` | no toilet in the north-east | ಈಶಾನ್ಯದಲ್ಲಿ ಶೌಚಾಲಯ ಬೇಡ |
| `houseVastuStairsSw` | stairs in the south or west | ದಕ್ಷಿಣ ಅಥವಾ ಪಶ್ಚಿಮದಲ್ಲಿ ಮೆಟ್ಟಿಲು |
| `houseNoteNoPassage` | The plot is too narrow for a passage: the rooms open into each other. | ಪ್ಲಾಟ್ ಪ್ಯಾಸೇಜ್‌ಗೆ ತುಂಬಾ ಕಿರಿದಾಗಿದೆ: ಕೋಣೆಗಳು ಒಂದರೊಳಗೊಂದು ತೆರೆಯುತ್ತವೆ. |
| `houseNoteUpperUnplanned` | The plot is too small for stairs: the floors above are left open. | ಪ್ಲಾಟ್ ಮೆಟ್ಟಿಲಿಗೆ ತುಂಬಾ ಚಿಕ್ಕದು: ಮೇಲಿನ ಮಹಡಿಗಳನ್ನು ಖಾಲಿ ಬಿಡಲಾಗಿದೆ. |
| `houseRoomPassage` | Passage | ಪ್ಯಾಸೇಜ್ |
| `houseRoomPorch` | Porch | ಪೋರ್ಟಿಕೋ |
| `houseRoomDress` | Dressing | ಡ್ರೆಸ್ಸಿಂಗ್ |
| `houseRoomOpenSpace` | Open space | ಖಾಲಿ ಜಾಗ |
| `houseRoomGarden` | Garden | ಉದ್ಯಾನ |
| `houseRoomTerrace` | Terrace | ಟೆರೇಸ್ |
| `housePoojaRoom` | Pooja room | ಪೂಜಾ ಕೋಣೆ |
| `otpChange` | Change | ಬದಲಿಸಿ |
| `otpAutoFill` | We fill it in for you when the SMS arrives | SMS ಬಂದ ತಕ್ಷಣ ಕೋಡ್ ತಾನಾಗಿಯೇ ತುಂಬುತ್ತದೆ |
| `otpNotReceived` | Didn’t get it? | ಕೋಡ್ ಬರಲಿಲ್ಲವೇ? |
| `signInHeadline` | Your house plan, ready in a minute | ನಿಮ್ಮ ಮನೆಯ ನಕ್ಷೆ, ಒಂದು ನಿಮಿಷದಲ್ಲಿ ಸಿದ್ಧ |
| `signInPitch` | Plan, 3D model and building cost for your plot. Made for Indian homes. | ನಿಮ್ಮ ನಿವೇಶನಕ್ಕೆ ನಕ್ಷೆ, 3D ಮಾದರಿ ಮತ್ತು ಕಟ್ಟಡದ ವೆಚ್ಚ. ಭಾರತೀಯ ಮನೆಗಳಿಗಾಗಿ. |
| `signInTile3d` | 3D model | 3D ಮಾದರಿ |
| `houseSectionPlot` | 1 · Your plot | 1 · ನಿಮ್ಮ ನಿವೇಶನ |
| `houseSectionHome` | 2 · Your home | 2 · ನಿಮ್ಮ ಮನೆ |
| `houseMoreOptions` | More options · toilets, quality | ಇನ್ನಷ್ಟು ಆಯ್ಕೆಗಳು · ಶೌಚಾಲಯ, ಗುಣಮಟ್ಟ |
| `houseFewerOptions` | Fewer options | ಕಡಿಮೆ ಆಯ್ಕೆಗಳು |
| `housePackCardTitle` | House pack for your builder | ನಿಮ್ಮ ಬಿಲ್ಡರ್‌ಗಾಗಿ ಮನೆಯ ಪ್ಯಾಕ್ |
| `housePackCardBody` | Plan, 3D views and cost in one PDF | ನಕ್ಷೆ, 3D ಚಿತ್ರಗಳು ಮತ್ತು ವೆಚ್ಚ, ಒಂದೇ PDF ನಲ್ಲಿ |
| `housePackCardSend` | Send | ಕಳುಹಿಸಿ |
| `paywallPerkPlan` | Floor plan in your language | ನಿಮ್ಮ ಭಾಷೆಯಲ್ಲಿ ಮನೆಯ ನಕ್ಷೆ |
| `paywallPerk3d` | 3D model to share | ಹಂಚಿಕೊಳ್ಳಲು 3D ಮಾದರಿ |
| `paywallPerkPack` | Cost and a PDF for your builder | ವೆಚ್ಚ ಮತ್ತು ಬಿಲ್ಡರ್‌ಗೆ PDF |
| `profileSignedInWith` | Signed in with your mobile number | ನಿಮ್ಮ ಮೊಬೈಲ್ ನಂಬರ್‌ನಿಂದ ಸೈನ್ ಇನ್ |
| `profilePremium` | Premium | ಪ್ರೀಮಿಯಂ |
| `profilePlansLeftLabel` | {n, plural, =1{plan left today} other{plans left today}} | {n, plural, other{ಇಂದು ಉಳಿದ ನಕ್ಷೆಗಳು}} |
| `profilePlotsSavedLabel` | {n, plural, =1{plot saved} other{plots saved}} | {n, plural, other{ಉಳಿಸಿದ ನಿವೇಶನಗಳು}} |
| `profileHelp` | Help: call or WhatsApp | ಸಹಾಯ: ಕರೆ ಅಥವಾ WhatsApp |
| `profileWhatsApp` | WhatsApp | WhatsApp |
| `profilePolicies` | Terms and policies | ನಿಯಮಗಳು ಮತ್ತು ನೀತಿಗಳು |

## Malayalam (`ml`, `app_ml.arb`)

| Key | English | Malayalam |
|-----|---------|-----------|
| `continueLabel` | Continue | തുടരുക |
| `cancel` | Cancel | റദ്ദാക്കുക |
| `close` | Close | അടയ്ക്കുക |
| `retry` | Try again | വീണ്ടും ശ്രമിക്കുക |
| `languageTitle` | Choose your language | നിങ്ങളുടെ ഭാഷ തിരഞ്ഞെടുക്കൂ |
| `languageSubtitle` | अपनी भाषा चुनें | Choose your language |
| `language` | Language | ഭാഷ |
| `bootstrapFailed` | {app} couldn't start | {app} തുറക്കാൻ കഴിഞ്ഞില്ല |
| `phoneWelcome` | Welcome to {app} | {app}-ലേക്ക് സ്വാഗതം |
| `phoneSubtitle` | Enter your mobile number to sign in or create your account. | സൈൻ ഇൻ ചെയ്യാനോ പുതിയ അക്കൗണ്ട് തുടങ്ങാനോ നിങ്ങളുടെ മൊബൈൽ നമ്പർ നൽകൂ. |
| `phoneLabel` | Mobile number | മൊബൈൽ നമ്പർ |
| `phoneTestMode` | Test mode: no SMS is sent. | ടെസ്റ്റ് മോഡ്: SMS അയയ്ക്കില്ല. |
| `sendCode` | Send code | കോഡ് അയയ്ക്കുക |
| `phoneSmsNote` | We'll send a 6-digit code by SMS. | ഞങ്ങൾ SMS വഴി 6 അക്ക കോഡ് അയയ്ക്കും. |
| `phoneEmpty` | Enter your mobile number. | നിങ്ങളുടെ മൊബൈൽ നമ്പർ നൽകൂ. |
| `phoneInvalidIndia` | Enter a valid 10-digit mobile number. | ശരിയായ 10 അക്ക മൊബൈൽ നമ്പർ നൽകൂ. |
| `phoneInvalidOther` | Enter a valid mobile number. | ശരിയായ മൊബൈൽ നമ്പർ നൽകൂ. |
| `countryLabel` | Country: {country}, +{code} | രാജ്യം: {country}, +{code} |
| `countryTitle` | Choose your country | നിങ്ങളുടെ രാജ്യം തിരഞ്ഞെടുക്കൂ |
| `countrySearchHint` | Search country or code | രാജ്യമോ കോഡോ തിരയൂ |
| `countryNoMatch` | No country matches "{query}". | "{query}" എന്നതിന് യോജിക്കുന്ന രാജ്യമില്ല. |
| `changeNumber` | Change number | നമ്പർ മാറ്റുക |
| `otpTitle` | Enter the code | കോഡ് നൽകൂ |
| `otpSentTo` | Sent by SMS to {phone} | {phone} എന്ന നമ്പറിലേക്ക് SMS വഴി അയച്ചു |
| `otpResendIn` | Resend code in {time} | {time} കഴിഞ്ഞ് വീണ്ടും അയയ്ക്കാം |
| `otpResend` | Resend code | കോഡ് വീണ്ടും അയയ്ക്കുക |
| `otpTestMode` | Test mode: no SMS is sent. The code is {code}. | ടെസ്റ്റ് മോഡ്: SMS അയയ്ക്കില്ല. കോഡ് {code} ആണ്. |
| `verify` | Verify | സ്ഥിരീകരിക്കുക |
| `otpFieldLabel` | 6-digit code | 6 അക്ക കോഡ് |
| `legalConsentLead` | By continuing, you agree to our  | തുടരുന്നതിലൂടെ നിങ്ങൾ ഞങ്ങളുടെ  |
| `termsOfService` | Terms of Service | സേവന നിബന്ധനകൾ |
| `legalAnd` |  and  | ,  |
| `privacyPolicy` | Privacy Policy | സ്വകാര്യതാ നയം |
| `legalConsentTail` | . |  എന്നിവ അംഗീകരിക്കുന്നു. |
| `refundPolicy` | Refund Policy | റീഫണ്ട് നയം |
| `cancellationPolicy` | Cancellation Policy | റദ്ദാക്കൽ നയം |
| `logoLabel` | {app} logo | {app} ലോഗോ |
| `paywallUnlock` | Unlock {app} | {app} അൺലോക്ക് ചെയ്യൂ |
| `paywallFeaturePlan` | House floor plan | വീടിന്റെ പ്ലാൻ |
| `paywallFeatureCost` | Cost estimate | ചെലവ് കണക്ക് |
| `paywallFeatureShare` | Save and share | സേവ് ചെയ്ത് പങ്കിടൂ |
| `paywallFeatureCancel` | Cancel anytime | എപ്പോൾ വേണമെങ്കിലും റദ്ദാക്കാം |
| **MONEY** `paywallPayNow` | Pay Now {trial} | ഇപ്പോൾ {trial} അടയ്ക്കൂ |
| `paywallUpiSelect` | Select UPI App | UPI ആപ്പ് തിരഞ്ഞെടുക്കൂ |
| `paywallUpiSheetTitle` | Pay with UPI AutoPay | UPI AutoPay വഴി പണമടയ്ക്കൂ |
| `payingWith` | Paying with | പേയ്‌മെന്റ് ഇതിലൂടെ |
| **MONEY** `autoPayMonth` | then {recurring}/month by UPI AutoPay · Cancel anytime | തുടർന്ന് {recurring}/മാസം UPI AutoPay വഴി · എപ്പോൾ വേണമെങ്കിലും റദ്ദാക്കാം |
| **MONEY** `autoPayWeek` | then {recurring}/week by UPI AutoPay · Cancel anytime | തുടർന്ന് {recurring}/ആഴ്ച UPI AutoPay വഴി · എപ്പോൾ വേണമെങ്കിലും റദ്ദാക്കാം |
| **MONEY** `priceLabelMonth` | {trial} today, then {recurring} a month | ഇന്ന് {trial}, തുടർന്ന് മാസം {recurring} |
| **MONEY** `priceLabelWeek` | {trial} today, then {recurring} a week | ഇന്ന് {trial}, തുടർന്ന് ആഴ്ചയിൽ {recurring} |
| `paywallTestMode` | Test mode: no payment is taken. | ടെസ്റ്റ് മോഡ്: പണം ഈടാക്കില്ല. |
| `ratingLabel` | Rated {value} out of 5. {caption} | 5-ൽ {value} റേറ്റിംഗ്. {caption} |
| `previewVideoLabel` | Preview video | പ്രിവ്യൂ വീഡിയോ |
| `payOpeningUpi` | Opening your UPI app | നിങ്ങളുടെ UPI ആപ്പ് തുറക്കുന്നു |
| `payOpeningApp` | Opening {app} | {app} തുറക്കുന്നു |
| `payConfirming` | Confirming your payment | നിങ്ങളുടെ പേയ്‌മെന്റ് സ്ഥിരീകരിക്കുന്നു |
| `payPreparing` | Getting your payment ready | നിങ്ങളുടെ പേയ്‌മെന്റ് തയ്യാറാക്കുന്നു |
| `payKeepOpen` | This takes a few seconds. Please keep the app open. | ഇതിന് കുറച്ച് സെക്കൻഡുകൾ എടുക്കും. ദയവായി ആപ്പ് തുറന്നുവെക്കൂ. |
| `noUpiApp` | No UPI app was found on this phone. Install PhonePe, Google Pay, Paytm or BHIM, then come back. | ഈ ഫോണിൽ UPI ആപ്പ് ഒന്നും കണ്ടില്ല. PhonePe, Google Pay, Paytm അല്ലെങ്കിൽ BHIM ഇൻസ്റ്റാൾ ചെയ്ത് തിരികെ വരൂ. |
| `errNetwork` | We couldn't reach the server. | സെർവറിലേക്ക് എത്താനായില്ല. |
| `errNetworkHint` | Check your connection and try again. | കണക്ഷൻ പരിശോധിച്ച് വീണ്ടും ശ്രമിക്കൂ. |
| `errTooMany` | Too many attempts. | വളരെയധികം ശ്രമങ്ങൾ. |
| `errTooManyHint` | Wait a minute, then try again. | ഒരു മിനിറ്റ് കാത്തിരുന്ന് വീണ്ടും ശ്രമിക്കൂ. |
| `errWrongCode` | That code isn't right, or it has expired. | ഈ കോഡ് ശരിയല്ല, അല്ലെങ്കിൽ അതിന്റെ സമയം കഴിഞ്ഞു. |
| `errWrongCodeHint` | Check the SMS, or ask for a new code. | SMS പരിശോധിക്കൂ, അല്ലെങ്കിൽ പുതിയ കോഡ് ചോദിക്കൂ. |
| `errSignedOut` | You have been signed out. Sign in again. | നിങ്ങൾ ലോഗ് ഔട്ട് ആയി. വീണ്ടും സൈൻ ഇൻ ചെയ്യൂ. |
| `errCountry` | We can't send codes to this country yet. | ഈ രാജ്യത്തേക്ക് ഇപ്പോൾ കോഡ് അയയ്ക്കാനാവില്ല. |
| `errCountryHint` | Use an Indian mobile number. | ഇന്ത്യൻ മൊബൈൽ നമ്പർ ഉപയോഗിക്കൂ. |
| `errAlreadySubscribed` | Your subscription is already active. | നിങ്ങളുടെ സബ്‌സ്‌ക്രിപ്‌ഷൻ ഇതിനകം സജീവമാണ്. |
| **MONEY** `errPlanChanged` | The price has changed. Please check it and try again. | വില മാറി. ദയവായി പരിശോധിച്ച് വീണ്ടും ശ്രമിക്കൂ. |
| `errServer` | Something went wrong on our side. Try again. | ഞങ്ങളുടെ ഭാഗത്ത് എന്തോ പിശക് സംഭവിച്ചു. വീണ്ടും ശ്രമിക്കൂ. |
| `errCodeHint` | Error code: {code} | പിശക് കോഡ്: {code} |
| `errUpiUnavailable` | That UPI app couldn't be opened. | ആ UPI ആപ്പ് തുറക്കാനായില്ല. |
| `errUpiUnavailableHint` | Choose another UPI app. | മറ്റൊരു UPI ആപ്പ് തിരഞ്ഞെടുക്കൂ. |
| `errDeclined` | The payment didn't go through. | പേയ്‌മെന്റ് നടന്നില്ല. |
| **MONEY** `errDeclinedHint` | Nothing was charged. Try again, or use another UPI app. | പണം ഒന്നും ഈടാക്കിയിട്ടില്ല. വീണ്ടും ശ്രമിക്കൂ, അല്ലെങ്കിൽ മറ്റൊരു UPI ആപ്പ് ഉപയോഗിക്കൂ. |
| `errPending` | We're still confirming your payment. | ഞങ്ങൾ ഇപ്പോഴും നിങ്ങളുടെ പേയ്‌മെന്റ് സ്ഥിരീകരിക്കുകയാണ്. |
| `errPendingHint` | This can take a minute. If the payment went through, you will be let in on your own. | ഇതിന് ഒരു മിനിറ്റ് എടുത്തേക്കാം. പേയ്‌മെന്റ് നടന്നിട്ടുണ്ടെങ്കിൽ, നിങ്ങൾ സ്വയം അകത്ത് കയറും. |
| **MONEY** `errSlowNetworkHint` | Check your connection and try again. Nothing was charged. | കണക്ഷൻ പരിശോധിച്ച് വീണ്ടും ശ്രമിക്കൂ. പണം ഒന്നും ഈടാക്കിയിട്ടില്ല. |
| `errUnsupported` | Payments are not available on this device. | ഈ ഫോണിൽ പേയ്‌മെന്റ് ലഭ്യമല്ല. |
| `errGeneric` | Something went wrong. | എന്തോ പിശക് സംഭവിച്ചു. |
| `profileTitle` | Profile | പ്രൊഫൈൽ |
| `account` | Account | അക്കൗണ്ട് |
| `aboutApp` | About {app} | {app}-നെക്കുറിച്ച് |
| `aboutSubtitle` | Contact us, terms and policies | ഞങ്ങളെ ബന്ധപ്പെടാൻ, നിബന്ധനകളും നയങ്ങളും |
| `logOut` | Log out | ലോഗ് ഔട്ട് |
| `logOutTitle` | Log out? | ലോഗ് ഔട്ട് ചെയ്യണോ? |
| `logOutBody` | Your plans and costs are saved with your number and will be here when you sign back in. | നിങ്ങളുടെ പ്ലാനുകളും ചെലവുകളും നിങ്ങളുടെ നമ്പറിനൊപ്പം സേവ് ചെയ്തിട്ടുണ്ട്. വീണ്ടും സൈൻ ഇൻ ചെയ്യുമ്പോൾ ഇവിടെത്തന്നെ ഉണ്ടാകും. |
| `signedIn` | Signed in | സൈൻ ഇൻ ചെയ്തു |
| `callUs` | Call us | ഞങ്ങളെ വിളിക്കൂ |
| `emailUs` | Email us | ഞങ്ങൾക്ക് ഇമെയിൽ ചെയ്യൂ |
| `appVersion` | Version {version} ({build}) | പതിപ്പ് {version} ({build}) |
| `houseTabHome` | Home | ഹോം |
| `houseTabHistory` | History | ചരിത്രം |
| `houseHomeTitle` | House plan | വീടിന്റെ പ്ലാൻ |
| `houseHomeSubtitle` | Fill in your plot to get a plan and what it will cost | നിങ്ങളുടെ പ്ലോട്ടിന്റെ വിവരങ്ങൾ നൽകി പ്ലാനും ചെലവും നേടൂ |
| `houseSettings` | Settings | ക്രമീകരണങ്ങൾ |
| `housePlansLeft` | {n, plural, =1{1 plan left today} other{{n} plans left today}} | {n, plural, =1{ഇന്ന് 1 പ്ലാൻ ബാക്കി} other{ഇന്ന് {n} പ്ലാനുകൾ ബാക്കി}} |
| `houseNoPlansLeft` | Today's limit reached | ഇന്നത്തെ പരിധി കഴിഞ്ഞു |
| `houseFieldPincode` | Where you are building (pincode) | നിർമ്മിക്കുന്ന സ്ഥലം (പിൻകോഡ്) |
| `houseFieldWidth` | Width at the front | മുൻവശത്തെ വീതി |
| `houseFieldWidthHint` | Along the road | റോഡിനോട് ചേർന്ന് |
| `houseFieldLength` | Depth of the plot | പ്ലോട്ടിന്റെ നീളം |
| `houseFieldLengthHint` | From the road to the back | റോഡ് മുതൽ പിൻവശം വരെ |
| `houseFeet` | ft | ft |
| `houseFieldFloors` | How many floors | എത്ര നിലകൾ |
| `houseFieldQuality` | Build quality | നിർമ്മാണ നിലവാരം |
| `houseQualityBasic` | Basic | ബേസിക് |
| `houseQualityStandard` | Standard | സ്റ്റാൻഡേർഡ് |
| `houseQualityPremium` | Premium | പ്രീമിയം |
| `houseFieldScope` | What you are building | എന്താണ് നിർമ്മിക്കുന്നത് |
| `houseScopeFull` | Whole house | മുഴുവൻ വീട് |
| `houseScopeStructure` | Structure only | ഘടന മാത്രം |
| `houseScopeFinishing` | Finishing only | ഫിനിഷിംഗ് മാത്രം |
| `houseMakeNaksha` | Make the house plan | വീടിന്റെ പ്ലാൻ ഉണ്ടാക്കൂ |
| `houseGetKharcha` | Get the building cost | നിർമ്മാണ ചെലവ് അറിയൂ |
| `housePincodeError` | Enter a valid 6-digit pincode | ശരിയായ 6 അക്ക പിൻകോഡ് എഴുതൂ |
| `houseSideError` | Enter a whole number from 10 to 200 | 10 മുതൽ 200 വരെയുള്ള ഒരു പൂർണ്ണസംഖ്യ എഴുതൂ |
| `houseMakingNakshaTitle` | Your house plan is being made… | നിങ്ങളുടെ വീടിന്റെ പ്ലാൻ തയ്യാറാകുന്നു… |
| `houseMakingNakshaStep1` | Reading the size of the plot | പ്ലോട്ടിന്റെ അളവ് നോക്കുന്നു |
| `houseMakingNakshaStep2` | Choosing the rooms | മുറികൾ തിരഞ്ഞെടുക്കുന്നു |
| `houseMakingNakshaStep3` | Fitting the rooms to the plot | മുറികൾ പ്ലോട്ടിൽ ക്രമീകരിക്കുന്നു |
| `houseMakingNakshaStep4` | Placing the doors | വാതിലുകൾ വെക്കുന്നു |
| `houseMakingKharchaTitle` | Working out the cost… | ചെലവ് കണക്കാക്കുന്നു… |
| `houseMakingKharchaStep1` | Working out the built-up area | ആകെ വിസ്തീർണ്ണം കണക്കാക്കുന്നു |
| `houseMakingKharchaStep2` | Applying the rate | നിരക്ക് ചേർക്കുന്നു |
| `houseMakingKharchaStep3` | Splitting the cost into heads | ചെലവ് ഇനം തിരിക്കുന്നു |
| `houseMakingNote` | This can take about a minute. Please keep the screen open. | ഇതിന് ഏകദേശം ഒരു മിനിറ്റ് എടുത്തേക്കാം. ദയവായി സ്ക്രീൻ തുറന്നുവെക്കൂ. |
| `houseNaksha` | Plan | പ്ലാൻ |
| `houseKharcha` | Cost | ചെലവ് |
| `houseFloor0` | Ground floor | താഴത്തെ നില |
| `houseFloor1` | First floor | ഒന്നാം നില |
| `houseFloor2` | Second floor | രണ്ടാം നില |
| `houseFloor3` | Third floor | മൂന്നാം നില |
| `houseFloorAbove` | Floor {n} | നില {n} |
| `houseRoad` | ROAD | റോഡ് |
| `houseChange` | Another design | മറ്റൊരു ഡിസൈൻ |
| `houseUsesOnePlan` | Uses 1 of today's plans | ഇന്നത്തെ പ്ലാനുകളിൽ 1 ഉപയോഗിക്കും |
| `houseGetKharchaForThis` | Get the cost of building this | ഇത് നിർമ്മിക്കാനുള്ള ചെലവ് അറിയൂ |
| `houseMakeNakshaForThis` | Make the plan for this | ഇതിന്റെ പ്ലാൻ ഉണ്ടാക്കൂ |
| `houseViewNaksha` | View plan | പ്ലാൻ കാണൂ |
| `houseViewKharcha` | View cost | ചെലവ് കാണൂ |
| `houseShare` | Share | പങ്കിടൂ |
| `houseShareCaption` | Made with {app} | {app} ഉപയോഗിച്ച് ഉണ്ടാക്കിയത് |
| `houseNoNakshaYet` | The plan for this plot has not been made yet | ഈ പ്ലോട്ടിന്റെ പ്ലാൻ ഇതുവരെ ഉണ്ടാക്കിയിട്ടില്ല |
| `houseNoKharchaYet` | The cost for this plot has not been worked out yet | ഈ പ്ലോട്ടിന്റെ ചെലവ് ഇതുവരെ കണക്കാക്കിയിട്ടില്ല |
| `houseNakshaInProgress` | In progress… | തയ്യാറാകുന്നു… |
| `houseNakshaFailed` | The plan could not be made. Please try again. | പ്ലാൻ ഉണ്ടാക്കാനായില്ല. വീണ്ടും ശ്രമിക്കൂ. |
| `houseConceptNote` | This is a first sketch, to get ideas from. Have an engineer or architect check it before you build. | ഇത് ആശയങ്ങൾക്കായുള്ള ആദ്യ രൂപരേഖ മാത്രമാണ്. നിർമ്മിക്കുന്നതിന് മുമ്പ് ഒരു എഞ്ചിനീയറെയോ ആർക്കിടെക്റ്റിനെയോ കൊണ്ട് നിർബന്ധമായും പരിശോധിപ്പിക്കൂ. |
| `houseEstimate` | Estimated cost | കണക്കാക്കിയ ചെലവ് |
| `houseEstimateRange` | Between {low} and {high} | {low} മുതൽ {high} വരെ |
| **MONEY** `houseEstimateNote` | This is an estimate, not a quotation. The real cost depends on the place, material prices and your contractor. | ഇത് ഒരു ഏകദേശ കണക്ക് മാത്രമാണ്, ക്വട്ടേഷൻ അല്ല. യഥാർത്ഥ ചെലവ് സ്ഥലം, സാധനങ്ങളുടെ വില, നിങ്ങളുടെ കരാറുകാരൻ എന്നിവ അനുസരിച്ച് മാറും. |
| `houseStatArea` | Built-up area | ആകെ വിസ്തീർണ്ണം |
| `houseStatRate` | Rate | നിരക്ക് |
| `houseStatFloors` | Floors | നിലകൾ |
| `houseBreakdown` | Where the money goes | പണം എവിടെയെല്ലാം |
| `houseSqft` | sq ft | ച. അടി |
| `housePerSqft` | per sq ft | ഒരു ച. അടിക്ക് |
| `houseLakh` | lakh | ലക്ഷം |
| `houseCrore` | crore | കോടി |
| `houseThousand` | thousand | ആയിരം |
| `houseCostCement` | Cement | സിമന്റ് |
| `houseCostSteel` | Steel | കമ്പി (സ്റ്റീൽ) |
| `houseCostSand` | Sand and aggregate | മണലും മെറ്റലും |
| `houseCostBricks` | Bricks / blocks | ഇഷ്ടിക / ബ്ലോക്ക് |
| `houseCostLabour` | Labour | കൂലി |
| `houseCostFlooring` | Flooring and tiles | തറയും ടൈൽസും |
| `houseCostDoorsWindows` | Doors and windows | വാതിലുകളും ജനലുകളും |
| `houseCostElectrical` | Electrical | ഇലക്ട്രിക്കൽ പണി |
| `houseCostPlumbing` | Plumbing and sanitary | പ്ലംബിംഗും സാനിറ്ററിയും |
| `houseCostPaint` | Putty and paint | പുട്ടിയും പെയിന്റും |
| `houseRoomLiving` | Living | സ്വീകരണമുറി |
| `houseRoomDining` | Dining | ഊണുമുറി |
| `houseRoomKitchen` | Kitchen | അടുക്കള |
| `houseRoomBedroom` | Bedroom | കിടപ്പുമുറി |
| `houseRoomMasterBedroom` | Master bedroom | മാസ്റ്റർ കിടപ്പുമുറി |
| `houseRoomToilet` | Toilet | ശുചിമുറി |
| `houseRoomPooja` | Pooja | പൂജാമുറി |
| `houseRoomParking` | Parking | പാർക്കിംഗ് |
| `houseRoomStore` | Store | സ്റ്റോർ |
| `houseRoomUtility` | Utility | യൂട്ടിലിറ്റി |
| `houseRoomBalcony` | Balcony | ബാൽക്കണി |
| `houseRoomStudy` | Study | പഠനമുറി |
| `houseRoomLounge` | Lounge | ലൗഞ്ച് |
| `houseRoomShop` | Shop | കട |
| `houseRoomStairs` | Stairs | കോണിപ്പടി |
| `houseRoomOther` | Room | മുറി |
| `houseHistoryTitle` | History | ചരിത്രം |
| `houseHistorySubtitle` | Your saved plans and costs | നിങ്ങൾ സേവ് ചെയ്ത പ്ലാനുകളും ചെലവുകളും |
| `houseHistoryEmptyTitle` | Nothing here yet | ഇവിടെ ഇതുവരെ ഒന്നുമില്ല |
| `houseHistoryEmptyBody` | Plans and costs you make will be saved here. | നിങ്ങൾ ഉണ്ടാക്കുന്ന പ്ലാനുകളും ചെലവുകളും ഇവിടെ സേവ് ആകും. |
| `houseHistoryError` | Your history could not be opened | ചരിത്രം തുറക്കാനായില്ല |
| `houseToday` | Today | ഇന്ന് |
| `houseErrorDailyLimit` | You have reached today's limit. Come back tomorrow. | ഇന്നത്തെ പരിധി കഴിഞ്ഞു. നാളെ വീണ്ടും വരൂ. |
| `houseErrorChangesUnavailable` | Changing a design is not available right now. | ഡിസൈൻ മാറ്റുന്നത് ഇപ്പോൾ ലഭ്യമല്ല. |
| `houseErrorChangesFailed` | The change could not be made just now. Your plan was given back; try again in a little while. | ഇപ്പോൾ മാറ്റം വരുത്താനായില്ല. നിങ്ങളുടെ പ്ലാൻ തിരികെ നൽകി, കുറച്ച് കഴിഞ്ഞ് വീണ്ടും ശ്രമിക്കൂ. |
| `houseErrorChangesNotApplied` | That change could not be made to the plan. Say plainly which rooms to change and try again. | ആ മാറ്റം പ്ലാനിൽ വരുത്താനായില്ല. ഏത് മുറികൾ മാറ്റണമെന്ന് വ്യക്തമായി എഴുതി വീണ്ടും ശ്രമിക്കൂ. |
| `houseErrorFailed` | It could not be made right now. Please try again. | ഇപ്പോൾ ഉണ്ടാക്കാനായില്ല. വീണ്ടും ശ്രമിക്കൂ. |
| `houseErrorNetwork` | No internet. Check your connection and try again. | ഇന്റർനെറ്റ് ഇല്ല. കണക്ഷൻ പരിശോധിച്ച് വീണ്ടും ശ്രമിക്കൂ. |
| `houseErrorSignedOut` | You have been signed out. Sign in again. | നിങ്ങൾ ലോഗ് ഔട്ട് ആയി. വീണ്ടും സൈൻ ഇൻ ചെയ്യൂ. |
| `houseErrorSubscriptionRequired` | You need a subscription to make plans and costs. | പ്ലാനുകളും ചെലവുകളും ഉണ്ടാക്കാൻ സബ്‌സ്‌ക്രിപ്‌ഷൻ വേണം. |
| `house3dTab` | 3D | 3D |
| `house3dInside` | Inside | അകം |
| `house3dOutside` | Outside | പുറം |
| `house3dAllFloors` | All | എല്ലാം |
| `house3dHint` | Drag to turn · pinch to zoom | തിരിക്കാൻ വിരൽ കൊണ്ട് വലിക്കുക · സൂം ചെയ്യാൻ രണ്ടു വിരലുകൾ അകറ്റുക |
| `house3dLabel` | 3D model of the house | വീടിന്റെ 3D മോഡൽ |
| `housePackButton` | Share house pack (PDF) | വീടിന്റെ പാക്ക് (PDF) പങ്കിടൂ |
| `housePackMaking` | Making your house pack… | നിങ്ങളുടെ വീടിന്റെ പാക്ക് തയ്യാറാകുന്നു… |
| `housePackFailed` | The house pack could not be made. Please try again. | വീടിന്റെ പാക്ക് ഉണ്ടാക്കാൻ കഴിഞ്ഞില്ല. ദയവായി വീണ്ടും ശ്രമിക്കൂ. |
| `housePackTitle` | House pack | വീടിന്റെ പാക്ക് |
| `housePackSubtitle` | Plan, 3D views and cost of your house, to show your builder or mistri. | നിങ്ങളുടെ വീടിന്റെ പ്ലാൻ, 3D ചിത്രങ്ങൾ, ചെലവ് — നിങ്ങളുടെ ബിൽഡറെയോ മേസ്തിരിയെയോ കാണിക്കാൻ. |
| `housePackPincode` | Pincode | പിൻകോഡ് |
| `housePackPlotSize` | Plot size | പ്ലോട്ടിന്റെ വലുപ്പം |
| `housePackDate` | Date | തീയതി |
| `housePackFront` | Outside, from the road | പുറത്ത്, റോഡിന്റെ ഭാഗത്തുനിന്ന് |
| `housePackMoreSides` | Outside, from two more sides | പുറത്ത്, മറ്റു രണ്ടു വശങ്ങളിൽനിന്ന് |
| `housePackBackLeft` | From the back, left | പിന്നിൽ, ഇടതുവശത്തുനിന്ന് |
| `housePackRight` | From the right | വലതുവശത്തുനിന്ന് |
| `housePackInside` | Inside, in 3D | അകത്ത്, 3D-യിൽ |
| `housePackRooms` | Rooms | മുറികൾ |
| `housePackRoom` | Room | മുറി |
| `housePackSize` | Size | വലുപ്പം |
| `housePackArea` | Area | വിസ്തീർണ്ണം |
| `housePackNoCost` | Cost: not worked out yet. Open the Cost tab in the app to get it. | ചെലവ്: ഇതുവരെ കണക്കാക്കിയിട്ടില്ല. ആപ്പിൽ ചെലവ് ടാബ് തുറന്ന് നേടൂ. |
| `housePackPage` | Page {n} of {total} | പേജ് {n} / {total} |
| `houseChoicesTitle` | Your choices | നിങ്ങളുടെ തിരഞ്ഞെടുപ്പുകൾ |
| `houseChoiceAuto` | Auto | സ്വയം |
| `houseChoiceBedrooms` | Bedrooms | കിടപ്പുമുറികൾ |
| `houseChoiceToilets` | Toilets | ശുചിമുറികൾ |
| `houseToiletCommon` | Common only | പൊതുവായത് മാത്രം |
| `houseToiletOneAttached` | One attached | ഒന്ന് അറ്റാച്ച്ഡ് |
| `houseToiletAllAttached` | All attached | എല്ലാം അറ്റാച്ച്ഡ് |
| `houseChoiceParking` | Parking | പാർക്കിംഗ് |
| `houseParkingNone` | None | വേണ്ട |
| `houseParkingBike` | Bike | ബൈക്ക് |
| `houseParkingCar1` | 1 car | 1 കാർ |
| `houseParkingCar2` | 2 cars | 2 കാറുകൾ |
| `houseChoiceFacing` | Which side is the road? | റോഡ് ഏത് ദിശയിലാണ്? |
| `houseFacingN` | North | വടക്ക് |
| `houseFacingE` | East | കിഴക്ക് |
| `houseFacingS` | South | തെക്ക് |
| `houseFacingW` | West | പടിഞ്ഞാറ് |
| `houseChoiceAlso` | Also want | കൂടി വേണം |
| `houseChoiceVastu` | Follow Vastu | വാസ്തു പ്രകാരം |
| `houseChangeChoices` | Change choices | തിരഞ്ഞെടുപ്പുകൾ മാറ്റുക |
| `houseChoicesSheetTitle` | Change your choices | നിങ്ങളുടെ തിരഞ്ഞെടുപ്പുകൾ മാറ്റുക |
| `houseChoicesSheetConfirm` | Make new plan | പുതിയ പ്ലാൻ ഉണ്ടാക്കുക |
| `houseDesignOf` | Design {n} of {total} | ഡിസൈൻ {n} / {total} |
| `houseNoteBedroomsShort` | Fewer bedrooms than you asked for fit on this plot. | ഈ പ്ലോട്ടിൽ നിങ്ങൾ ചോദിച്ചതിലും കുറവ് കിടപ്പുമുറികളേ ഉൾക്കൊണ്ടുള്ളൂ. |
| `houseNoteRoomDropped` | There was no room for: {room} | ഇതിന് സ്ഥലം കിട്ടിയില്ല: {room} |
| `houseNoteParkingReduced` | Less parking than you asked for fits on this plot. | ഈ പ്ലോട്ടിൽ ചോദിച്ചതിലും കുറവ് പാർക്കിംഗേ ഉൾക്കൊണ്ടുള്ളൂ. |
| `houseNoteVastu` | Vastu could not be followed for: {rule} | ഈ വാസ്തു നിയമം പാലിക്കാനായില്ല: {rule} |
| `houseVastuKitchenSe` | kitchen in the south-east | തെക്കുകിഴക്ക് അടുക്കള |
| `houseVastuMasterSw` | master bedroom in the south-west | തെക്കുപടിഞ്ഞാറ് മാസ്റ്റർ കിടപ്പുമുറി |
| `houseVastuPoojaNe` | pooja room in the north-east | വടക്കുകിഴക്ക് പൂജാമുറി |
| `houseVastuNoToiletNe` | no toilet in the north-east | വടക്കുകിഴക്ക് ശുചിമുറി പാടില്ല |
| `houseVastuStairsSw` | stairs in the south or west | തെക്കോ പടിഞ്ഞാറോ കോണിപ്പടി |
| `houseNoteNoPassage` | The plot is too narrow for a passage: the rooms open into each other. | പ്ലോട്ട് ഇടനാഴിക്ക് വളരെ ഇടുങ്ങിയതാണ്: മുറികൾ ഒന്നിലേക്കൊന്ന് തുറക്കുന്നു. |
| `houseNoteUpperUnplanned` | The plot is too small for stairs: the floors above are left open. | പ്ലോട്ട് കോണിപ്പടിക്ക് വളരെ ചെറുതാണ്: മുകളിലെ നിലകൾ തുറന്നിട്ടിരിക്കുന്നു. |
| `houseRoomPassage` | Passage | ഇടനാഴി |
| `houseRoomPorch` | Porch | പോർച്ച് |
| `houseRoomDress` | Dressing | ഡ്രസ്സിംഗ് |
| `houseRoomOpenSpace` | Open space | തുറസ്സായ സ്ഥലം |
| `houseRoomGarden` | Garden | പൂന്തോട്ടം |
| `houseRoomTerrace` | Terrace | ടെറസ് |
| `housePoojaRoom` | Pooja room | പൂജാമുറി |
| `otpChange` | Change | മാറ്റുക |
| `otpAutoFill` | We fill it in for you when the SMS arrives | SMS വന്നാലുടൻ കോഡ് സ്വയം നിറയും |
| `otpNotReceived` | Didn’t get it? | കോഡ് കിട്ടിയില്ലേ? |
| `signInHeadline` | Your house plan, ready in a minute | നിങ്ങളുടെ വീടിന്റെ പ്ലാൻ, ഒരു മിനിറ്റിൽ തയ്യാർ |
| `signInPitch` | Plan, 3D model and building cost for your plot. Made for Indian homes. | നിങ്ങളുടെ പ്ലോട്ടിന് പ്ലാൻ, 3D മോഡൽ, നിർമ്മാണ ചെലവ്. ഇന്ത്യൻ വീടുകൾക്കായി. |
| `signInTile3d` | 3D model | 3D മോഡൽ |
| `houseSectionPlot` | 1 · Your plot | 1 · നിങ്ങളുടെ പ്ലോട്ട് |
| `houseSectionHome` | 2 · Your home | 2 · നിങ്ങളുടെ വീട് |
| `houseMoreOptions` | More options · toilets, quality | കൂടുതൽ ഓപ്ഷനുകൾ · ടോയ്‌ലറ്റ്, ഗുണനിലവാരം |
| `houseFewerOptions` | Fewer options | കുറച്ച് ഓപ്ഷനുകൾ |
| `housePackCardTitle` | House pack for your builder | നിങ്ങളുടെ ബിൽഡർക്കുള്ള വീടിന്റെ പാക്ക് |
| `housePackCardBody` | Plan, 3D views and cost in one PDF | പ്ലാൻ, 3D ചിത്രങ്ങൾ, ചെലവ്, ഒരു PDF-ൽ |
| `housePackCardSend` | Send | അയയ്ക്കുക |
| `paywallPerkPlan` | Floor plan in your language | നിങ്ങളുടെ ഭാഷയിൽ വീടിന്റെ പ്ലാൻ |
| `paywallPerk3d` | 3D model to share | പങ്കിടാൻ 3D മോഡൽ |
| `paywallPerkPack` | Cost and a PDF for your builder | ചെലവും ബിൽഡർക്കുള്ള PDF-ഉം |
| `profileSignedInWith` | Signed in with your mobile number | നിങ്ങളുടെ മൊബൈൽ നമ്പർ ഉപയോഗിച്ച് സൈൻ ഇൻ ചെയ്തു |
| `profilePremium` | Premium | പ്രീമിയം |
| `profilePlansLeftLabel` | {n, plural, =1{plan left today} other{plans left today}} | {n, plural, other{ഇന്ന് ബാക്കിയുള്ള പ്ലാനുകൾ}} |
| `profilePlotsSavedLabel` | {n, plural, =1{plot saved} other{plots saved}} | {n, plural, other{സേവ് ചെയ്ത പ്ലോട്ടുകൾ}} |
| `profileHelp` | Help: call or WhatsApp | സഹായം: കോൾ അല്ലെങ്കിൽ WhatsApp |
| `profileWhatsApp` | WhatsApp | WhatsApp |
| `profilePolicies` | Terms and policies | നിബന്ധനകളും നയങ്ങളും |
