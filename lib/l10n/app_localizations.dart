import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';
import 'app_localizations_en.dart';
import 'app_localizations_es.dart';
import 'app_localizations_fr.dart';
import 'app_localizations_it.dart';
import 'app_localizations_ja.dart';
import 'app_localizations_ko.dart';
import 'app_localizations_pt.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of L
/// returned by `L.of(context)`.
///
/// Applications need to include `L.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: L.localizationsDelegates,
///   supportedLocales: L.supportedLocales,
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
/// be consistent with the languages listed in the L.supportedLocales
/// property.
abstract class L {
  L(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static L of(BuildContext context) {
    return Localizations.of<L>(context, L)!;
  }

  static const LocalizationsDelegate<L> delegate = _LDelegate();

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
    Locale('de'),
    Locale('en'),
    Locale('es'),
    Locale('fr'),
    Locale('it'),
    Locale('ja'),
    Locale('ko'),
    Locale('pt'),
    Locale('pt', 'BR'),
    Locale('zh'),
  ];

  /// The product name, as shown in the task switcher.
  ///
  /// In en, this message translates to:
  /// **'Vantera'**
  String get appTitle;

  /// Small tracked label above the hero number on the dashboard. Deliberately not 'AUTONOMY': that is RV-trade jargon the app never defines, and the eyebrow's whole job is to say what the number underneath it counts.
  ///
  /// In en, this message translates to:
  /// **'OFF-GRID FOR'**
  String get autonomyEyebrow;

  /// Shown on the home gate card, under the blurred hero. The date is when the model last had real evidence, never today. Leads with 'paused' because 'last updated 9 Aug' on its own reads as a stale app rather than a withheld feature.
  ///
  /// In en, this message translates to:
  /// **'paused · last updated {date}'**
  String lastUpdated(String date);

  /// Replaces lastUpdated when nothing has ever been logged, so there is no date to name.
  ///
  /// In en, this message translates to:
  /// **'paused'**
  String get notUpdating;

  /// No description provided for @logCtaEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing logged yet. Estimates until you log a fill.'**
  String get logCtaEmpty;

  /// Under the log button on the dashboard.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 entry logged · model accuracy improving} other{{count} entries logged · model accuracy improving}}'**
  String logCount(int count);

  /// No description provided for @logAFillOrDump.
  ///
  /// In en, this message translates to:
  /// **'Log a fill or dump'**
  String get logAFillOrDump;

  /// No description provided for @sevenDayPlan.
  ///
  /// In en, this message translates to:
  /// **'Seven-day plan'**
  String get sevenDayPlan;

  /// No description provided for @sevenDayPlanHint.
  ///
  /// In en, this message translates to:
  /// **'Opens the full plan'**
  String get sevenDayPlanHint;

  /// No description provided for @solarUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Solar forecast unavailable.'**
  String get solarUnavailable;

  /// No description provided for @solarUnavailableKnown.
  ///
  /// In en, this message translates to:
  /// **'Using your setup’s typical yield.'**
  String get solarUnavailableKnown;

  /// No description provided for @syncedNoForecast.
  ///
  /// In en, this message translates to:
  /// **'Synced. Solar forecast still unavailable.'**
  String get syncedNoForecast;

  /// The 'what broke' sentence for an offline failure. {feature} is what the user was looking at, e.g. 'Solar forecast'. See failureWhat in l10n_bridges.dart.
  ///
  /// In en, this message translates to:
  /// **'{feature} unavailable offline.'**
  String failureOffline(String feature);

  /// No description provided for @failureStorageFull.
  ///
  /// In en, this message translates to:
  /// **'Your phone is out of space, so {feature} can\'t be saved.'**
  String failureStorageFull(String feature);

  /// No description provided for @failureClockSkew.
  ///
  /// In en, this message translates to:
  /// **'Your phone\'s clock changed, so {feature} has been recalculated.'**
  String failureClockSkew(String feature);

  /// No description provided for @failurePermissionRevoked.
  ///
  /// In en, this message translates to:
  /// **'{feature} needs a permission that was turned off.'**
  String failurePermissionRevoked(String feature);

  /// The 'what broke' sentence when the database cannot be opened. Retrying cannot help, so render sites must pass onRetry:null.
  ///
  /// In en, this message translates to:
  /// **'{feature} couldn\'t be opened — restart the app, and contact support if it happens again.'**
  String failureDatabaseCorrupt(String feature);

  /// The 'what broke' sentence when a schema migration failed. Retrying cannot help, so render sites must pass onRetry:null.
  ///
  /// In en, this message translates to:
  /// **'{feature} couldn\'t be updated — restart the app, and contact support if it happens again.'**
  String failureMigrationFailed(String feature);

  /// The fallback 'what broke' sentence for every other failure kind.
  ///
  /// In en, this message translates to:
  /// **'{feature} unavailable.'**
  String failureUnavailable(String feature);

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @online.
  ///
  /// In en, this message translates to:
  /// **'Online'**
  String get online;

  /// No description provided for @offlineWith.
  ///
  /// In en, this message translates to:
  /// **'Offline. {detail}'**
  String offlineWith(String detail);

  /// No description provided for @allSynced.
  ///
  /// In en, this message translates to:
  /// **'ALL SYNCED'**
  String get allSynced;

  /// No description provided for @toSync.
  ///
  /// In en, this message translates to:
  /// **'{count} TO SYNC'**
  String toSync(int count);

  /// No description provided for @paywallSetUp.
  ///
  /// In en, this message translates to:
  /// **'{rig} — set up'**
  String paywallSetUp(String rig);

  /// No description provided for @paywallWelcomeBack.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Welcome back — your 1 log and your model are exactly where you left them.} other{Welcome back — your {count} logs and your model are exactly where you left them.}}'**
  String paywallWelcomeBack(int count);

  /// The '— today' is the whole argument for a subscription in two words: the number is a reading, not a fact about the van. paywallPromise directly beneath says what moves it.
  ///
  /// In en, this message translates to:
  /// **'You’re at {duration} — today.'**
  String paywallHeadline(String duration);

  /// The one line on this screen that says what is actually for sale, above the price rather than below it. Everything above it is the user's own number; everything below it is the offer. Every clause is a thing the app does on a screen the user can reach — no outcome claims, no statistics.
  ///
  /// In en, this message translates to:
  /// **'That moves with the weather and with every fill you log. Vantera keeps it right, and names the stop to make before you run dry.'**
  String get paywallPromise;

  /// No description provided for @gateEyebrow.
  ///
  /// In en, this message translates to:
  /// **'SUBSCRIBERS ONLY'**
  String get gateEyebrow;

  /// No description provided for @gateUnlock.
  ///
  /// In en, this message translates to:
  /// **'See plans →'**
  String get gateUnlock;

  /// No description provided for @gateKeepsYourData.
  ///
  /// In en, this message translates to:
  /// **'Free trial for new subscribers. Cancel any time — your logs stay on this phone either way.'**
  String get gateKeepsYourData;

  /// ProGate copy. Each gate names the thing being withheld in the user's terms — never 'premium feature' — and never implies anything was taken away, because nothing was.
  ///
  /// In en, this message translates to:
  /// **'This is where the number becomes yours.'**
  String get gateLogTitle;

  /// No description provided for @gateLogBody.
  ///
  /// In en, this message translates to:
  /// **'Every fill and dump you log teaches the model this van — your showers, your fridge. Without them we’re using somebody else’s average.'**
  String get gateLogBody;

  /// No description provided for @gateMapTitle.
  ///
  /// In en, this message translates to:
  /// **'Water, dumps and propane, on the road you’re already on.'**
  String get gateMapTitle;

  /// No description provided for @gateMapBody.
  ///
  /// In en, this message translates to:
  /// **'Stops filtered to what your van actually takes and ranked by detour, saved to the phone — so the map still works in the valley with no signal.'**
  String get gateMapBody;

  /// No description provided for @gateBuildTitle.
  ///
  /// In en, this message translates to:
  /// **'Change the van before you spend on it.'**
  String get gateBuildTitle;

  /// No description provided for @gateBuildBody.
  ///
  /// In en, this message translates to:
  /// **'Move the tank, the battery or the array and watch the days answer — the same arithmetic as your live number. Cheaper to find out here than in a workshop.'**
  String get gateBuildBody;

  /// No description provided for @gateForecastTitle.
  ///
  /// In en, this message translates to:
  /// **'Know the day you run out. In advance.'**
  String get gateForecastTitle;

  /// No description provided for @gateForecastBody.
  ///
  /// In en, this message translates to:
  /// **'Seven days of sun, weather and your own use, simulated hour by hour. It names the day, the thing that runs out, and the stop to make first.'**
  String get gateForecastBody;

  /// Home is gated too since ADR 0024, but ProGate renders the real dashboard blurred underneath — so this copy points at what is behind it rather than describing a feature in the abstract.
  ///
  /// In en, this message translates to:
  /// **'Your number, live.'**
  String get gateHomeTitle;

  /// No description provided for @gateHomeBody.
  ///
  /// In en, this message translates to:
  /// **'That is your van behind the blur — your tanks, your battery, the weather where you are, recalculated every day. It is real; it just isn’t running yet.'**
  String get gateHomeBody;

  /// No description provided for @gateResourceTitle.
  ///
  /// In en, this message translates to:
  /// **'The whole story on one tank.'**
  String get gateResourceTitle;

  /// No description provided for @gateResourceBody.
  ///
  /// In en, this message translates to:
  /// **'What it holds, what you actually use, how sure we are, and the trend across every fill you’ve logged.'**
  String get gateResourceBody;

  /// No description provided for @gateServiceTitle.
  ///
  /// In en, this message translates to:
  /// **'Everything known about this stop.'**
  String get gateServiceTitle;

  /// No description provided for @gateServiceBody.
  ///
  /// In en, this message translates to:
  /// **'What it takes, what it costs, when someone last found it working, and how far off your route it really is.'**
  String get gateServiceBody;

  /// No description provided for @gateRegionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Take the map where the signal isn’t.'**
  String get gateRegionsTitle;

  /// No description provided for @gateRegionsBody.
  ///
  /// In en, this message translates to:
  /// **'Download a region — tiles, stops and forecast — and every screen keeps working on the ferry and at the far end of the track. You choose what is stored, and see what it costs.'**
  String get gateRegionsBody;

  /// The way out of a gate that is not a purchase. Export and erasure are a right, not a feature: this is the only entrance to them a locked user can reach, because the other one is on the gated build tab. Never remove it, never bury it.
  ///
  /// In en, this message translates to:
  /// **'Export or delete my data'**
  String get gateMyData;

  /// No description provided for @accountTitle.
  ///
  /// In en, this message translates to:
  /// **'Your data'**
  String get accountTitle;

  /// No description provided for @paywallClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get paywallClose;

  /// No description provided for @paywallCloseHint.
  ///
  /// In en, this message translates to:
  /// **'Dismisses the offer. The app stops working things out for you; nothing is deleted, and you can still export everything.'**
  String get paywallCloseHint;

  /// Paywall panel heading. The gap between what the user guessed on the summary screen, before seeing anything, and what the model actually returned. Absent when they guessed within half a day — someone who called it must not be told they cannot be trusted to.
  ///
  /// In en, this message translates to:
  /// **'You were {delta} out.'**
  String guessGapTitle(String delta);

  /// Body of the same panel. Quotes the user's own prediction back, then the derived number, then the one thing that narrows the difference. Deliberately not smug: the gap is the product's reason to exist, not the user's mistake.
  ///
  /// In en, this message translates to:
  /// **'You guessed {guess}. You’re at {actual}. That gap closes every time you log a fill.'**
  String guessGap(String guess, String actual);

  /// No description provided for @tuneDiscoveryTitle.
  ///
  /// In en, this message translates to:
  /// **'You worked this out yourself.'**
  String get tuneDiscoveryTitle;

  /// The one line on the paywall that is a fact rather than a promise: the what-if the user left on the previous screen, recomputed by the same function as the hero number. Absent when they moved nothing.
  ///
  /// In en, this message translates to:
  /// **'{control} at {value} takes you to {duration}.'**
  String tuneDiscovery(String control, String value, String duration);

  /// No description provided for @variantPersonal.
  ///
  /// In en, this message translates to:
  /// **'That’s your van’s number, not a rule of thumb.'**
  String get variantPersonal;

  /// No description provided for @variantLoss.
  ///
  /// In en, this message translates to:
  /// **'Without a subscription it’s a screenshot — frozen the day you stop. Your logs stay yours either way.'**
  String get variantLoss;

  /// The D3 arm. It used to read 'Vans like yours plan a week ahead with this' — social proof with no user count behind it, on an app that has never shipped, which is misleading content under both stores' guidelines and an FTC endorsement problem in the US. Same job, same slot, but a claim about the model rather than about a crowd, and one the conditioning backtests in packages/vantera_domain/test can actually stand behind. Put a crowd claim back only when there is a real number for it.
  ///
  /// In en, this message translates to:
  /// **'It gets sharper every time you log a fill. Our average never will.'**
  String get variantSocial;

  /// Makes the calibration visible while it happens — the rings already go dashed-to-solid and the band already narrows, but nothing said so. 'CAN BE', never 'WILL BE': passing the observation count makes measured possible, not certain, because the variance condition still has to be met. See LearnedRates.fillsUntilMeasured.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{ONE MORE FILL AND YOUR {resource} RATE CAN BE MEASURED, NOT ESTIMATED} other{{count} MORE FILLS AND YOUR {resource} RATE CAN BE MEASURED, NOT ESTIMATED}}'**
  String calibrationFills(int count, String resource);

  /// The sticky bar that appears once the offer scrolls off the top. Deliberately a scroll-to and not a second buy button: the auto-renew disclosure has to sit next to the control that commits, and a bar that charges the card with the terms three screens away is the placement both stores reject.
  ///
  /// In en, this message translates to:
  /// **'See the price →'**
  String get paywallSeePlans;

  /// STRATEGY 6 · benefit headline directly above the buy button: first value in van terms (an overnight is autonomy plus the stop to make) inside 7 days. States what the week gives, never a rating, a saving or an outcome statistic.
  ///
  /// In en, this message translates to:
  /// **'Get your first perfect overnight in 7 days'**
  String get paywallAboveCtaHeadline;

  /// STRATEGY 6 · bullet above the buy button, five words at most: the forecast names the binding limit every day.
  ///
  /// In en, this message translates to:
  /// **'Know your limit daily'**
  String get paywallAboveCtaBullet1;

  /// STRATEGY 6 · bullet above the buy button, five words at most: service stops filtered and ranked by detour.
  ///
  /// In en, this message translates to:
  /// **'Stops on your route'**
  String get paywallAboveCtaBullet2;

  /// STRATEGY 6 · bullet above the buy button, five words at most: downloaded regions keep computing offline.
  ///
  /// In en, this message translates to:
  /// **'Works with no signal'**
  String get paywallAboveCtaBullet3;

  /// It used to read 'WHEN YOU PAY' — the same three rows, titled as a warning at the exact moment someone is deciding. Same facts, same disclosure, framed as the reassurance it actually is.
  ///
  /// In en, this message translates to:
  /// **'HOW THE FREE TRIAL WORKS'**
  String get trialTimelineEyebrow;

  /// No description provided for @trialTodayWhen.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get trialTodayWhen;

  /// {offer} is the store's own introductory-offer string, never our own '7 days free' — trial length is configured per product and is routinely 3, 14 or 30 days.
  ///
  /// In en, this message translates to:
  /// **'{offer} starts now. Everything unlocks, and you are not charged.'**
  String trialTodayWhat(String offer);

  /// No description provided for @trialEndsWhen.
  ///
  /// In en, this message translates to:
  /// **'Then'**
  String get trialEndsWhen;

  /// No description provided for @trialEndsWhat.
  ///
  /// In en, this message translates to:
  /// **'It renews at the price above unless you cancel — two taps in Settings.'**
  String get trialEndsWhat;

  /// No description provided for @benefitsEyebrow.
  ///
  /// In en, this message translates to:
  /// **'WHAT YOU GET'**
  String get benefitsEyebrow;

  /// No description provided for @benefitLearnsTitle.
  ///
  /// In en, this message translates to:
  /// **'It becomes your van, not an average one'**
  String get benefitLearnsTitle;

  /// This row used to promise 'within a fortnight, the number is running on your consumption' — the app telling a seven-day trialist that its best feature arrives after the bill, and not even the whole truth: `planAssumesFull` means one entry is the single largest jump the number makes. Lead with that. Every body in this list is one clause: six rows of 30-word prose below the price is an argument nobody finishes reading.
  ///
  /// In en, this message translates to:
  /// **'your first entry moves the number more than any other; every fill after it trades our estimate for your showers, your fridge, your winter'**
  String get benefitLearnsBody;

  /// No description provided for @benefitLiveTitle.
  ///
  /// In en, this message translates to:
  /// **'A number that keeps up'**
  String get benefitLiveTitle;

  /// No description provided for @benefitLiveBody.
  ///
  /// In en, this message translates to:
  /// **'recalculated every day against the weather where you actually are, not where you set off'**
  String get benefitLiveBody;

  /// No description provided for @benefitPlanTitle.
  ///
  /// In en, this message translates to:
  /// **'The week, before it happens'**
  String get benefitPlanTitle;

  /// No description provided for @benefitPlanBody.
  ///
  /// In en, this message translates to:
  /// **'seven days simulated hour by hour: which day you run dry, and what runs out first'**
  String get benefitPlanBody;

  /// No description provided for @benefitWaterTitle.
  ///
  /// In en, this message translates to:
  /// **'Water, dumps and propane on your route'**
  String get benefitWaterTitle;

  /// No description provided for @benefitWaterBody.
  ///
  /// In en, this message translates to:
  /// **'stops filtered to what your van takes, ranked by detour, saved to the phone'**
  String get benefitWaterBody;

  /// No description provided for @benefitOfflineTitle.
  ///
  /// In en, this message translates to:
  /// **'Works with no signal'**
  String get benefitOfflineTitle;

  /// No description provided for @benefitOfflineBody.
  ///
  /// In en, this message translates to:
  /// **'download a region and every screen still computes, offline, on this phone'**
  String get benefitOfflineBody;

  /// No description provided for @planAnnual.
  ///
  /// In en, this message translates to:
  /// **'ANNUAL'**
  String get planAnnual;

  /// No description provided for @planMonthly.
  ///
  /// In en, this message translates to:
  /// **'MONTHLY'**
  String get planMonthly;

  /// No description provided for @bestValue.
  ///
  /// In en, this message translates to:
  /// **'BEST VALUE'**
  String get bestValue;

  /// The unit word in '{price}/{unit}' composites (autoRenew, subscribeFor). Plan.period carries the store's canonical token — 'year', 'month', or raw ISO 8601 for anything else — and the word is chosen here at render, never in the billing layer, which has no locale.
  ///
  /// In en, this message translates to:
  /// **'year'**
  String get periodYear;

  /// The month twin of periodYear.
  ///
  /// In en, this message translates to:
  /// **'month'**
  String get periodMonth;

  /// No description provided for @planPerYear.
  ///
  /// In en, this message translates to:
  /// **'{price} / year'**
  String planPerYear(String price);

  /// No description provided for @planPerMonth.
  ///
  /// In en, this message translates to:
  /// **'{price} / month'**
  String planPerMonth(String price);

  /// The intro-offer line. Both halves come from the store, never from the app.
  ///
  /// In en, this message translates to:
  /// **'{offer}, then {price}'**
  String planIntroThen(String offer, String price);

  /// No description provided for @planPerMonthBilledYearly.
  ///
  /// In en, this message translates to:
  /// **'{perMonth}/mo, billed yearly'**
  String planPerMonthBilledYearly(String perMonth);

  /// The annual anchor. Both halves come from the store as numbers (Plan.amount), never from parsing a localised price string — see _savingPercent in offer.dart, which also refuses the claim when the two plans are in different currencies or the saving is under 5%. Falls back to planPerMonthBilledYearly whenever the comparison is not safe to make.
  ///
  /// In en, this message translates to:
  /// **'{perMonth}/mo, billed yearly — {percent}% less than monthly'**
  String planPerMonthSaving(String perMonth, int percent);

  /// Required next to the purchase control by both stores, and required before the commitment by EU consumer law.
  ///
  /// In en, this message translates to:
  /// **'{offer}, then {price}. Renews automatically until cancelled. Cancel any time in Settings, at least 24 hours before renewal.'**
  String autoRenewIntro(String offer, String price);

  /// No description provided for @autoRenew.
  ///
  /// In en, this message translates to:
  /// **'{price}. Renews automatically until cancelled. Cancel any time in Settings, at least 24 hours before renewal.'**
  String autoRenew(String price);

  /// No description provided for @checkingPrices.
  ///
  /// In en, this message translates to:
  /// **'Checking prices with the store…'**
  String get checkingPrices;

  /// No description provided for @priceUnreachable.
  ///
  /// In en, this message translates to:
  /// **'The store is not reachable, so we cannot show you the price you would be charged. Try again when you have signal.'**
  String get priceUnreachable;

  /// No description provided for @buying.
  ///
  /// In en, this message translates to:
  /// **'One moment…'**
  String get buying;

  /// No description provided for @checkingPrice.
  ///
  /// In en, this message translates to:
  /// **'Checking price…'**
  String get checkingPrice;

  /// No description provided for @priceUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Price unavailable'**
  String get priceUnavailable;

  /// No description provided for @priceUnavailableHint.
  ///
  /// In en, this message translates to:
  /// **'Unavailable until the store confirms the price'**
  String get priceUnavailableHint;

  /// No description provided for @startFree.
  ///
  /// In en, this message translates to:
  /// **'Start {offer}'**
  String startFree(String offer);

  /// No description provided for @subscribeFor.
  ///
  /// In en, this message translates to:
  /// **'Subscribe — {price}'**
  String subscribeFor(String price);

  /// No description provided for @noChargeToday.
  ///
  /// In en, this message translates to:
  /// **'No charge today. Cancel any time in Settings.'**
  String get noChargeToday;

  /// No description provided for @restorePurchases.
  ///
  /// In en, this message translates to:
  /// **'Restore purchases'**
  String get restorePurchases;

  /// No description provided for @restoring.
  ///
  /// In en, this message translates to:
  /// **'Checking with the store…'**
  String get restoring;

  /// No description provided for @terms.
  ///
  /// In en, this message translates to:
  /// **'Terms'**
  String get terms;

  /// No description provided for @privacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get privacy;

  /// No description provided for @couldNotOpen.
  ///
  /// In en, this message translates to:
  /// **'Could not open {url}'**
  String couldNotOpen(String url);

  /// No description provided for @storeNoConnectionPurchase.
  ///
  /// In en, this message translates to:
  /// **'No connection to the store. Nothing was charged.'**
  String get storeNoConnectionPurchase;

  /// No description provided for @storeFailedPurchase.
  ///
  /// In en, this message translates to:
  /// **'The store could not complete that. Nothing was charged.'**
  String get storeFailedPurchase;

  /// Ask-to-Buy or a step-up payment method: the store has the order but has not completed it. Must not say 'failed' — the charge may still land — and must not claim the purchase succeeded, because nothing is granted yet. The unlock happens by itself when the store answers.
  ///
  /// In en, this message translates to:
  /// **'Your purchase is waiting for approval. Everything unlocks automatically once it is approved.'**
  String get storePurchasePending;

  /// No description provided for @restored.
  ///
  /// In en, this message translates to:
  /// **'Restored. You’re all set.'**
  String get restored;

  /// No description provided for @nothingToRestore.
  ///
  /// In en, this message translates to:
  /// **'Nothing to restore on this store account.'**
  String get nothingToRestore;

  /// No description provided for @storeNoConnectionRestore.
  ///
  /// In en, this message translates to:
  /// **'No connection to the store. Try again when you have signal.'**
  String get storeNoConnectionRestore;

  /// No description provided for @storeFailedRestore.
  ///
  /// In en, this message translates to:
  /// **'The store could not check that. Try again shortly.'**
  String get storeFailedRestore;

  /// No description provided for @trialEndsOn.
  ///
  /// In en, this message translates to:
  /// **'Your trial ends {date}.'**
  String trialEndsOn(String date);

  /// No description provided for @sinceYouStarted.
  ///
  /// In en, this message translates to:
  /// **'SINCE YOU STARTED'**
  String get sinceYouStarted;

  /// No description provided for @fillsLogged.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{fill or dump logged} other{fills and dumps logged}}'**
  String fillsLogged(int count);

  /// The resource label leads the sentence because it arrives capitalised ('Grey water') and localised elsewhere; it cannot be safely lowercased mid-sentence in every locale.
  ///
  /// In en, this message translates to:
  /// **'{resource} — your real use, {confidence}'**
  String yourRealUse(String resource, String confidence);

  /// A rate readout: an already-formatted amount, per day.
  ///
  /// In en, this message translates to:
  /// **'{amount}/day'**
  String perDay(String amount);

  /// No description provided for @modelAccuracy.
  ///
  /// In en, this message translates to:
  /// **'model accuracy, measured against your own logs'**
  String get modelAccuracy;

  /// No description provided for @nothingToDo.
  ///
  /// In en, this message translates to:
  /// **'Nothing to do if you want to continue.'**
  String get nothingToDo;

  /// No description provided for @planStartsOn.
  ///
  /// In en, this message translates to:
  /// **'On {date} your plan starts. Nothing to do if you want to continue.'**
  String planStartsOn(String date);

  /// No description provided for @soundsGood.
  ///
  /// In en, this message translates to:
  /// **'Sounds good'**
  String get soundsGood;

  /// No description provided for @managePlan.
  ///
  /// In en, this message translates to:
  /// **'Manage plan'**
  String get managePlan;

  /// No description provided for @recoveryEyebrow.
  ///
  /// In en, this message translates to:
  /// **'SOMETHING IS WRONG'**
  String get recoveryEyebrow;

  /// No description provided for @recoveryTitle.
  ///
  /// In en, this message translates to:
  /// **'{app} could not start.'**
  String recoveryTitle(String app);

  /// No description provided for @recoveryBody.
  ///
  /// In en, this message translates to:
  /// **'Your logs are still on this phone — the app just cannot open right now. Sending the report below is the fastest way to get them back, and it contains no location data and nothing about where you have parked.'**
  String get recoveryBody;

  /// No description provided for @recoverySend.
  ///
  /// In en, this message translates to:
  /// **'Send a report'**
  String get recoverySend;

  /// No description provided for @recoverySendFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open the share sheet. Try again, or contact support.'**
  String get recoverySendFailed;

  /// No description provided for @recoveryStartOver.
  ///
  /// In en, this message translates to:
  /// **'Start over'**
  String get recoveryStartOver;

  /// No description provided for @recoveryStartOverWarning.
  ///
  /// In en, this message translates to:
  /// **'Starting over deletes every log, every downloaded region and your van setup. It cannot be undone, and your subscription is unaffected — restore it from the paywall afterwards.'**
  String get recoveryStartOverWarning;

  /// No description provided for @recoveryDeleting.
  ///
  /// In en, this message translates to:
  /// **'Deleting…'**
  String get recoveryDeleting;

  /// No description provided for @recoveryConfirmDelete.
  ///
  /// In en, this message translates to:
  /// **'Yes, delete everything and restart'**
  String get recoveryConfirmDelete;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @recoveryDoneTitle.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get recoveryDoneTitle;

  /// No description provided for @recoveryDoneBody.
  ///
  /// In en, this message translates to:
  /// **'Close {app} completely and open it again to finish setting up.'**
  String recoveryDoneBody(String app);

  /// No description provided for @ok.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get ok;

  /// No description provided for @gaugeOpensDetail.
  ///
  /// In en, this message translates to:
  /// **'Opens {resource} in detail'**
  String gaugeOpensDetail(String resource);

  /// No description provided for @chartDayValue.
  ///
  /// In en, this message translates to:
  /// **'{weekday} {date}: {amount} {unit}'**
  String chartDayValue(String weekday, String date, String amount, String unit);

  /// No description provided for @chartDayEmpty.
  ///
  /// In en, this message translates to:
  /// **'{weekday} {date}: nothing logged'**
  String chartDayEmpty(String weekday, String date);

  /// No description provided for @chartEstimatePerDay.
  ///
  /// In en, this message translates to:
  /// **'Estimated {amount} {unit} per day'**
  String chartEstimatePerDay(String amount, String unit);

  /// No description provided for @chartEmpty.
  ///
  /// In en, this message translates to:
  /// **'Daily use chart. Nothing logged in the last {days} days.'**
  String chartEmpty(int days);

  /// No description provided for @chartSummary.
  ///
  /// In en, this message translates to:
  /// **'Daily use chart, {days} days, {measured} of them measured.'**
  String chartSummary(int days, int measured);

  /// No description provided for @quickLog.
  ///
  /// In en, this message translates to:
  /// **'Quick log'**
  String get quickLog;

  /// No description provided for @backToActions.
  ///
  /// In en, this message translates to:
  /// **'Back to the action list'**
  String get backToActions;

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @logNotSaved.
  ///
  /// In en, this message translates to:
  /// **'That did not save. Nothing was logged — try again.'**
  String get logNotSaved;

  /// No description provided for @entryDeleted.
  ///
  /// In en, this message translates to:
  /// **'Entry deleted.'**
  String get entryDeleted;

  /// No description provided for @deleteFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not delete that. It is still in your log.'**
  String get deleteFailed;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @keep.
  ///
  /// In en, this message translates to:
  /// **'Keep'**
  String get keep;

  /// No description provided for @keepIt.
  ///
  /// In en, this message translates to:
  /// **'Keep it'**
  String get keepIt;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @dismiss.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get dismiss;

  /// No description provided for @deleted.
  ///
  /// In en, this message translates to:
  /// **'Deleted.'**
  String get deleted;

  /// No description provided for @routeNotFoundTitle.
  ///
  /// In en, this message translates to:
  /// **'That link did not work'**
  String get routeNotFoundTitle;

  /// No description provided for @routeNotFoundBody.
  ///
  /// In en, this message translates to:
  /// **'It points somewhere this version of the app does not have. Nothing is wrong with your data.'**
  String get routeNotFoundBody;

  /// No description provided for @routeNotFoundAction.
  ///
  /// In en, this message translates to:
  /// **'Go to my van'**
  String get routeNotFoundAction;

  /// Heading of the brand-styled replacement for Flutter's default error box (ErrorWidget.builder). It can render anywhere a build failed, so it stays short and names no feature.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong'**
  String get genericErrorTitle;

  /// Body of the same error box. No stack trace, no error code: those are for the support bundle, not for a person staring at a broken screen.
  ///
  /// In en, this message translates to:
  /// **'This part of the app stopped working. Restarting the app usually fixes it.'**
  String get genericErrorBody;

  /// No description provided for @storeManageUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Could not open the store. Manage your subscription from your device\'s account settings.'**
  String get storeManageUnavailable;

  /// No description provided for @mapLayersFailed.
  ///
  /// In en, this message translates to:
  /// **'The map loaded, but its stops did not.'**
  String get mapLayersFailed;

  /// No description provided for @stopsNearYou.
  ///
  /// In en, this message translates to:
  /// **'Stops near you'**
  String get stopsNearYou;

  /// No description provided for @rankedByDetour.
  ///
  /// In en, this message translates to:
  /// **'Ranked by detour, not distance.'**
  String get rankedByDetour;

  /// No description provided for @showMap.
  ///
  /// In en, this message translates to:
  /// **'Show map'**
  String get showMap;

  /// No description provided for @showList.
  ///
  /// In en, this message translates to:
  /// **'Show list'**
  String get showList;

  /// No description provided for @downloadThisArea.
  ///
  /// In en, this message translates to:
  /// **'Download this area'**
  String get downloadThisArea;

  /// No description provided for @water.
  ///
  /// In en, this message translates to:
  /// **'Water'**
  String get water;

  /// No description provided for @grey.
  ///
  /// In en, this message translates to:
  /// **'Grey'**
  String get grey;

  /// No description provided for @propane.
  ///
  /// In en, this message translates to:
  /// **'Propane'**
  String get propane;

  /// No description provided for @power.
  ///
  /// In en, this message translates to:
  /// **'Power'**
  String get power;

  /// No description provided for @filterOnRoute.
  ///
  /// In en, this message translates to:
  /// **'On route'**
  String get filterOnRoute;

  /// No description provided for @filterFree.
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get filterFree;

  /// No description provided for @filterHideBlocked.
  ///
  /// In en, this message translates to:
  /// **'Hide blocked'**
  String get filterHideBlocked;

  /// No description provided for @downloadAreaTitle.
  ///
  /// In en, this message translates to:
  /// **'Download this area'**
  String get downloadAreaTitle;

  /// No description provided for @downloadEstimating.
  ///
  /// In en, this message translates to:
  /// **'Working out what this will cost you.'**
  String get downloadEstimating;

  /// Pre-download estimate. Deliberately no stop count: the count is only known once the download has run, and quoting the local table's count here read '0 stops' before every first download.
  ///
  /// In en, this message translates to:
  /// **'About {size}, including this area\'s stops and the forecast.'**
  String downloadSize(String size);

  /// No description provided for @downloadNoPointSource.
  ///
  /// In en, this message translates to:
  /// **'This build has no stop source configured — only map tiles and the forecast will be saved.'**
  String get downloadNoPointSource;

  /// No description provided for @downloadKeepOpen.
  ///
  /// In en, this message translates to:
  /// **'Keep this screen open. Cancelling deletes what has come down so far.'**
  String get downloadKeepOpen;

  /// No description provided for @downloadStart.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get downloadStart;

  /// No description provided for @downloadCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel download'**
  String get downloadCancel;

  /// No description provided for @downloadCancelConfirm.
  ///
  /// In en, this message translates to:
  /// **'Stop here? What has come down so far is removed.'**
  String get downloadCancelConfirm;

  /// No description provided for @downloadNeedsArea.
  ///
  /// In en, this message translates to:
  /// **'No area to download yet — pan the map or wait for your location.'**
  String get downloadNeedsArea;

  /// No description provided for @downloadProgress.
  ///
  /// In en, this message translates to:
  /// **'{size} · {percent}%'**
  String downloadProgress(String size, int percent);

  /// No description provided for @downloadStageTiles.
  ///
  /// In en, this message translates to:
  /// **'Map tiles…'**
  String get downloadStageTiles;

  /// No description provided for @downloadStagePoints.
  ///
  /// In en, this message translates to:
  /// **'Stops…'**
  String get downloadStagePoints;

  /// No description provided for @downloadStageForecast.
  ///
  /// In en, this message translates to:
  /// **'Forecast…'**
  String get downloadStageForecast;

  /// No description provided for @downloadStageDone.
  ///
  /// In en, this message translates to:
  /// **'Finishing…'**
  String get downloadStageDone;

  /// No description provided for @downloadDone.
  ///
  /// In en, this message translates to:
  /// **'Downloaded. {size} for {stops} stops — this area works with no signal now.'**
  String downloadDone(String size, int stops);

  /// No description provided for @downloadFailed.
  ///
  /// In en, this message translates to:
  /// **'That download did not finish. Whatever came down is on the storage screen and can be deleted.'**
  String get downloadFailed;

  /// No description provided for @downloadsTitle.
  ///
  /// In en, this message translates to:
  /// **'Downloads'**
  String get downloadsTitle;

  /// No description provided for @downloadsEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing is downloaded yet. Download a region from the map and it works with no signal — tiles, stops and the forecast together.'**
  String get downloadsEmpty;

  /// No description provided for @onThisPhone.
  ///
  /// In en, this message translates to:
  /// **'On this phone'**
  String get onThisPhone;

  /// No description provided for @interrupted.
  ///
  /// In en, this message translates to:
  /// **'Interrupted'**
  String get interrupted;

  /// No description provided for @regionCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 region} other{{count} regions}}'**
  String regionCount(int count);

  /// No description provided for @stopCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 stop} other{{count} stops}}'**
  String stopCount(int count);

  /// No description provided for @estimatedSize.
  ///
  /// In en, this message translates to:
  /// **'{size} est.'**
  String estimatedSize(String size);

  /// No description provided for @deleteRegion.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}'**
  String deleteRegion(String name);

  /// No description provided for @deleteRegionTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}?'**
  String deleteRegionTitle(String name);

  /// No description provided for @deleteRegionBody.
  ///
  /// In en, this message translates to:
  /// **'Frees {size}. The map and its stops stop working offline in this area.'**
  String deleteRegionBody(String size);

  /// No description provided for @calibrationWithin.
  ///
  /// In en, this message translates to:
  /// **'Size estimates have been within {percent}% of actual.'**
  String calibrationWithin(String percent);

  /// No description provided for @calibrationUnder.
  ///
  /// In en, this message translates to:
  /// **'Size estimates have been off by {percent}% (under-estimating).'**
  String calibrationUnder(String percent);

  /// No description provided for @calibrationOver.
  ///
  /// In en, this message translates to:
  /// **'Size estimates have been off by {percent}% (over-estimating).'**
  String calibrationOver(String percent);

  /// No description provided for @accountHeading.
  ///
  /// In en, this message translates to:
  /// **'ACCOUNT'**
  String get accountHeading;

  /// No description provided for @accountChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking your account…'**
  String get accountChecking;

  /// No description provided for @accountSignedIn.
  ///
  /// In en, this message translates to:
  /// **'Signed in. Your logs sync to your other devices.'**
  String get accountSignedIn;

  /// No description provided for @accountNone.
  ///
  /// In en, this message translates to:
  /// **'No account. Everything works, and everything stays on this phone. Add one only if you want a second device or a way back after losing this one.'**
  String get accountNone;

  /// No description provided for @accountCreate.
  ///
  /// In en, this message translates to:
  /// **'Create an account'**
  String get accountCreate;

  /// No description provided for @accountCreateDetail.
  ///
  /// In en, this message translates to:
  /// **'Passkey, Apple, Google or an email link. No passwords.'**
  String get accountCreateDetail;

  /// No description provided for @accountCreateUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Not available in this version yet. Everything works without one — your data lives on this phone.'**
  String get accountCreateUnavailable;

  /// No description provided for @accountSignOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get accountSignOut;

  /// No description provided for @accountSignOutDetail.
  ///
  /// In en, this message translates to:
  /// **'Keeps every log on this phone.'**
  String get accountSignOutDetail;

  /// No description provided for @accountExport.
  ///
  /// In en, this message translates to:
  /// **'Export my data'**
  String get accountExport;

  /// No description provided for @accountExportDetail.
  ///
  /// In en, this message translates to:
  /// **'Every row this app holds, as JSON.'**
  String get accountExportDetail;

  /// No description provided for @accountManage.
  ///
  /// In en, this message translates to:
  /// **'Manage subscription'**
  String get accountManage;

  /// No description provided for @accountManageDetail.
  ///
  /// In en, this message translates to:
  /// **'Opens the store. Cancelling is done there, not here.'**
  String get accountManageDetail;

  /// No description provided for @accountDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete everything'**
  String get accountDelete;

  /// No description provided for @accountDeleteDetail.
  ///
  /// In en, this message translates to:
  /// **'Account and all local data. Export first — this is final.'**
  String get accountDeleteDetail;

  /// No description provided for @accountSignedInToast.
  ///
  /// In en, this message translates to:
  /// **'Signed in. Nothing was moved.'**
  String get accountSignedInToast;

  /// No description provided for @accountOffline.
  ///
  /// In en, this message translates to:
  /// **'No connection. Your data is safe here meanwhile, and nothing was changed.'**
  String get accountOffline;

  /// No description provided for @accountFailed.
  ///
  /// In en, this message translates to:
  /// **'That did not complete. Nothing was changed.'**
  String get accountFailed;

  /// No description provided for @deleteAllTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete everything?'**
  String get deleteAllTitle;

  /// No description provided for @deleteAllBody.
  ///
  /// In en, this message translates to:
  /// **'Every log, your van profile and your account. This cannot be undone, and it takes up to 30 days to finish on our side.'**
  String get deleteAllBody;

  /// No description provided for @coldTitle.
  ///
  /// In en, this message translates to:
  /// **'How many days until you have to move?'**
  String get coldTitle;

  /// No description provided for @coldBody.
  ///
  /// In en, this message translates to:
  /// **'Most van dwellers guess. You\'re about to know.'**
  String get coldBody;

  /// No description provided for @coldCta.
  ///
  /// In en, this message translates to:
  /// **'Set up my van'**
  String get coldCta;

  /// No description provided for @coldCtaHint.
  ///
  /// In en, this message translates to:
  /// **'Three questions, then your number'**
  String get coldCtaHint;

  /// No description provided for @coldFootnote.
  ///
  /// In en, this message translates to:
  /// **'About a minute · no account, no card'**
  String get coldFootnote;

  /// No description provided for @onboardingContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get onboardingContinue;

  /// No description provided for @onboardingBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get onboardingBack;

  /// No description provided for @onboardingReviewEyebrow.
  ///
  /// In en, this message translates to:
  /// **'REVIEW'**
  String get onboardingReviewEyebrow;

  /// The tracked eyebrow beside the onboarding progress bar.
  ///
  /// In en, this message translates to:
  /// **'STEP {step} / {total}'**
  String onboardingStepEyebrow(int step, int total);

  /// No description provided for @onboardingReviewSpoken.
  ///
  /// In en, this message translates to:
  /// **'Review your answers'**
  String get onboardingReviewSpoken;

  /// What a screen reader says for the eyebrow, unabbreviated.
  ///
  /// In en, this message translates to:
  /// **'Step {step} of {total}'**
  String onboardingStepSpoken(int step, int total);

  /// Announced on arriving at an onboarding step, which a route swap alone leaves silent.
  ///
  /// In en, this message translates to:
  /// **'{step}. {title}'**
  String onboardingAnnouncement(String step, String title);

  /// No description provided for @rigTitle.
  ///
  /// In en, this message translates to:
  /// **'Which van?'**
  String get rigTitle;

  /// No description provided for @rigSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Pick your base vehicle — we already know its specs.'**
  String get rigSubtitle;

  /// No description provided for @rigSearchLabel.
  ///
  /// In en, this message translates to:
  /// **'Search vans by make or model'**
  String get rigSearchLabel;

  /// No description provided for @rigSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search vans'**
  String get rigSearchHint;

  /// No description provided for @rigNoMatches.
  ///
  /// In en, this message translates to:
  /// **'No van by that name. Enter its specs by hand below — four numbers off the door plate and we treat them as factory data.'**
  String get rigNoMatches;

  /// One row of the rig picker. Position is spoken because the list is long and filtered.
  ///
  /// In en, this message translates to:
  /// **'{name}, {sub}. {position} of {total}'**
  String rigRowSemantic(String name, String sub, int position, int total);

  /// No description provided for @rigManualFigures.
  ///
  /// In en, this message translates to:
  /// **'your figures — check them against your V5C or title'**
  String get rigManualFigures;

  /// No description provided for @rigFactoryData.
  ///
  /// In en, this message translates to:
  /// **'confirmed from factory data'**
  String get rigFactoryData;

  /// No description provided for @rigPayloadLine.
  ///
  /// In en, this message translates to:
  /// **'{payload} of payload · GVWR {gvwr}'**
  String rigPayloadLine(String payload, String gvwr);

  /// No description provided for @rigContinueHintDisabled.
  ///
  /// In en, this message translates to:
  /// **'Choose a van first'**
  String get rigContinueHintDisabled;

  /// No description provided for @rigContinueHint.
  ///
  /// In en, this message translates to:
  /// **'Goes to your systems'**
  String get rigContinueHint;

  /// No description provided for @rigFieldWheelbase.
  ///
  /// In en, this message translates to:
  /// **'wheelbase (mm)'**
  String get rigFieldWheelbase;

  /// No description provided for @rigFieldRoof.
  ///
  /// In en, this message translates to:
  /// **'roof height (mm)'**
  String get rigFieldRoof;

  /// No description provided for @rigFieldKerb.
  ///
  /// In en, this message translates to:
  /// **'kerb weight (kg)'**
  String get rigFieldKerb;

  /// No description provided for @rigFieldGvwr.
  ///
  /// In en, this message translates to:
  /// **'GVWR (kg)'**
  String get rigFieldGvwr;

  /// No description provided for @rigManualName.
  ///
  /// In en, this message translates to:
  /// **'My van'**
  String get rigManualName;

  /// No description provided for @rigManualSub.
  ///
  /// In en, this message translates to:
  /// **'entered manually'**
  String get rigManualSub;

  /// No description provided for @rigUseTheseSpecs.
  ///
  /// In en, this message translates to:
  /// **'Use these specs'**
  String get rigUseTheseSpecs;

  /// Toast after the manual specs validate and save.
  ///
  /// In en, this message translates to:
  /// **'Specs saved — treated as factory data from here on.'**
  String get rigSpecsSaved;

  /// A manual-spec field was left blank. {field} is one of the rigFieldName* values, lowercase mid-sentence.
  ///
  /// In en, this message translates to:
  /// **'Enter a {field}.'**
  String rigErrorMissing(String field);

  /// A manual-spec value outside the plausible range for a van. Units are always mm or kg — spec-sheet figures, never converted.
  ///
  /// In en, this message translates to:
  /// **'{field} should be between {min} and {max} {unit}.'**
  String rigErrorRange(String field, int min, int max, String unit);

  /// No description provided for @rigErrorPayload.
  ///
  /// In en, this message translates to:
  /// **'GVWR must be more than kerb weight — otherwise the payload is zero or negative.'**
  String get rigErrorPayload;

  /// No description provided for @rigFieldNameWheelbase.
  ///
  /// In en, this message translates to:
  /// **'wheelbase'**
  String get rigFieldNameWheelbase;

  /// No description provided for @rigFieldNameRoof.
  ///
  /// In en, this message translates to:
  /// **'roof height'**
  String get rigFieldNameRoof;

  /// No description provided for @rigFieldNameKerb.
  ///
  /// In en, this message translates to:
  /// **'kerb weight'**
  String get rigFieldNameKerb;

  /// No description provided for @rigFieldNameGvwr.
  ///
  /// In en, this message translates to:
  /// **'GVWR'**
  String get rigFieldNameGvwr;

  /// No description provided for @systemsTitle.
  ///
  /// In en, this message translates to:
  /// **'Your systems'**
  String get systemsTitle;

  /// No description provided for @systemsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Defaults are typical for a {rig} build. Adjust to yours.'**
  String systemsSubtitle(String rig);

  /// No description provided for @systemsContinueHint.
  ///
  /// In en, this message translates to:
  /// **'Goes to who is aboard'**
  String get systemsContinueHint;

  /// No description provided for @systemsUnitsLabel.
  ///
  /// In en, this message translates to:
  /// **'{units} units'**
  String systemsUnitsLabel(String units);

  /// No description provided for @systemsWeightTitle.
  ///
  /// In en, this message translates to:
  /// **'Weight, everything full'**
  String get systemsWeightTitle;

  /// No description provided for @systemsWeightValue.
  ///
  /// In en, this message translates to:
  /// **'{total} of {limit}'**
  String systemsWeightValue(String total, String limit);

  /// No description provided for @systemsWeightNote.
  ///
  /// In en, this message translates to:
  /// **'Estimated from your figures plus a typical conversion. Nothing here stops you building it.'**
  String get systemsWeightNote;

  /// No description provided for @systemsFreshWater.
  ///
  /// In en, this message translates to:
  /// **'Fresh water'**
  String get systemsFreshWater;

  /// No description provided for @systemsFreshWaterSemantic.
  ///
  /// In en, this message translates to:
  /// **'Fresh water capacity'**
  String get systemsFreshWaterSemantic;

  /// No description provided for @systemsGreyTank.
  ///
  /// In en, this message translates to:
  /// **'Grey tank'**
  String get systemsGreyTank;

  /// No description provided for @systemsGreyTankSemantic.
  ///
  /// In en, this message translates to:
  /// **'Grey tank capacity'**
  String get systemsGreyTankSemantic;

  /// No description provided for @systemsGreyCassette.
  ///
  /// In en, this message translates to:
  /// **'Cassette'**
  String get systemsGreyCassette;

  /// No description provided for @systemsGreyBlack.
  ///
  /// In en, this message translates to:
  /// **'Black tank'**
  String get systemsGreyBlack;

  /// No description provided for @systemsGreyNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get systemsGreyNone;

  /// No description provided for @systemsBattery.
  ///
  /// In en, this message translates to:
  /// **'Leisure battery'**
  String get systemsBattery;

  /// No description provided for @systemsBatterySemantic.
  ///
  /// In en, this message translates to:
  /// **'Leisure battery capacity'**
  String get systemsBatterySemantic;

  /// No description provided for @systemsBatteryAh.
  ///
  /// In en, this message translates to:
  /// **'{ah} Ah'**
  String systemsBatteryAh(String ah);

  /// No description provided for @systemsBatteryAmpHours.
  ///
  /// In en, this message translates to:
  /// **'{ah} amp hours'**
  String systemsBatteryAmpHours(String ah);

  /// No description provided for @systemsChemLifepo4.
  ///
  /// In en, this message translates to:
  /// **'LiFePO₄'**
  String get systemsChemLifepo4;

  /// No description provided for @systemsChemAgm.
  ///
  /// In en, this message translates to:
  /// **'AGM'**
  String get systemsChemAgm;

  /// No description provided for @systemsChemLead.
  ///
  /// In en, this message translates to:
  /// **'Lead-acid'**
  String get systemsChemLead;

  /// No description provided for @systemsChemNoteLifepo4.
  ///
  /// In en, this message translates to:
  /// **'LiFePO₄ gives you ~90% of that — {usable} Ah usable.'**
  String systemsChemNoteLifepo4(String usable);

  /// No description provided for @systemsChemNoteAgm.
  ///
  /// In en, this message translates to:
  /// **'AGM gives you ~50% of that — {usable} Ah usable.'**
  String systemsChemNoteAgm(String usable);

  /// No description provided for @systemsChemNoteLead.
  ///
  /// In en, this message translates to:
  /// **'Lead-acid gives you ~50%, and hates deep cycles.'**
  String get systemsChemNoteLead;

  /// No description provided for @systemsSolar.
  ///
  /// In en, this message translates to:
  /// **'Solar array'**
  String get systemsSolar;

  /// No description provided for @systemsSolarSemantic.
  ///
  /// In en, this message translates to:
  /// **'Solar array size'**
  String get systemsSolarSemantic;

  /// No description provided for @systemsSolarW.
  ///
  /// In en, this message translates to:
  /// **'{watts} W'**
  String systemsSolarW(String watts);

  /// No description provided for @systemsSolarWatts.
  ///
  /// In en, this message translates to:
  /// **'{watts} watts'**
  String systemsSolarWatts(String watts);

  /// No description provided for @systemsBottleCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 bottle} other{{count} bottles}}'**
  String systemsBottleCount(int count);

  /// Caption above the diesel/propane picker inside the propane card. It sits there rather than in a card of its own because in cold weather the heater *is* most of the propane rate — the question is about how fast the bottles empty, not about the heater.
  ///
  /// In en, this message translates to:
  /// **'Heater fuel'**
  String get systemsHeaterLabel;

  /// No description provided for @systemsHeaterDiesel.
  ///
  /// In en, this message translates to:
  /// **'Diesel'**
  String get systemsHeaterDiesel;

  /// No description provided for @systemsHeaterPropane.
  ///
  /// In en, this message translates to:
  /// **'Propane'**
  String get systemsHeaterPropane;

  /// States what changes and what does not, so the answer does not read as a discount on everything. The fan term stays in the power budget either way; only the propane burn moves.
  ///
  /// In en, this message translates to:
  /// **'A diesel heater still draws power for its fan — it just never touches your bottles.'**
  String get systemsHeaterNote;

  /// Shown once, after the first logged entry. The widget is the strongest retention surface the app has and nothing anywhere told users it existed.
  ///
  /// In en, this message translates to:
  /// **'YOUR NUMBER, OUTSIDE THE APP'**
  String get widgetPromptEyebrow;

  /// No description provided for @widgetPromptTitle.
  ///
  /// In en, this message translates to:
  /// **'Put it on your home screen.'**
  String get widgetPromptTitle;

  /// No description provided for @widgetPromptIos.
  ///
  /// In en, this message translates to:
  /// **'Touch and hold your Home Screen, tap Edit, then Add Widget — and search for Vantera.'**
  String get widgetPromptIos;

  /// Instructions rather than a button on both platforms. iOS has no API to add a widget for the user at all; Android has one, but a half-supported one-tap path is worse than the same sentence on both.
  ///
  /// In en, this message translates to:
  /// **'Touch and hold your home screen, tap Widgets, then find Vantera.'**
  String get widgetPromptAndroid;

  /// No description provided for @widgetPromptDismiss.
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get widgetPromptDismiss;

  /// Card shown while exactly one entry has been logged. The number it names is the seven-day plan's first day, not the hero — the hero runs from full capacity by design, so logging your levels does not move it.
  ///
  /// In en, this message translates to:
  /// **'YOUR REAL LEVELS'**
  String get payoffEyebrow;

  /// No description provided for @payoffChange.
  ///
  /// In en, this message translates to:
  /// **'{from} → {to}'**
  String payoffChange(String from, String to);

  /// Says what changed and what is still assumed, in that order. The number usually goes *down* here, and that is the point — it is the app telling you that you have less than the estimate implied, which is the whole reason to log.
  ///
  /// In en, this message translates to:
  /// **'That is today\'s plan on the levels you just logged, instead of on full tanks. The rest are still assumed full until you log them.'**
  String get payoffBody;

  /// No description provided for @heroDeltaYesterday.
  ///
  /// In en, this message translates to:
  /// **'SINCE YESTERDAY'**
  String get heroDeltaYesterday;

  /// No description provided for @heroDeltaDaysAgo.
  ///
  /// In en, this message translates to:
  /// **'SINCE {days} DAYS AGO'**
  String heroDeltaDaysAgo(int days);

  /// No description provided for @heroDeltaGain.
  ///
  /// In en, this message translates to:
  /// **'+{hours}'**
  String heroDeltaGain(String hours);

  /// No description provided for @heroDeltaLoss.
  ///
  /// In en, this message translates to:
  /// **'−{hours}'**
  String heroDeltaLoss(String hours);

  /// Deliberately does not name a cause. Several inputs can move the number overnight — the forecast, an edit to the build, a sub-threshold change in the learned rate — and the app does not store enough to tell them apart. Naming the binding constraint is a fact; blaming the weather would be a guess.
  ///
  /// In en, this message translates to:
  /// **'{resource} is what decides it today.'**
  String heroDeltaBody(String resource);

  /// No description provided for @heroDeltaHint.
  ///
  /// In en, this message translates to:
  /// **'Opens your seven-day plan'**
  String get heroDeltaHint;

  /// No description provided for @crewTitle.
  ///
  /// In en, this message translates to:
  /// **'Who\'s aboard?'**
  String get crewTitle;

  /// No description provided for @crewSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Water and power scale with people.'**
  String get crewSubtitle;

  /// No description provided for @crewSolo.
  ///
  /// In en, this message translates to:
  /// **'Just me'**
  String get crewSolo;

  /// No description provided for @crewDuo.
  ///
  /// In en, this message translates to:
  /// **'Two of us'**
  String get crewDuo;

  /// No description provided for @crewKids.
  ///
  /// In en, this message translates to:
  /// **'Two + kids'**
  String get crewKids;

  /// No description provided for @crewDog.
  ///
  /// In en, this message translates to:
  /// **'+ dog'**
  String get crewDog;

  /// No description provided for @crewDogLabel.
  ///
  /// In en, this message translates to:
  /// **'Travelling with a dog'**
  String get crewDogLabel;

  /// No description provided for @crewContinueHint.
  ///
  /// In en, this message translates to:
  /// **'Goes to your answers, to check over'**
  String get crewContinueHint;

  /// No description provided for @summaryTitle.
  ///
  /// In en, this message translates to:
  /// **'Check this over.'**
  String get summaryTitle;

  /// No description provided for @summarySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Tap anything to change it. The number is only as good as this.'**
  String get summarySubtitle;

  /// No description provided for @summaryVan.
  ///
  /// In en, this message translates to:
  /// **'Van'**
  String get summaryVan;

  /// No description provided for @summaryNotChosen.
  ///
  /// In en, this message translates to:
  /// **'Not chosen'**
  String get summaryNotChosen;

  /// No description provided for @summaryGreyValue.
  ///
  /// In en, this message translates to:
  /// **'{size} · {type}'**
  String summaryGreyValue(String size, String type);

  /// No description provided for @summaryBattery.
  ///
  /// In en, this message translates to:
  /// **'Battery'**
  String get summaryBattery;

  /// No description provided for @summaryBatteryValue.
  ///
  /// In en, this message translates to:
  /// **'{ah} Ah · {chem}'**
  String summaryBatteryValue(String ah, String chem);

  /// No description provided for @summarySolar.
  ///
  /// In en, this message translates to:
  /// **'Solar'**
  String get summarySolar;

  /// No description provided for @summaryPropaneValue.
  ///
  /// In en, this message translates to:
  /// **'{bottles} × {size}'**
  String summaryPropaneValue(String bottles, String size);

  /// No description provided for @summaryCrew.
  ///
  /// In en, this message translates to:
  /// **'Crew'**
  String get summaryCrew;

  /// No description provided for @summaryWeightNote.
  ///
  /// In en, this message translates to:
  /// **'Weight doesn’t change your days off-grid — it changes whether you’re legal.'**
  String get summaryWeightNote;

  /// No description provided for @summaryRowSemantic.
  ///
  /// In en, this message translates to:
  /// **'{label}: {value}'**
  String summaryRowSemantic(String label, String value);

  /// No description provided for @summaryRowSemanticDetail.
  ///
  /// In en, this message translates to:
  /// **'{label}: {value}, {detail}'**
  String summaryRowSemanticDetail(String label, String value, String detail);

  /// No description provided for @summaryEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get summaryEdit;

  /// No description provided for @summaryGuessEyebrow.
  ///
  /// In en, this message translates to:
  /// **'BEFORE WE TELL YOU'**
  String get summaryGuessEyebrow;

  /// No description provided for @summaryGuessQuestion.
  ///
  /// In en, this message translates to:
  /// **'How many days do you think you\'d last?'**
  String get summaryGuessQuestion;

  /// No description provided for @summaryGuessNote.
  ///
  /// In en, this message translates to:
  /// **'No wrong answer — we just want your instinct first.'**
  String get summaryGuessNote;

  /// No description provided for @summaryGuessTwoDays.
  ///
  /// In en, this message translates to:
  /// **'2 days'**
  String get summaryGuessTwoDays;

  /// No description provided for @summaryGuessFourDays.
  ///
  /// In en, this message translates to:
  /// **'4 days'**
  String get summaryGuessFourDays;

  /// No description provided for @summaryGuessWeek.
  ///
  /// In en, this message translates to:
  /// **'a week'**
  String get summaryGuessWeek;

  /// No description provided for @summaryGuessWeekOrMore.
  ///
  /// In en, this message translates to:
  /// **'a week or more'**
  String get summaryGuessWeekOrMore;

  /// No description provided for @summaryGuessWeekLabel.
  ///
  /// In en, this message translates to:
  /// **'A week'**
  String get summaryGuessWeekLabel;

  /// No description provided for @summaryGuessLongerLabel.
  ///
  /// In en, this message translates to:
  /// **'Longer'**
  String get summaryGuessLongerLabel;

  /// No description provided for @summaryCtaDisabled.
  ///
  /// In en, this message translates to:
  /// **'Pick a guess above'**
  String get summaryCtaDisabled;

  /// No description provided for @summaryCta.
  ///
  /// In en, this message translates to:
  /// **'Show me the number'**
  String get summaryCta;

  /// Toast when finishing onboarding could not write the profile. Nothing is lost; the button works again.
  ///
  /// In en, this message translates to:
  /// **'That did not save. Try again.'**
  String get summaryCompleteFailed;

  /// No description provided for @locationBackTooltip.
  ///
  /// In en, this message translates to:
  /// **'Back to your number'**
  String get locationBackTooltip;

  /// No description provided for @locationPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Nothing is uploaded. Your position never leaves the phone.'**
  String get locationPrivacy;

  /// No description provided for @locationOpenDeviceSettings.
  ///
  /// In en, this message translates to:
  /// **'Open device settings'**
  String get locationOpenDeviceSettings;

  /// No description provided for @locationOpenAppSettings.
  ///
  /// In en, this message translates to:
  /// **'Open app settings'**
  String get locationOpenAppSettings;

  /// No description provided for @locationFinding.
  ///
  /// In en, this message translates to:
  /// **'Finding you…'**
  String get locationFinding;

  /// No description provided for @locationAllow.
  ///
  /// In en, this message translates to:
  /// **'Allow location'**
  String get locationAllow;

  /// No description provided for @locationTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get locationTryAgain;

  /// No description provided for @locationNotNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get locationNotNow;

  /// No description provided for @locationContinueWithout.
  ///
  /// In en, this message translates to:
  /// **'Continue without it'**
  String get locationContinueWithout;

  /// No description provided for @locationAskTitle.
  ///
  /// In en, this message translates to:
  /// **'We need your location for one thing: sunlight.'**
  String get locationAskTitle;

  /// No description provided for @locationAskBody.
  ///
  /// In en, this message translates to:
  /// **'Solar yield changes enormously by latitude and season. Without it we\'d be guessing at your power.'**
  String get locationAskBody;

  /// No description provided for @locationGrantedTitle.
  ///
  /// In en, this message translates to:
  /// **'Got it.'**
  String get locationGrantedTitle;

  /// No description provided for @locationGrantedBody.
  ///
  /// In en, this message translates to:
  /// **'Your solar figures now use the sun where you actually are.'**
  String get locationGrantedBody;

  /// No description provided for @locationApproximateDetail.
  ///
  /// In en, this message translates to:
  /// **'Your phone gave us an approximate position, which is all a solar model needs — latitude to the nearest few kilometres is far finer than the forecast itself.'**
  String get locationApproximateDetail;

  /// No description provided for @locationDeniedTitle.
  ///
  /// In en, this message translates to:
  /// **'No problem — everything still works.'**
  String get locationDeniedTitle;

  /// No description provided for @locationDeniedBody.
  ///
  /// In en, this message translates to:
  /// **'Solar falls back to a typical shoulder-season day, which is roughly right most of the year and conservative in winter.'**
  String get locationDeniedBody;

  /// No description provided for @locationDeniedDetail.
  ///
  /// In en, this message translates to:
  /// **'You can turn location on later from settings, and the number will sharpen the moment you do.'**
  String get locationDeniedDetail;

  /// No description provided for @locationBlockedTitle.
  ///
  /// In en, this message translates to:
  /// **'Location is blocked for this app.'**
  String get locationBlockedTitle;

  /// No description provided for @locationBlockedBody.
  ///
  /// In en, this message translates to:
  /// **'Your phone will not show the permission dialog again — it has to be changed in Settings.'**
  String get locationBlockedBody;

  /// No description provided for @locationBlockedDetail.
  ///
  /// In en, this message translates to:
  /// **'Carry on without it if you would rather. Solar falls back to a typical shoulder-season day and everything else is unaffected.'**
  String get locationBlockedDetail;

  /// No description provided for @locationServiceOffTitle.
  ///
  /// In en, this message translates to:
  /// **'Location services are off.'**
  String get locationServiceOffTitle;

  /// No description provided for @locationServiceOffBody.
  ///
  /// In en, this message translates to:
  /// **'That is a device-wide switch, not an app permission — no app can see where you are until it is back on.'**
  String get locationServiceOffBody;

  /// No description provided for @locationServiceOffDetail.
  ///
  /// In en, this message translates to:
  /// **'Carry on without it if you would rather. Solar falls back to a typical shoulder-season day.'**
  String get locationServiceOffDetail;

  /// No description provided for @locationNoFixTitle.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t get a fix.'**
  String get locationNoFixTitle;

  /// No description provided for @locationNoFixBody.
  ///
  /// In en, this message translates to:
  /// **'Permission is granted, but your phone has no position right now — usually indoors, underground, or a cold start.'**
  String get locationNoFixBody;

  /// No description provided for @locationNoFixDetail.
  ///
  /// In en, this message translates to:
  /// **'Try again, or carry on: we will pick it up the next time you open the app somewhere with a view of the sky.'**
  String get locationNoFixDetail;

  /// Primary button to the paywall. Shared by the explain and tune screens. It fires before the store has been asked about eligibility, so a user who has already spent their trial — or a build whose products carry no introductory offer — reads an offer the till then refuses. That is a deliberate trade for the tap-through; the paywall itself never claims a trial the store has not confirmed. Walk it back to 'Keep this number live' if it ever needs to be honest at this distance.
  ///
  /// In en, this message translates to:
  /// **'Start my free trial'**
  String get keepMyNumberLive;

  /// No description provided for @explainTitle.
  ///
  /// In en, this message translates to:
  /// **'The arithmetic'**
  String get explainTitle;

  /// No description provided for @explainSubtitle.
  ///
  /// In en, this message translates to:
  /// **'We show our work. You\'d check it anyway.'**
  String get explainSubtitle;

  /// Both numbers come from the P5 backtest. Do not round them in our favour when translating.
  ///
  /// In en, this message translates to:
  /// **'These are estimates from your setup. Log your fills and this gets specific to you — six in ten vans are inside 8% by the fifth fill, and five in six after six weeks.'**
  String get explainEstimates;

  /// No description provided for @explainWhyThisOne.
  ///
  /// In en, this message translates to:
  /// **'WHY THIS ONE'**
  String get explainWhyThisOne;

  /// The walkthrough when one resource clearly binds.
  ///
  /// In en, this message translates to:
  /// **'Each of these divides a capacity by a rate. {binding} gives the smallest answer, so it is your limit.'**
  String explainBinding(String binding);

  /// The walkthrough when two or more constraints sit inside the uncertainty band.
  ///
  /// In en, this message translates to:
  /// **'Each of these divides a capacity by a rate. {names} land within the margin of each other, so we will not pretend to know which one you hit first. Logging a few fills separates them.'**
  String explainCloseCall(String names);

  /// Appended after explainBinding when there is a runner-up. days is pre-formatted by Dart, not by ICU.
  ///
  /// In en, this message translates to:
  /// **'Next is {resource} at {duration} — {days} days of headroom you are not using.'**
  String explainHeadroom(String resource, String duration, String days);

  /// Joins the last item of a list of resource names onto the rest.
  ///
  /// In en, this message translates to:
  /// **'{items} and {last}'**
  String explainListAnd(String items, String last);

  /// What a screen reader announces for one resource card.
  ///
  /// In en, this message translates to:
  /// **'{label}, {days}, {confidence}. {cap}. {rate}'**
  String explainResourceSemantic(
    String label,
    String days,
    String confidence,
    String cap,
    String rate,
  );

  /// The uncertainty band under a bounded resource.
  ///
  /// In en, this message translates to:
  /// **'between {low} and {high}'**
  String explainBetween(String low, String high);

  /// Eyebrow above the hero number when the user never guessed.
  ///
  /// In en, this message translates to:
  /// **'YOU CAN STAY OUT'**
  String get revealYourAutonomy;

  /// Takes the eyebrow's place when the user guessed on the summary screen. Already upper-cased by the caller.
  ///
  /// In en, this message translates to:
  /// **'YOU SAID {guess}'**
  String revealYouSaid(String guess);

  /// What a screen reader announces for the reveal's hero number. Always the settled value, never a frame of the count-up.
  ///
  /// In en, this message translates to:
  /// **'You can stay out {duration}'**
  String revealHeroSemantic(String duration);

  /// No description provided for @revealGapMore.
  ///
  /// In en, this message translates to:
  /// **'That\'s {delta} more than you thought.'**
  String revealGapMore(String delta);

  /// No description provided for @revealGapLess.
  ///
  /// In en, this message translates to:
  /// **'That\'s {delta} less than you thought.'**
  String revealGapLess(String delta);

  /// No description provided for @revealGapAtLeastMore.
  ///
  /// In en, this message translates to:
  /// **'That\'s at least {delta} more than you thought.'**
  String revealGapAtLeastMore(String delta);

  /// The reveal's second beat: the single binding constraint named, plus what sits behind it once lifted. Shown only when one resource binds alone and lifting it actually moves the number. {wall} arrives sentence-cased from the bridge; {behind} is a weekday when the runner-up lands inside the real forecast, otherwise a duration.
  ///
  /// In en, this message translates to:
  /// **'{wall} is your wall. Behind it: {behind}.'**
  String revealWall(String wall, String behind);

  /// The same beat for the close-guess case: the quantity was right, so the surprise moves from how long to which resource sets it. {wall} is lowercase mid-sentence.
  ///
  /// In en, this message translates to:
  /// **'You called it — but {wall} sets that number. Behind it: {behind}.'**
  String revealWallClose(String wall, String behind);

  /// Paywall proof-panel heading for the no-discovery, close-guess case: the slot that used to render nothing now names the binding constraint. {wall} arrives sentence-cased from the bridge.
  ///
  /// In en, this message translates to:
  /// **'{wall} is the wall.'**
  String paywallWallTitle(String wall);

  /// Body of the same panel. Names the runner-up payoff ({behind}, a weekday or a duration) and points at the withheld mechanism — the per-system breakdown the subscription unlocks — without describing it.
  ///
  /// In en, this message translates to:
  /// **'Behind it: {behind}. What burns it fastest is in the full estimate.'**
  String paywallWall(String behind);

  /// Four flat variants rather than one nested ICU select: the qualifier and the direction are grammatical, and a translator needs the whole sentence.
  ///
  /// In en, this message translates to:
  /// **'That\'s at least {delta} less than you thought.'**
  String revealGapAtLeastLess(String delta);

  /// The reveal's payoff line: the hero duration said as a date, which is the form somebody repeats to the person in the passenger seat. Shown only when every forecast day up to that weekday is real — see autonomyHorizon. The horizonToday*/horizonTomorrow* siblings cover the near case, where a weekday would be absurd, and horizonBeyond covers the case past the forecast horizon, where naming a day at all would be inventing one.
  ///
  /// In en, this message translates to:
  /// **'You’re good until {weekday}.'**
  String horizonUntil(String weekday);

  /// No description provided for @horizonTodayMorning.
  ///
  /// In en, this message translates to:
  /// **'You run dry this morning.'**
  String get horizonTodayMorning;

  /// No description provided for @horizonTodayAfternoon.
  ///
  /// In en, this message translates to:
  /// **'You run dry this afternoon.'**
  String get horizonTodayAfternoon;

  /// Part of the day, never a clock time. Each resource carries an uncertainty band, so '8 PM' would claim a precision the model does not have. Eight flat keys rather than one ICU message with two nested selects, for the same reason revealGap* is four flat keys: a translator needs the whole sentence.
  ///
  /// In en, this message translates to:
  /// **'You run dry this evening.'**
  String get horizonTodayEvening;

  /// No description provided for @horizonTodayNight.
  ///
  /// In en, this message translates to:
  /// **'You run dry tonight.'**
  String get horizonTodayNight;

  /// No description provided for @horizonTomorrowMorning.
  ///
  /// In en, this message translates to:
  /// **'You run dry tomorrow morning.'**
  String get horizonTomorrowMorning;

  /// No description provided for @horizonTomorrowAfternoon.
  ///
  /// In en, this message translates to:
  /// **'You run dry tomorrow afternoon.'**
  String get horizonTomorrowAfternoon;

  /// No description provided for @horizonTomorrowEvening.
  ///
  /// In en, this message translates to:
  /// **'You run dry tomorrow evening.'**
  String get horizonTomorrowEvening;

  /// No description provided for @horizonTomorrowNight.
  ///
  /// In en, this message translates to:
  /// **'You run dry tomorrow night.'**
  String get horizonTomorrowNight;

  /// No description provided for @horizonBeyond.
  ///
  /// In en, this message translates to:
  /// **'Over a week out. We’ll narrow it as the forecast comes in.'**
  String get horizonBeyond;

  /// No description provided for @revealSharpenSolar.
  ///
  /// In en, this message translates to:
  /// **'Sharpen my solar'**
  String get revealSharpenSolar;

  /// Screen-reader label for the tap-anywhere skip while the reveal animation is running.
  ///
  /// In en, this message translates to:
  /// **'Skip to the result'**
  String get revealSkip;

  /// No description provided for @revealWhatWouldFixIt.
  ///
  /// In en, this message translates to:
  /// **'What would give me longer?'**
  String get revealWhatWouldFixIt;

  /// No description provided for @revealWhatWouldFixItHint.
  ///
  /// In en, this message translates to:
  /// **'Move your build and watch the number follow'**
  String get revealWhatWouldFixItHint;

  /// No description provided for @tuneTitle.
  ///
  /// In en, this message translates to:
  /// **'What would give you longer?'**
  String get tuneTitle;

  /// No description provided for @tuneSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Move anything. The number follows.'**
  String get tuneSubtitle;

  /// No description provided for @tuneDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'Nothing here changes your build — it is the same arithmetic run against a van you might have.'**
  String get tuneDisclaimer;

  /// No description provided for @tuneHowWeGotThis.
  ///
  /// In en, this message translates to:
  /// **'How we got this'**
  String get tuneHowWeGotThis;

  /// No description provided for @tuneFreshWater.
  ///
  /// In en, this message translates to:
  /// **'Fresh water'**
  String get tuneFreshWater;

  /// No description provided for @tuneGreyWater.
  ///
  /// In en, this message translates to:
  /// **'Grey water'**
  String get tuneGreyWater;

  /// No description provided for @tuneGreyTank.
  ///
  /// In en, this message translates to:
  /// **'Grey tank'**
  String get tuneGreyTank;

  /// No description provided for @tunePropaneBottles.
  ///
  /// In en, this message translates to:
  /// **'Propane bottles'**
  String get tunePropaneBottles;

  /// No description provided for @tuneSolar.
  ///
  /// In en, this message translates to:
  /// **'Solar'**
  String get tuneSolar;

  /// No description provided for @tuneBattery.
  ///
  /// In en, this message translates to:
  /// **'Battery'**
  String get tuneBattery;

  /// A solar array size. The unit is SI and does not change, but its placement can.
  ///
  /// In en, this message translates to:
  /// **'{value} W'**
  String tuneWatts(String value);

  /// A battery bank size.
  ///
  /// In en, this message translates to:
  /// **'{value} Ah'**
  String tuneAmpHours(String value);

  /// No description provided for @confirmedTitle.
  ///
  /// In en, this message translates to:
  /// **'You\'re in. The trial has started.'**
  String get confirmedTitle;

  /// First span of a rich-text sentence; the bold date follows it, then confirmedRemindSuffix. Keep the trailing space.
  ///
  /// In en, this message translates to:
  /// **'Your trial ends on '**
  String get confirmedTrialEndsPrefix;

  /// Closes the sentence begun by confirmedTrialEndsPrefix, after the bold end date. Must not promise a reminder: the app sends no lifecycle notifications.
  ///
  /// In en, this message translates to:
  /// **'. Cancel any time in your store\'s subscription settings.'**
  String get confirmedRemindSuffix;

  /// First span of a rich-text sentence; confirmedYour is emphasised, then confirmedNumberSuffix. Keep the trailing space.
  ///
  /// In en, this message translates to:
  /// **'One thing to do first: log your current water level. That’s what turns our estimate into '**
  String get confirmedLogFirstPrefix;

  /// The emphasised word in the middle of confirmedLogFirstPrefix … confirmedNumberSuffix.
  ///
  /// In en, this message translates to:
  /// **'your'**
  String get confirmedYour;

  /// Closes the sentence begun by confirmedLogFirstPrefix. Keep the leading space.
  ///
  /// In en, this message translates to:
  /// **' number.'**
  String get confirmedNumberSuffix;

  /// No description provided for @confirmedLogMyLevels.
  ///
  /// In en, this message translates to:
  /// **'Log my levels'**
  String get confirmedLogMyLevels;

  /// No description provided for @confirmedLater.
  ///
  /// In en, this message translates to:
  /// **'I\'ll do it later'**
  String get confirmedLater;

  /// No description provided for @logActionFillWater.
  ///
  /// In en, this message translates to:
  /// **'Filled fresh water'**
  String get logActionFillWater;

  /// No description provided for @logActionDumpGrey.
  ///
  /// In en, this message translates to:
  /// **'Dumped grey'**
  String get logActionDumpGrey;

  /// No description provided for @logActionFillPropane.
  ///
  /// In en, this message translates to:
  /// **'Topped up propane'**
  String get logActionFillPropane;

  /// No description provided for @logActionShorePower.
  ///
  /// In en, this message translates to:
  /// **'On shore power'**
  String get logActionShorePower;

  /// No description provided for @logConfirmFillWater.
  ///
  /// In en, this message translates to:
  /// **'Fresh water logged.'**
  String get logConfirmFillWater;

  /// No description provided for @logConfirmDumpGrey.
  ///
  /// In en, this message translates to:
  /// **'Grey dump logged.'**
  String get logConfirmDumpGrey;

  /// No description provided for @logConfirmFillPropane.
  ///
  /// In en, this message translates to:
  /// **'Propane logged.'**
  String get logConfirmFillPropane;

  /// No description provided for @logConfirmShorePower.
  ///
  /// In en, this message translates to:
  /// **'Shore power logged.'**
  String get logConfirmShorePower;

  /// No description provided for @logFullHintWater.
  ///
  /// In en, this message translates to:
  /// **'filled to the top'**
  String get logFullHintWater;

  /// No description provided for @logFullHintGrey.
  ///
  /// In en, this message translates to:
  /// **'emptied completely'**
  String get logFullHintGrey;

  /// No description provided for @logFullHintPropane.
  ///
  /// In en, this message translates to:
  /// **'bottles full'**
  String get logFullHintPropane;

  /// No description provided for @logFullHintPower.
  ///
  /// In en, this message translates to:
  /// **'battery back to full'**
  String get logFullHintPower;

  /// No description provided for @logModeFilledUp.
  ///
  /// In en, this message translates to:
  /// **'Filled up'**
  String get logModeFilledUp;

  /// No description provided for @logModeEmptied.
  ///
  /// In en, this message translates to:
  /// **'Emptied'**
  String get logModeEmptied;

  /// No description provided for @logModeAdded.
  ///
  /// In en, this message translates to:
  /// **'Added'**
  String get logModeAdded;

  /// No description provided for @logModeDumped.
  ///
  /// In en, this message translates to:
  /// **'Dumped'**
  String get logModeDumped;

  /// No description provided for @logModeTankReads.
  ///
  /// In en, this message translates to:
  /// **'Tank reads'**
  String get logModeTankReads;

  /// No description provided for @logIt.
  ///
  /// In en, this message translates to:
  /// **'Log it'**
  String get logIt;

  /// No description provided for @logStepLess.
  ///
  /// In en, this message translates to:
  /// **'Less'**
  String get logStepLess;

  /// No description provided for @logStepMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get logStepMore;

  /// Title of the small dialog that lets a number off a pump be typed instead of stepped to.
  ///
  /// In en, this message translates to:
  /// **'Exact amount'**
  String get logExactTitle;

  /// Hint on the tappable amount readout that opens the exact-amount dialog.
  ///
  /// In en, this message translates to:
  /// **'Enter an exact amount'**
  String get logExactHint;

  /// Validation message under the exact-amount field, shown when what was typed is not a number or is outside what the control beside it can reach. Both bounds are already formatted with their unit.
  ///
  /// In en, this message translates to:
  /// **'Enter a number between {min} and {max}'**
  String logExactRange(String min, String max);

  /// Screen reader label for the tank-level slider on the log sheet.
  ///
  /// In en, this message translates to:
  /// **'{action} level'**
  String logLevelSemantic(String action);

  /// Screen reader value for the tank-level slider. Spelled out, because a screen reader reads '%' as 'percent sign'.
  ///
  /// In en, this message translates to:
  /// **'{percent} percent'**
  String logPercentSemantic(int percent);

  /// Live-region label announcing the stepper's current amount.
  ///
  /// In en, this message translates to:
  /// **'{action}, {amount}'**
  String logAmountSemantic(String action, String amount);

  /// No description provided for @modelShiftEyebrow.
  ///
  /// In en, this message translates to:
  /// **'MODEL MATURED'**
  String get modelShiftEyebrow;

  /// First span of the D4 card sentence. Ends in a space: the next span is the emphasised rate.
  ///
  /// In en, this message translates to:
  /// **'Your actual {noun} is '**
  String modelShiftLead(String noun);

  /// No description provided for @modelShiftRate.
  ///
  /// In en, this message translates to:
  /// **'{rate}/day'**
  String modelShiftRate(String rate);

  /// Middle span of the D4 card sentence, between the two emphasised figures.
  ///
  /// In en, this message translates to:
  /// **', not the {prior} we assumed. Your number '**
  String modelShiftMiddle(String prior);

  /// No description provided for @modelShiftGain.
  ///
  /// In en, this message translates to:
  /// **'just got {days} days {direction}'**
  String modelShiftGain(String days, String direction);

  /// No description provided for @modelShiftLonger.
  ///
  /// In en, this message translates to:
  /// **'longer'**
  String get modelShiftLonger;

  /// No description provided for @modelShiftShorter.
  ///
  /// In en, this message translates to:
  /// **'shorter'**
  String get modelShiftShorter;

  /// No description provided for @modelShiftBody.
  ///
  /// In en, this message translates to:
  /// **'We’ve got enough data. Switching from estimates to your actual consumption.'**
  String get modelShiftBody;

  /// No description provided for @modelShiftNounWater.
  ///
  /// In en, this message translates to:
  /// **'water use'**
  String get modelShiftNounWater;

  /// No description provided for @modelShiftNounGrey.
  ///
  /// In en, this message translates to:
  /// **'grey water production'**
  String get modelShiftNounGrey;

  /// No description provided for @modelShiftNounPower.
  ///
  /// In en, this message translates to:
  /// **'power draw'**
  String get modelShiftNounPower;

  /// No description provided for @modelShiftNounPropane.
  ///
  /// In en, this message translates to:
  /// **'propane use'**
  String get modelShiftNounPropane;

  /// No description provided for @analyticsTitle.
  ///
  /// In en, this message translates to:
  /// **'Help improve the app'**
  String get analyticsTitle;

  /// No description provided for @analyticsBody.
  ///
  /// In en, this message translates to:
  /// **'Off by default. Turning it on sends which screens you reached and roughly how far your setup gets you, in bands rather than exact figures. Never your position, never your logs, never anything that identifies you or your van. You can turn it off again at any time.'**
  String get analyticsBody;

  /// No description provided for @buildTitle.
  ///
  /// In en, this message translates to:
  /// **'Your build'**
  String get buildTitle;

  /// No description provided for @buildSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Move anything. The number follows.'**
  String get buildSubtitle;

  /// No description provided for @buildFreshWater.
  ///
  /// In en, this message translates to:
  /// **'Fresh water'**
  String get buildFreshWater;

  /// No description provided for @buildGreyWater.
  ///
  /// In en, this message translates to:
  /// **'Grey water'**
  String get buildGreyWater;

  /// No description provided for @buildBattery.
  ///
  /// In en, this message translates to:
  /// **'Battery'**
  String get buildBattery;

  /// No description provided for @buildSolar.
  ///
  /// In en, this message translates to:
  /// **'Solar'**
  String get buildSolar;

  /// Battery capacity readout beside the what-if slider.
  ///
  /// In en, this message translates to:
  /// **'{value} Ah'**
  String buildAmpHours(String value);

  /// Solar array readout beside the what-if slider.
  ///
  /// In en, this message translates to:
  /// **'{value} W'**
  String buildWatts(String value);

  /// No description provided for @buildCrew.
  ///
  /// In en, this message translates to:
  /// **'Crew'**
  String get buildCrew;

  /// No description provided for @buildCrewSolo.
  ///
  /// In en, this message translates to:
  /// **'Solo'**
  String get buildCrewSolo;

  /// No description provided for @buildCrewTwo.
  ///
  /// In en, this message translates to:
  /// **'Two'**
  String get buildCrewTwo;

  /// No description provided for @buildCrewTwoKids.
  ///
  /// In en, this message translates to:
  /// **'Two + kids'**
  String get buildCrewTwoKids;

  /// No description provided for @buildSave.
  ///
  /// In en, this message translates to:
  /// **'Save to my build'**
  String get buildSave;

  /// No description provided for @buildSaved.
  ///
  /// In en, this message translates to:
  /// **'Build saved.'**
  String get buildSaved;

  /// No description provided for @buildSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save your build. Your changes are still here.'**
  String get buildSaveFailed;

  /// No description provided for @buildDiscard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get buildDiscard;

  /// No description provided for @buildDiscardTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard changes?'**
  String get buildDiscardTitle;

  /// No description provided for @buildDiscardBody.
  ///
  /// In en, this message translates to:
  /// **'Your edited setup hasn\'t been saved. Discard it and go back to your saved build?'**
  String get buildDiscardBody;

  /// No description provided for @buildShare.
  ///
  /// In en, this message translates to:
  /// **'Share my setup'**
  String get buildShare;

  /// The share text before there is a model — no number, no claim.
  ///
  /// In en, this message translates to:
  /// **'Working out how long my van lasts off-grid.'**
  String get shareEmpty;

  /// One segment of the shared setup line, e.g. '100 L fresh'.
  ///
  /// In en, this message translates to:
  /// **'{amount} fresh'**
  String shareFresh(String amount);

  /// No description provided for @shareGrey.
  ///
  /// In en, this message translates to:
  /// **'{amount} grey'**
  String shareGrey(String amount);

  /// No description provided for @shareSolar.
  ///
  /// In en, this message translates to:
  /// **'{watts} W solar'**
  String shareSolar(String watts);

  /// No description provided for @buildOfflineMaps.
  ///
  /// In en, this message translates to:
  /// **'Offline maps & storage'**
  String get buildOfflineMaps;

  /// No description provided for @buildSubscription.
  ///
  /// In en, this message translates to:
  /// **'Subscription'**
  String get buildSubscription;

  /// No description provided for @buildDiagnostics.
  ///
  /// In en, this message translates to:
  /// **'Diagnostics'**
  String get buildDiagnostics;

  /// No description provided for @notifyHeading.
  ///
  /// In en, this message translates to:
  /// **'NOTIFICATIONS'**
  String get notifyHeading;

  /// No description provided for @notifyVanLabel.
  ///
  /// In en, this message translates to:
  /// **'Your van'**
  String get notifyVanLabel;

  /// No description provided for @notifyVanDetail.
  ///
  /// In en, this message translates to:
  /// **'Tanks, power and the forecast — only when something is about to change what you can do. Worked out on this phone, so they arrive with no signal.'**
  String get notifyVanDetail;

  /// No description provided for @notifySilent.
  ///
  /// In en, this message translates to:
  /// **'Off. We will not notify you about anything.'**
  String get notifySilent;

  /// The quiet-hours and weekly-cap promise. The hours are already zero-padded by the caller.
  ///
  /// In en, this message translates to:
  /// **'Nothing is ever sent between {from}:00 and {until}:00, and never more than {cap} in a week. Turn both off and we say nothing at all.'**
  String notifyQuietHours(String from, String until, int cap);

  /// No description provided for @notifyOngoingLabel.
  ///
  /// In en, this message translates to:
  /// **'Keep the number in the shade'**
  String get notifyOngoingLabel;

  /// No description provided for @notifyOngoingDetail.
  ///
  /// In en, this message translates to:
  /// **'A silent, permanent notification showing how long you have left. It never makes a sound and never counts toward the weekly cap.'**
  String get notifyOngoingDetail;

  /// No description provided for @notifyObserveLabel.
  ///
  /// In en, this message translates to:
  /// **'Let the app notice where I am'**
  String get notifyObserveLabel;

  /// No description provided for @notifyObserveDetail.
  ///
  /// In en, this message translates to:
  /// **'One position fix each time you open the app, used to work out which days you drove. Nothing is sent anywhere.'**
  String get notifyObserveDetail;

  /// The honest state under the switches once the OS has declined or been revoked: Android drops every notification silently, so a switch that cannot work says so rather than pretending.
  ///
  /// In en, this message translates to:
  /// **'Notifications are turned off for Vantera.'**
  String get notifyOffWhat;

  /// The still-known half of the same state, per InlineErrorCard's rule that an error states what keeps working.
  ///
  /// In en, this message translates to:
  /// **'Nothing will arrive until you turn them back on — everything else in the app is unaffected.'**
  String get notifyOffKnown;

  /// Button on the same state line. Opens this app's notification settings (Android) or its settings page (iOS), via the plugin's own cross-platform API.
  ///
  /// In en, this message translates to:
  /// **'Open notification settings'**
  String get notifyOpenSettings;

  /// No description provided for @whatIfWouldBe.
  ///
  /// In en, this message translates to:
  /// **'WOULD BE'**
  String get whatIfWouldBe;

  /// Shown when a slider has been moved and the total did not change, which is the model's whole thesis landing: only the binding resource can move the number. Without this the screen reads as a broken slider.
  ///
  /// In en, this message translates to:
  /// **'Doesn’t move it — {resource} still runs out first.'**
  String whatIfNoChange(String resource);

  /// Under the what-if number: which resource runs out first, and how long it lasts.
  ///
  /// In en, this message translates to:
  /// **'{resource} is the limit · {days}'**
  String whatIfLimit(String resource, String days);

  /// No description provided for @factCost.
  ///
  /// In en, this message translates to:
  /// **'Cost'**
  String get factCost;

  /// No description provided for @factAccess.
  ///
  /// In en, this message translates to:
  /// **'Access'**
  String get factAccess;

  /// No description provided for @factFitting.
  ///
  /// In en, this message translates to:
  /// **'Fitting'**
  String get factFitting;

  /// No description provided for @factWaterPressure.
  ///
  /// In en, this message translates to:
  /// **'Water pressure'**
  String get factWaterPressure;

  /// No description provided for @factOperator.
  ///
  /// In en, this message translates to:
  /// **'Operator'**
  String get factOperator;

  /// No description provided for @factHeightBarrier.
  ///
  /// In en, this message translates to:
  /// **'Height barrier'**
  String get factHeightBarrier;

  /// No description provided for @factNotKnown.
  ///
  /// In en, this message translates to:
  /// **'Not known'**
  String get factNotKnown;

  /// No description provided for @disagreementTitle.
  ///
  /// In en, this message translates to:
  /// **'Reports disagree'**
  String get disagreementTitle;

  /// One tally in the disagreement panel, e.g. "3 × blocked".
  ///
  /// In en, this message translates to:
  /// **'{count} × {verdict}'**
  String disagreementCount(int count, String verdict);

  /// The disagreement body when no verdict leads at all — the variant with a verdict used to render '…the most recent report said .' around an empty string.
  ///
  /// In en, this message translates to:
  /// **'{counts}. Nothing here is settled.'**
  String disagreementBodyNoConsensus(String counts);

  /// Body of the disagreement panel. The counts are the joined tallies from disagreementCount.
  ///
  /// In en, this message translates to:
  /// **'{counts}. Nothing here is settled — the most recent report said {verdict}.'**
  String disagreementBody(String counts, String verdict);

  /// No description provided for @verdictWorking.
  ///
  /// In en, this message translates to:
  /// **'working'**
  String get verdictWorking;

  /// No description provided for @verdictBlocked.
  ///
  /// In en, this message translates to:
  /// **'blocked'**
  String get verdictBlocked;

  /// No description provided for @verdictClosed.
  ///
  /// In en, this message translates to:
  /// **'closed for good'**
  String get verdictClosed;

  /// No description provided for @verdictPriceChanged.
  ///
  /// In en, this message translates to:
  /// **'price changed'**
  String get verdictPriceChanged;

  /// No description provided for @verdictBarrierWrong.
  ///
  /// In en, this message translates to:
  /// **'barrier height wrong'**
  String get verdictBarrierWrong;

  /// No description provided for @verdictMoved.
  ///
  /// In en, this message translates to:
  /// **'moved'**
  String get verdictMoved;

  /// No description provided for @verdictBroken.
  ///
  /// In en, this message translates to:
  /// **'broken'**
  String get verdictBroken;

  /// No description provided for @reportSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'What is wrong?'**
  String get reportSheetTitle;

  /// No description provided for @reportSheetNoteHint.
  ///
  /// In en, this message translates to:
  /// **'Anything else? (optional)'**
  String get reportSheetNoteHint;

  /// Camera half of the attachment offer, replacing the single 'Add a photo' button that always launched the camera — a photo of the barrier is often already on the phone.
  ///
  /// In en, this message translates to:
  /// **'Take a photo'**
  String get reportSheetTakePhoto;

  /// The other half of the same offer: attach an existing photo instead of taking one.
  ///
  /// In en, this message translates to:
  /// **'Choose from library'**
  String get reportSheetChoosePhoto;

  /// Dialog heading when the camera or photo-library permission has been declined or revoked. Generic on purpose: the same dialog covers both permissions.
  ///
  /// In en, this message translates to:
  /// **'Access is turned off'**
  String get photoDeniedTitle;

  /// Body of the same dialog. States what the permission is for and repeats the privacy promise the consent line above the picker made, because a denial followed by silence reads as the app being broken.
  ///
  /// In en, this message translates to:
  /// **'Vantera needs access to attach a photo to your report. You can turn it on in your phone\'s settings for this app — photos still stay on this phone.'**
  String get photoDeniedBody;

  /// No description provided for @reportSheetPhotoAttached.
  ///
  /// In en, this message translates to:
  /// **'Photo attached · remove'**
  String get reportSheetPhotoAttached;

  /// No description provided for @reportSheetSubmit.
  ///
  /// In en, this message translates to:
  /// **'Send report'**
  String get reportSheetSubmit;

  /// No description provided for @reportSheetPhotoRejected.
  ///
  /// In en, this message translates to:
  /// **'Photo not usable: {reason}'**
  String reportSheetPhotoRejected(String reason);

  /// No description provided for @reportSheetThanks.
  ///
  /// In en, this message translates to:
  /// **'Reported — thank you'**
  String get reportSheetThanks;

  /// No description provided for @reportSheetRateLimited.
  ///
  /// In en, this message translates to:
  /// **'That is a lot of reports. Try again shortly.'**
  String get reportSheetRateLimited;

  /// No description provided for @detailOwnPhotoNote.
  ///
  /// In en, this message translates to:
  /// **'Your photo. Stored on this phone, not shared.'**
  String get detailOwnPhotoNote;

  /// No description provided for @detailPhotoMissing.
  ///
  /// In en, this message translates to:
  /// **'Your photo for this stop is no longer on this phone. Take a new one below to attach it again.'**
  String get detailPhotoMissing;

  /// No description provided for @directions.
  ///
  /// In en, this message translates to:
  /// **'Directions'**
  String get directions;

  /// No description provided for @details.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get details;

  /// No description provided for @detailConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get detailConfirm;

  /// No description provided for @detailConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Confirmed'**
  String get detailConfirmed;

  /// No description provided for @detailReportProblem.
  ///
  /// In en, this message translates to:
  /// **'Report a problem'**
  String get detailReportProblem;

  /// No description provided for @detailConfirmThanks.
  ///
  /// In en, this message translates to:
  /// **'Confirmed — thank you'**
  String get detailConfirmThanks;

  /// No description provided for @detailConfirmFailed.
  ///
  /// In en, this message translates to:
  /// **'That did not save. Try again.'**
  String get detailConfirmFailed;

  /// No description provided for @detailLoadFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Could not load this stop'**
  String get detailLoadFailedTitle;

  /// No description provided for @detailLoadFailedBody.
  ///
  /// In en, this message translates to:
  /// **'The read failed — the stop may still be on this phone. Go back and try again.'**
  String get detailLoadFailedBody;

  /// No description provided for @detailConfirmRateLimited.
  ///
  /// In en, this message translates to:
  /// **'That is a lot of confirmations. Try again shortly.'**
  String get detailConfirmRateLimited;

  /// No description provided for @noMapsApp.
  ///
  /// In en, this message translates to:
  /// **'No maps app — {coordinate}'**
  String noMapsApp(String coordinate);

  /// No description provided for @noMapsAppCopied.
  ///
  /// In en, this message translates to:
  /// **'No maps app — {coordinate} copied'**
  String noMapsAppCopied(String coordinate);

  /// No description provided for @detailAttribution.
  ///
  /// In en, this message translates to:
  /// **'Data © OpenStreetMap contributors, ODbL. Community reports are from people who stood here.'**
  String get detailAttribution;

  /// No description provided for @detailMissingTitle.
  ///
  /// In en, this message translates to:
  /// **'Stop not downloaded'**
  String get detailMissingTitle;

  /// No description provided for @detailMissingBody.
  ///
  /// In en, this message translates to:
  /// **'This stop is not in any region on this phone. Download the region it is in and it will be here, with no signal.'**
  String get detailMissingBody;

  /// No description provided for @nearestWater.
  ///
  /// In en, this message translates to:
  /// **'Nearest fresh water'**
  String get nearestWater;

  /// No description provided for @nearestGrey.
  ///
  /// In en, this message translates to:
  /// **'Nearest grey dump'**
  String get nearestGrey;

  /// No description provided for @nearestPropane.
  ///
  /// In en, this message translates to:
  /// **'Nearest propane'**
  String get nearestPropane;

  /// No description provided for @nearestHookup.
  ///
  /// In en, this message translates to:
  /// **'Nearest hook-up'**
  String get nearestHookup;

  /// No description provided for @nearestNoLocation.
  ///
  /// In en, this message translates to:
  /// **'Add your location to see stops near you'**
  String get nearestNoLocation;

  /// No description provided for @nearestNoStops.
  ///
  /// In en, this message translates to:
  /// **'No stops cached for this area yet'**
  String get nearestNoStops;

  /// No description provided for @nearestBest.
  ///
  /// In en, this message translates to:
  /// **'{name} · {minutes} min detour'**
  String nearestBest(String name, int minutes);

  /// No description provided for @listEmptyNoLocationTitle.
  ///
  /// In en, this message translates to:
  /// **'No location yet'**
  String get listEmptyNoLocationTitle;

  /// No description provided for @listEmptyNoLocationBody.
  ///
  /// In en, this message translates to:
  /// **'Stops are ranked by how far they take you off your route, so this needs to know where you are.'**
  String get listEmptyNoLocationBody;

  /// No description provided for @listEmptyNoTilesTitle.
  ///
  /// In en, this message translates to:
  /// **'No map in this build'**
  String get listEmptyNoTilesTitle;

  /// No description provided for @listEmptyNoTilesBody.
  ///
  /// In en, this message translates to:
  /// **'This build has no tile source configured, so stops can be listed but not drawn. The ranking still works.'**
  String get listEmptyNoTilesBody;

  /// No description provided for @listEmptyNoDataTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing downloaded here'**
  String get listEmptyNoDataTitle;

  /// No description provided for @listEmptyNoDataBody.
  ///
  /// In en, this message translates to:
  /// **'No stops saved for this area yet.'**
  String get listEmptyNoDataBody;

  /// No description provided for @listSemanticDetour.
  ///
  /// In en, this message translates to:
  /// **'{minutes} minute detour'**
  String listSemanticDetour(int minutes);

  /// No description provided for @listSemanticEstimated.
  ///
  /// In en, this message translates to:
  /// **'estimated'**
  String get listSemanticEstimated;

  /// No description provided for @listSemanticKilometres.
  ///
  /// In en, this message translates to:
  /// **'{km} kilometres away'**
  String listSemanticKilometres(int km);

  /// Spoken distance for a list row. The placeholder carries the value already formatted in the user's units, so the words stay unit-free.
  ///
  /// In en, this message translates to:
  /// **'{distance} away'**
  String listSemanticDistance(String distance);

  /// No description provided for @listSemanticBlocked.
  ///
  /// In en, this message translates to:
  /// **'reported blocked'**
  String get listSemanticBlocked;

  /// No description provided for @minutesShort.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String minutesShort(int minutes);

  /// No description provided for @kilometresShort.
  ///
  /// In en, this message translates to:
  /// **'{km} km'**
  String kilometresShort(int km);

  /// No description provided for @kilometresApprox.
  ///
  /// In en, this message translates to:
  /// **'~{km} km'**
  String kilometresApprox(int km);

  /// No description provided for @freshnessBlocked.
  ///
  /// In en, this message translates to:
  /// **'Reported blocked {ago}'**
  String freshnessBlocked(String ago);

  /// Total confirmations plus how recent the last one is. Deliberately not 'this week': the data is a lifetime count and a last-confirmed date, so a weekly claim was unverifiable and routinely false.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Confirmed by 1 van · {ago}} other{Confirmed by {count} vans · last {ago}}}'**
  String freshnessVans(int count, String ago);

  /// No description provided for @freshnessConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Last confirmed {ago}'**
  String freshnessConfirmed(String ago);

  /// Deliberately not pluralised: the branch that produces it only runs at 60 days and above, so the count is never 1.
  ///
  /// In en, this message translates to:
  /// **'{count} months ago'**
  String agoMonths(int count);

  /// Deliberately not pluralised: the branch that produces it only runs at 14 days and above, so the count is never 1.
  ///
  /// In en, this message translates to:
  /// **'{count} weeks ago'**
  String agoWeeks(int count);

  /// No description provided for @agoDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day ago} other{{count} days ago}}'**
  String agoDays(int count);

  /// No description provided for @agoHours.
  ///
  /// In en, this message translates to:
  /// **'{count} h ago'**
  String agoHours(int count);

  /// No description provided for @agoJustNow.
  ///
  /// In en, this message translates to:
  /// **'just now'**
  String get agoJustNow;

  /// No description provided for @cardDetour.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min detour'**
  String cardDetour(int minutes);

  /// No description provided for @cardDetourEstimated.
  ///
  /// In en, this message translates to:
  /// **'~{minutes} min detour, estimated'**
  String cardDetourEstimated(int minutes);

  /// No description provided for @chipPotableWater.
  ///
  /// In en, this message translates to:
  /// **'Potable water'**
  String get chipPotableWater;

  /// No description provided for @chipBlack.
  ///
  /// In en, this message translates to:
  /// **'Black'**
  String get chipBlack;

  /// No description provided for @chipLpg.
  ///
  /// In en, this message translates to:
  /// **'LPG'**
  String get chipLpg;

  /// No description provided for @chipShorePower.
  ///
  /// In en, this message translates to:
  /// **'Shore power'**
  String get chipShorePower;

  /// The height arrives already formatted in the user's units by Formats.height, e.g. "2.1 m" or "6′10″ (2.1 m)".
  ///
  /// In en, this message translates to:
  /// **'{height} limit'**
  String chipHeightLimit(String height);

  /// No description provided for @chipHeightUnknown.
  ///
  /// In en, this message translates to:
  /// **'Height unknown'**
  String get chipHeightUnknown;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @forecastTitle.
  ///
  /// In en, this message translates to:
  /// **'Next 7 days'**
  String get forecastTitle;

  /// No description provided for @forecastPlanEyebrow.
  ///
  /// In en, this message translates to:
  /// **'THE PLAN'**
  String get forecastPlanEyebrow;

  /// Shown when the simulation has no days to plan. Modest, not alarming: nothing is broken.
  ///
  /// In en, this message translates to:
  /// **'No plan can be drawn yet — log a level or two and come back.'**
  String get forecastEmpty;

  /// No description provided for @forecastRefreshFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t refresh the forecast. Showing the last saved plan.'**
  String get forecastRefreshFailed;

  /// No description provided for @forecastLive.
  ///
  /// In en, this message translates to:
  /// **'Live forecast.'**
  String get forecastLive;

  /// No description provided for @forecastLiveKnown.
  ///
  /// In en, this message translates to:
  /// **'Updated {age}.'**
  String forecastLiveKnown(String age);

  /// No description provided for @forecastCached.
  ///
  /// In en, this message translates to:
  /// **'Cached forecast.'**
  String get forecastCached;

  /// No description provided for @forecastCachedKnown.
  ///
  /// In en, this message translates to:
  /// **'Last updated {age} — no connection since.'**
  String forecastCachedKnown(String age);

  /// No description provided for @forecastClimatology.
  ///
  /// In en, this message translates to:
  /// **'No forecast for part of this week.'**
  String get forecastClimatology;

  /// No description provided for @forecastClimatologyKnown.
  ///
  /// In en, this message translates to:
  /// **'Using the seasonal average for where you are.'**
  String get forecastClimatologyKnown;

  /// No description provided for @today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// No description provided for @tomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get tomorrow;

  /// What a screen reader announces for one row of the seven-day plan.
  ///
  /// In en, this message translates to:
  /// **'{when}, limited by {limitedBy}, {remaining} left, {weather}'**
  String forecastDaySemantic(
    String when,
    String limitedBy,
    String remaining,
    String weather,
  );

  /// The confidence band under a day's figure. En dash, not a hyphen.
  ///
  /// In en, this message translates to:
  /// **'{low}–{high}'**
  String forecastBand(String low, String high);

  /// The stops the simulation forced on a day, already joined and capitalised.
  ///
  /// In en, this message translates to:
  /// **'{actions}.'**
  String forecastActions(String actions);

  /// No description provided for @weatherTypicalSun.
  ///
  /// In en, this message translates to:
  /// **'typical sun'**
  String get weatherTypicalSun;

  /// No description provided for @weatherSunHours.
  ///
  /// In en, this message translates to:
  /// **'{value} sun-h'**
  String weatherSunHours(String value);

  /// No description provided for @weatherCelsius.
  ///
  /// In en, this message translates to:
  /// **'{value} °C'**
  String weatherCelsius(String value);

  /// No description provided for @rungForecast.
  ///
  /// In en, this message translates to:
  /// **'forecast'**
  String get rungForecast;

  /// No description provided for @rungCached.
  ///
  /// In en, this message translates to:
  /// **'cached'**
  String get rungCached;

  /// No description provided for @rungSeasonal.
  ///
  /// In en, this message translates to:
  /// **'seasonal'**
  String get rungSeasonal;

  /// No description provided for @rungNoData.
  ///
  /// In en, this message translates to:
  /// **'no data'**
  String get rungNoData;

  /// No description provided for @spokenFreshWater.
  ///
  /// In en, this message translates to:
  /// **'fresh water'**
  String get spokenFreshWater;

  /// No description provided for @spokenGreyWater.
  ///
  /// In en, this message translates to:
  /// **'grey water'**
  String get spokenGreyWater;

  /// No description provided for @spokenPower.
  ///
  /// In en, this message translates to:
  /// **'power'**
  String get spokenPower;

  /// No description provided for @spokenPropane.
  ///
  /// In en, this message translates to:
  /// **'propane'**
  String get spokenPropane;

  /// No description provided for @spokenBattery.
  ///
  /// In en, this message translates to:
  /// **'the battery'**
  String get spokenBattery;

  /// No description provided for @whyRunsOutFirst.
  ///
  /// In en, this message translates to:
  /// **'{resource} runs out first on this day.'**
  String whyRunsOutFirst(String resource);

  /// No description provided for @whyRange.
  ///
  /// In en, this message translates to:
  /// **'Between {low} and {high} at this rate — {basis}.'**
  String whyRange(String low, String high, String basis);

  /// No description provided for @whyBasisToday.
  ///
  /// In en, this message translates to:
  /// **'today’s weather is the best known'**
  String get whyBasisToday;

  /// No description provided for @whyBasisDay.
  ///
  /// In en, this message translates to:
  /// **'day {day} of the forecast'**
  String whyBasisDay(int day);

  /// No description provided for @caveatAssumingFull.
  ///
  /// In en, this message translates to:
  /// **'Assuming full tanks — nothing logged for {resources} yet. Log a level and this plan becomes a measurement instead of an assumption.'**
  String caveatAssumingFull(String resources);

  /// Joins the last item of a list onto the comma-separated rest.
  ///
  /// In en, this message translates to:
  /// **'{items} and {last}'**
  String caveatList(String items, String last);

  /// No description provided for @diagnosticsTitle.
  ///
  /// In en, this message translates to:
  /// **'Diagnostics'**
  String get diagnosticsTitle;

  /// No description provided for @clockSkewWhat.
  ///
  /// In en, this message translates to:
  /// **'Your phone\'s clock has moved.'**
  String get clockSkewWhat;

  /// No description provided for @clockSkewKnown.
  ///
  /// In en, this message translates to:
  /// **'Some of your logs are dated {duration} in the future, so times in the app may be wrong until it catches up. Your levels and totals are unaffected.'**
  String clockSkewKnown(String duration);

  /// No description provided for @durationDays.
  ///
  /// In en, this message translates to:
  /// **'{count} days'**
  String durationDays(int count);

  /// No description provided for @durationHours.
  ///
  /// In en, this message translates to:
  /// **'{count} hours'**
  String durationHours(int count);

  /// No description provided for @diagnosticsRecentErrors.
  ///
  /// In en, this message translates to:
  /// **'RECENT ERRORS'**
  String get diagnosticsRecentErrors;

  /// No description provided for @diagnosticsNoErrors.
  ///
  /// In en, this message translates to:
  /// **'Nothing has gone wrong this session.'**
  String get diagnosticsNoErrors;

  /// No description provided for @diagnosticsBreadcrumbs.
  ///
  /// In en, this message translates to:
  /// **'BREADCRUMBS'**
  String get diagnosticsBreadcrumbs;

  /// No description provided for @diagnosticsNoBreadcrumbs.
  ///
  /// In en, this message translates to:
  /// **'Nothing recorded yet.'**
  String get diagnosticsNoBreadcrumbs;

  /// No description provided for @diagnosticsExport.
  ///
  /// In en, this message translates to:
  /// **'Export support bundle'**
  String get diagnosticsExport;

  /// No description provided for @diagnosticsExportHint.
  ///
  /// In en, this message translates to:
  /// **'Opens the share sheet with a report file. It contains no location data.'**
  String get diagnosticsExportHint;

  /// No description provided for @diagnosticsExportNoDb.
  ///
  /// In en, this message translates to:
  /// **'Nothing to export — the database could not be opened on this launch.'**
  String get diagnosticsExportNoDb;

  /// No description provided for @diagnosticsExportFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not build the bundle. Try again.'**
  String get diagnosticsExportFailed;

  /// No description provided for @diagnosticsCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get diagnosticsCopy;

  /// No description provided for @diagnosticsCopied.
  ///
  /// In en, this message translates to:
  /// **'Copied to clipboard.'**
  String get diagnosticsCopied;

  /// No description provided for @diagnosticsOutbox.
  ///
  /// In en, this message translates to:
  /// **'OUTBOX'**
  String get diagnosticsOutbox;

  /// Sync-queue counters on the diagnostics screen. Counts only, never contents.
  ///
  /// In en, this message translates to:
  /// **'{pending} pending · {terminal} terminal'**
  String diagnosticsOutboxLine(int pending, int terminal);

  /// No description provided for @diagnosticsBundleNote.
  ///
  /// In en, this message translates to:
  /// **'The bundle lists counts, versions and error messages. It never contains your positions, your log contents, or your email.'**
  String get diagnosticsBundleNote;

  /// No description provided for @recent.
  ///
  /// In en, this message translates to:
  /// **'RECENT'**
  String get recent;

  /// No description provided for @last14Days.
  ///
  /// In en, this message translates to:
  /// **'LAST 14 DAYS'**
  String get last14Days;

  /// No description provided for @yourLog.
  ///
  /// In en, this message translates to:
  /// **'Your log'**
  String get yourLog;

  /// No description provided for @worksOffline.
  ///
  /// In en, this message translates to:
  /// **'works offline · syncs later'**
  String get worksOffline;

  /// No description provided for @opensAmountEntry.
  ///
  /// In en, this message translates to:
  /// **'Opens amount entry'**
  String get opensAmountEntry;

  /// No description provided for @filterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get filterAll;

  /// No description provided for @filterFresh.
  ///
  /// In en, this message translates to:
  /// **'Fresh'**
  String get filterFresh;

  /// No description provided for @logEmptyFilteredTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing here yet'**
  String get logEmptyFilteredTitle;

  /// No description provided for @logEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No entries yet'**
  String get logEmptyTitle;

  /// No description provided for @logEmptyFilteredBody.
  ///
  /// In en, this message translates to:
  /// **'Nothing logged for this resource. Other resources may have entries.'**
  String get logEmptyFilteredBody;

  /// No description provided for @logEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Your number is an estimate from your setup until you log a fill or a dump. The first one is the one that teaches the model the most.'**
  String get logEmptyBody;

  /// No description provided for @logLoadFailedWhat.
  ///
  /// In en, this message translates to:
  /// **'Your log could not be loaded.'**
  String get logLoadFailedWhat;

  /// No description provided for @logLoadFailedKnown.
  ///
  /// In en, this message translates to:
  /// **'Your entries are still saved on this phone — restart the app to try again.'**
  String get logLoadFailedKnown;

  /// An absolute tank reading in the history list, as opposed to a +/- delta.
  ///
  /// In en, this message translates to:
  /// **'reads {amount}'**
  String logReads(String amount);

  /// Spoken part of a history row's label when the entry has not synced yet. The visual is a bare dot, so this is the only place the state is said.
  ///
  /// In en, this message translates to:
  /// **'waiting to sync'**
  String get logWaitingToSync;

  /// No description provided for @logRowFresh.
  ///
  /// In en, this message translates to:
  /// **'Fresh water'**
  String get logRowFresh;

  /// No description provided for @logRowGrey.
  ///
  /// In en, this message translates to:
  /// **'Grey water'**
  String get logRowGrey;

  /// No description provided for @logRowPropane.
  ///
  /// In en, this message translates to:
  /// **'Propane'**
  String get logRowPropane;

  /// No description provided for @logRowPower.
  ///
  /// In en, this message translates to:
  /// **'Power'**
  String get logRowPower;

  /// No description provided for @undoFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t restore that entry.'**
  String get undoFailed;

  /// No description provided for @recentUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load recent entries. They are still saved on this phone.'**
  String get recentUnavailable;

  /// No description provided for @resourceNoEntries.
  ///
  /// In en, this message translates to:
  /// **'No entries for this resource yet.'**
  String get resourceNoEntries;

  /// Empty state of the resource detail screen when the van profile has no such system — a grey tank set to 'None' still produces a model entry, and rendering it offered a dump action against capacity zero.
  ///
  /// In en, this message translates to:
  /// **'Not fitted'**
  String get resourceMissingTitle;

  /// Body of the same state. {resource} is the resource in words ('grey water'), lowercase mid-sentence via resourceWord.
  ///
  /// In en, this message translates to:
  /// **'No {resource} system is set up for this van, so there is nothing here to measure.'**
  String resourceMissingBody(Object resource);

  /// No description provided for @percentAccurate.
  ///
  /// In en, this message translates to:
  /// **'{percent}% accurate'**
  String percentAccurate(int percent);

  /// Spoken version of percentAccurate. Words rather than the % sign, which some screen readers skip.
  ///
  /// In en, this message translates to:
  /// **'model {percent} percent accurate'**
  String modelAccurateSemantic(int percent);

  /// No description provided for @vsEstimate.
  ///
  /// In en, this message translates to:
  /// **'{delta}% vs. est.'**
  String vsEstimate(String delta);

  /// No description provided for @chartCaptionMeasured.
  ///
  /// In en, this message translates to:
  /// **'Bars are what you used. The dashed line is what we estimated.'**
  String get chartCaptionMeasured;

  /// No description provided for @chartCaptionEstimated.
  ///
  /// In en, this message translates to:
  /// **'Nothing logged in this window yet — the dashed line is our estimate for your setup.'**
  String get chartCaptionEstimated;

  /// No description provided for @confidenceEstimated.
  ///
  /// In en, this message translates to:
  /// **'estimated from your setup'**
  String get confidenceEstimated;

  /// No description provided for @confidenceLearning.
  ///
  /// In en, this message translates to:
  /// **'learning from your logs'**
  String get confidenceLearning;

  /// No description provided for @confidenceMeasured.
  ///
  /// In en, this message translates to:
  /// **'measured from your logs'**
  String get confidenceMeasured;

  /// No description provided for @unitSpokenLitres.
  ///
  /// In en, this message translates to:
  /// **'litres'**
  String get unitSpokenLitres;

  /// No description provided for @unitSpokenGallons.
  ///
  /// In en, this message translates to:
  /// **'gallons'**
  String get unitSpokenGallons;

  /// No description provided for @unitSpokenKilograms.
  ///
  /// In en, this message translates to:
  /// **'kilograms'**
  String get unitSpokenKilograms;

  /// No description provided for @unitSpokenPounds.
  ///
  /// In en, this message translates to:
  /// **'pounds'**
  String get unitSpokenPounds;

  /// No description provided for @unitSpokenWattHours.
  ///
  /// In en, this message translates to:
  /// **'watt-hours'**
  String get unitSpokenWattHours;

  /// No description provided for @breakdownShowers.
  ///
  /// In en, this message translates to:
  /// **'showers'**
  String get breakdownShowers;

  /// No description provided for @breakdownDishes.
  ///
  /// In en, this message translates to:
  /// **'dishes'**
  String get breakdownDishes;

  /// No description provided for @breakdownDrinkingCooking.
  ///
  /// In en, this message translates to:
  /// **'drinking + cooking'**
  String get breakdownDrinkingCooking;

  /// No description provided for @breakdownHygiene.
  ///
  /// In en, this message translates to:
  /// **'hygiene'**
  String get breakdownHygiene;

  /// No description provided for @breakdownDog.
  ///
  /// In en, this message translates to:
  /// **'dog'**
  String get breakdownDog;

  /// No description provided for @breakdownShowerDishesHygiene.
  ///
  /// In en, this message translates to:
  /// **'shower + dishes + hygiene'**
  String get breakdownShowerDishesHygiene;

  /// No description provided for @breakdownCaptured.
  ///
  /// In en, this message translates to:
  /// **'captured'**
  String get breakdownCaptured;

  /// No description provided for @breakdownGenerated.
  ///
  /// In en, this message translates to:
  /// **'generated'**
  String get breakdownGenerated;

  /// No description provided for @breakdownLoad.
  ///
  /// In en, this message translates to:
  /// **'load'**
  String get breakdownLoad;

  /// No description provided for @breakdownSolar.
  ///
  /// In en, this message translates to:
  /// **'solar'**
  String get breakdownSolar;

  /// No description provided for @breakdownAlternator.
  ///
  /// In en, this message translates to:
  /// **'alternator'**
  String get breakdownAlternator;

  /// No description provided for @breakdownFridge.
  ///
  /// In en, this message translates to:
  /// **'fridge'**
  String get breakdownFridge;

  /// No description provided for @breakdownDevices.
  ///
  /// In en, this message translates to:
  /// **'devices'**
  String get breakdownDevices;

  /// No description provided for @breakdownWaterPump.
  ///
  /// In en, this message translates to:
  /// **'water pump'**
  String get breakdownWaterPump;

  /// No description provided for @breakdownHeaterFan.
  ///
  /// In en, this message translates to:
  /// **'heater fan'**
  String get breakdownHeaterFan;

  /// No description provided for @breakdownInverterIdle.
  ///
  /// In en, this message translates to:
  /// **'inverter idle'**
  String get breakdownInverterIdle;

  /// No description provided for @breakdownParasitic.
  ///
  /// In en, this message translates to:
  /// **'parasitic'**
  String get breakdownParasitic;

  /// No description provided for @breakdownCooking.
  ///
  /// In en, this message translates to:
  /// **'cooking'**
  String get breakdownCooking;

  /// No description provided for @breakdownHeating.
  ///
  /// In en, this message translates to:
  /// **'heating'**
  String get breakdownHeating;

  /// No description provided for @downloadsLoadFailedWhat.
  ///
  /// In en, this message translates to:
  /// **'Your downloads could not be listed.'**
  String get downloadsLoadFailedWhat;

  /// No description provided for @downloadsLoadFailedKnown.
  ///
  /// In en, this message translates to:
  /// **'The maps themselves are still on this phone.'**
  String get downloadsLoadFailedKnown;

  /// No description provided for @deleteRegionFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not delete that download. It is still on this phone.'**
  String get deleteRegionFailed;

  /// No description provided for @nearestUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t check nearby stops'**
  String get nearestUnavailable;

  /// No description provided for @stopsLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load stops. Your downloads are still on this phone.'**
  String get stopsLoadFailed;

  /// No description provided for @reportSheetFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t send the report. Your note and photo are still here — try again.'**
  String get reportSheetFailed;

  /// No description provided for @reportSheetPhotoFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t attach the photo.'**
  String get reportSheetPhotoFailed;

  /// No description provided for @verdictOther.
  ///
  /// In en, this message translates to:
  /// **'a change'**
  String get verdictOther;

  /// Shown before the photo picker opens. Must stay in sync with the NSCameraUsageDescription / NSPhotoLibraryUsageDescription copy in ios/Runner/Info.plist — a system dialog that contradicts this primer is what makes people tap Don't Allow.
  ///
  /// In en, this message translates to:
  /// **'Photos are stored on this phone only. Location and camera information is removed before the photo is saved, and nothing is uploaded or shown to anyone else.'**
  String get photoConsent;

  /// No description provided for @dwellPromptArrived.
  ///
  /// In en, this message translates to:
  /// **'Settled in. A quick tank check now makes the next few days more accurate.'**
  String get dwellPromptArrived;

  /// No description provided for @dwellPromptDeparted.
  ///
  /// In en, this message translates to:
  /// **'On the move again. What you used while you were parked is the most useful thing you can tell us.'**
  String get dwellPromptDeparted;

  /// No description provided for @dwellPromptLogLevels.
  ///
  /// In en, this message translates to:
  /// **'Log levels'**
  String get dwellPromptLogLevels;

  /// No description provided for @dwellPromptLogFillDump.
  ///
  /// In en, this message translates to:
  /// **'Log a fill or dump'**
  String get dwellPromptLogFillDump;

  /// No description provided for @dwellPromptNotNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get dwellPromptNotNow;

  /// No description provided for @dwellPromptStopAsking.
  ///
  /// In en, this message translates to:
  /// **'Stop asking'**
  String get dwellPromptStopAsking;

  /// No description provided for @dwellStopTitle.
  ///
  /// In en, this message translates to:
  /// **'Stop these check-ins?'**
  String get dwellStopTitle;

  /// No description provided for @dwellStopBody.
  ///
  /// In en, this message translates to:
  /// **'The app will stop noticing when you’ve parked and won’t suggest logging again. You can turn it back on any time from the Build tab’s notification settings.'**
  String get dwellStopBody;

  /// No description provided for @dwellStopCancel.
  ///
  /// In en, this message translates to:
  /// **'Keep them'**
  String get dwellStopCancel;

  /// No description provided for @dwellStopDone.
  ///
  /// In en, this message translates to:
  /// **'Check-ins are off. Turn them back on any time from the Build tab.'**
  String get dwellStopDone;

  /// No description provided for @dwellStopFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t save that. Check-ins are still on.'**
  String get dwellStopFailed;

  /// The verdict headline when two or more resources are inside the uncertainty band. {list} is already sentence-cased by the caller.
  ///
  /// In en, this message translates to:
  /// **'{list} run out together.'**
  String verdictCloseCall(String list);

  /// No description provided for @verdictCloseCallDetail.
  ///
  /// In en, this message translates to:
  /// **'They are within the margin of this estimate — log a few fills and we can tell them apart.'**
  String get verdictCloseCallDetail;

  /// No description provided for @verdictGrey.
  ///
  /// In en, this message translates to:
  /// **'Grey water runs out first.'**
  String get verdictGrey;

  /// No description provided for @verdictWater.
  ///
  /// In en, this message translates to:
  /// **'Fresh water runs out first.'**
  String get verdictWater;

  /// No description provided for @verdictPower.
  ///
  /// In en, this message translates to:
  /// **'Power runs out first.'**
  String get verdictPower;

  /// No description provided for @verdictPropane.
  ///
  /// In en, this message translates to:
  /// **'Propane runs out first.'**
  String get verdictPropane;

  /// Second line under the grey and fresh-water verdicts. The product thesis in one sentence.
  ///
  /// In en, this message translates to:
  /// **'Not power. Most people get this wrong.'**
  String get verdictNotPower;

  /// No description provided for @verdictPowerHeadroom.
  ///
  /// In en, this message translates to:
  /// **'Your grey tank has {days} days of headroom you’re not using.'**
  String verdictPowerHeadroom(int days);

  /// Replaces verdictPowerHeadroom when grey or power is unbounded, so there is no headroom figure to quote.
  ///
  /// In en, this message translates to:
  /// **'Nothing else is holding you back.'**
  String get verdictPowerNoHeadroom;

  /// No description provided for @verdictPropaneDetail.
  ///
  /// In en, this message translates to:
  /// **'Not water — your tanks outlast your bottles.'**
  String get verdictPropaneDetail;

  /// Visible label on the outlook strip’s first column.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get stripNow;

  /// What a screen reader announces for one column of the outlook strip.
  ///
  /// In en, this message translates to:
  /// **'{when}, limited by {resource}'**
  String stripDaySemantic(String when, String resource);

  /// The outlook strip’s flip sentence, after the bolded weekday. Leading punctuation is deliberate.
  ///
  /// In en, this message translates to:
  /// **'. {resource} becomes your limit instead.'**
  String stripFlipTail(String resource);

  /// stripFlipTail with the model’s reason for the flip.
  ///
  /// In en, this message translates to:
  /// **' — {because}. {resource} becomes your limit instead.'**
  String stripFlipTailBecause(String because, String resource);

  /// No description provided for @tabHome.
  ///
  /// In en, this message translates to:
  /// **'HOME'**
  String get tabHome;

  /// No description provided for @tabLog.
  ///
  /// In en, this message translates to:
  /// **'LOG'**
  String get tabLog;

  /// No description provided for @tabMap.
  ///
  /// In en, this message translates to:
  /// **'MAP'**
  String get tabMap;

  /// No description provided for @tabBuild.
  ///
  /// In en, this message translates to:
  /// **'BUILD'**
  String get tabBuild;

  /// No description provided for @pillOnline.
  ///
  /// In en, this message translates to:
  /// **'ONLINE'**
  String get pillOnline;

  /// No description provided for @pillOffline.
  ///
  /// In en, this message translates to:
  /// **'OFFLINE'**
  String get pillOffline;

  /// No description provided for @listEmptyFilteredTitle.
  ///
  /// In en, this message translates to:
  /// **'No stops match your filters'**
  String get listEmptyFilteredTitle;

  /// Distinct from listEmptyNoData: telling someone to download a region they already downloaded is advice that cannot work.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 stop is downloaded around here, but your filters hide it.} other{{count} stops are downloaded around here, but your filters hide all of them.}}'**
  String listEmptyFilteredBody(int count);

  /// No description provided for @listClearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get listClearFilters;

  /// No description provided for @mapRecentre.
  ///
  /// In en, this message translates to:
  /// **'Centre on my van'**
  String get mapRecentre;

  /// No description provided for @gateDiagnostics.
  ///
  /// In en, this message translates to:
  /// **'Diagnostics and support'**
  String get gateDiagnostics;

  /// No description provided for @resourceLogCta.
  ///
  /// In en, this message translates to:
  /// **'Log {resource}'**
  String resourceLogCta(String resource);

  /// No description provided for @logActionDumpBlack.
  ///
  /// In en, this message translates to:
  /// **'Dumped black'**
  String get logActionDumpBlack;

  /// No description provided for @logConfirmDumpBlack.
  ///
  /// In en, this message translates to:
  /// **'Black dump logged.'**
  String get logConfirmDumpBlack;

  /// No description provided for @logFullHintBlack.
  ///
  /// In en, this message translates to:
  /// **'emptied completely'**
  String get logFullHintBlack;

  /// No description provided for @logRowBlack.
  ///
  /// In en, this message translates to:
  /// **'Black water'**
  String get logRowBlack;

  /// No description provided for @logWhenEyebrow.
  ///
  /// In en, this message translates to:
  /// **'WHEN'**
  String get logWhenEyebrow;

  /// No description provided for @logWhenNow.
  ///
  /// In en, this message translates to:
  /// **'Just now'**
  String get logWhenNow;

  /// No description provided for @logWhenHint.
  ///
  /// In en, this message translates to:
  /// **'Change when this happened'**
  String get logWhenHint;

  /// No description provided for @logWhenFuture.
  ///
  /// In en, this message translates to:
  /// **'Pick a time in the past — an entry cannot have happened later than now.'**
  String get logWhenFuture;

  /// No description provided for @logWhenSemantic.
  ///
  /// In en, this message translates to:
  /// **'Happened {when}'**
  String logWhenSemantic(String when);

  /// No description provided for @recoveryVaultTitle.
  ///
  /// In en, this message translates to:
  /// **'Starting fresh'**
  String get recoveryVaultTitle;

  /// No description provided for @recoveryVaultBody.
  ///
  /// In en, this message translates to:
  /// **'This device could not unlock the previous database, so a new one was started. Nothing was deleted: the old file was kept inside the app\'s storage as vantera.sqlite.orphaned, and support can talk you through recovering it.'**
  String get recoveryVaultBody;

  /// Provenance label for a log row the user entered by hand. Surfaced in observation details.
  ///
  /// In en, this message translates to:
  /// **'you logged this'**
  String get provenanceManual;

  /// Provenance label for a log row the app inferred between two absolute readings.
  ///
  /// In en, this message translates to:
  /// **'inferred by the app'**
  String get provenanceInferred;

  /// Provenance label for a log row read from a sensor.
  ///
  /// In en, this message translates to:
  /// **'read from a sensor'**
  String get provenanceSensor;

  /// Trial sheet headline when there is no running trial. Pairs with trialExpiredBody and a primary CTA to the paywall.
  ///
  /// In en, this message translates to:
  /// **'Your trial has ended'**
  String get trialExpiredTitle;

  /// Trial sheet body for the expired state. No date is named because there is no running trial to date.
  ///
  /// In en, this message translates to:
  /// **'See plans to keep your number live.'**
  String get trialExpiredBody;

  /// Toast when the store charged but the entitlement could not be written locally. Names the one action that finishes it.
  ///
  /// In en, this message translates to:
  /// **'Purchase succeeded but wasn\'t saved. Restore to finish.'**
  String get storePurchaseSucceededButNotSaved;

  /// Unit word for a weekly plan in the price-per-unit composite.
  ///
  /// In en, this message translates to:
  /// **'week'**
  String get periodWeek;

  /// Unit word for a lifetime plan in the price-per-unit composite.
  ///
  /// In en, this message translates to:
  /// **'lifetime'**
  String get periodLifetime;

  /// One segment of the shared setup line, e.g. '600 Ah battery'. Capacity already formatted by the caller.
  ///
  /// In en, this message translates to:
  /// **'{capacity} battery'**
  String shareBattery(String capacity);

  /// Battery chemistry as shared/pasted. LiFePO4 keeps its subscript form; other values pass through for the bridge to localise later.
  ///
  /// In en, this message translates to:
  /// **'{chem}'**
  String batteryChemName(String chem);

  /// Joins all but the last item of a resource list. Comma-space in Latin scripts, ideographic comma (、) in ja/zh. Used with explainListAnd for the final join.
  ///
  /// In en, this message translates to:
  /// **', '**
  String get explainListSeparator;

  /// Semantic label for the map canvas container. Names ServiceList as the text equivalent so a screen reader has a full alternative.
  ///
  /// In en, this message translates to:
  /// **'Map of nearby stops. The stop list beside the map has the same stops as text.'**
  String get mapSemantic;
}

class _LDelegate extends LocalizationsDelegate<L> {
  const _LDelegate();

  @override
  Future<L> load(Locale locale) {
    return SynchronousFuture<L>(lookupL(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>[
    'de',
    'en',
    'es',
    'fr',
    'it',
    'ja',
    'ko',
    'pt',
    'zh',
  ].contains(locale.languageCode);

  @override
  bool shouldReload(_LDelegate old) => false;
}

L lookupL(Locale locale) {
  // Lookup logic when language+country codes are specified.
  switch (locale.languageCode) {
    case 'pt':
      {
        switch (locale.countryCode) {
          case 'BR':
            return LPtBr();
        }
        break;
      }
  }

  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return LDe();
    case 'en':
      return LEn();
    case 'es':
      return LEs();
    case 'fr':
      return LFr();
    case 'it':
      return LIt();
    case 'ja':
      return LJa();
    case 'ko':
      return LKo();
    case 'pt':
      return LPt();
    case 'zh':
      return LZh();
  }

  throw FlutterError(
    'L.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
