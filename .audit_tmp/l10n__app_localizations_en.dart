// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class LEn extends L {
  LEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Vantera';

  @override
  String get autonomyEyebrow => 'AUTONOMY';

  @override
  String autonomySemantic(String duration) {
    return 'Autonomy $duration';
  }

  @override
  String lastUpdated(String date) {
    return 'last updated $date';
  }

  @override
  String get notUpdating => 'not updating';

  @override
  String get logCtaEmpty =>
      'Nothing logged yet. Estimates until you log a fill.';

  @override
  String logCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entries logged · model accuracy improving',
      one: '1 entry logged · model accuracy improving',
    );
    return '$_temp0';
  }

  @override
  String get logAFillOrDump => 'Log a fill or dump';

  @override
  String get sevenDayPlan => 'Seven-day plan';

  @override
  String get sevenDayPlanHint => 'Opens the full plan';

  @override
  String get solarUnavailable => 'Solar forecast unavailable.';

  @override
  String get solarUnavailableKnown => 'Using your setup’s typical yield.';

  @override
  String get syncedNoForecast => 'Synced. Solar forecast still unavailable.';

  @override
  String failureOffline(String feature) {
    return '$feature unavailable offline.';
  }

  @override
  String failureStorageFull(String feature) {
    return 'Your phone is out of space, so $feature can\'t be saved.';
  }

  @override
  String failureClockSkew(String feature) {
    return 'Your phone\'s clock changed, so $feature has been recalculated.';
  }

  @override
  String failurePermissionRevoked(String feature) {
    return '$feature needs a permission that was turned off.';
  }

  @override
  String failureUnavailable(String feature) {
    return '$feature unavailable.';
  }

  @override
  String get retry => 'Retry';

  @override
  String get online => 'Online';

  @override
  String offlineWith(String detail) {
    return 'Offline. $detail';
  }

  @override
  String get allSynced => 'ALL SYNCED';

  @override
  String toSync(int count) {
    return '$count TO SYNC';
  }

  @override
  String softLockBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Your number stopped updating, and the log, the map and the plan are paused. Your model and your $count logs are still here.',
      one:
          'Your number stopped updating, and the log, the map and the plan are paused. Your model and your 1 log are still here.',
    );
    return '$_temp0';
  }

  @override
  String get restart => 'Restart →';

  @override
  String paywallSetUp(String rig) {
    return '$rig — set up';
  }

  @override
  String paywallWelcomeBack(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Welcome back. Your $count logs and your consumption model are still here.',
      one:
          'Welcome back. Your 1 log and your consumption model are still here.',
    );
    return '$_temp0';
  }

  @override
  String paywallHeadline(String duration) {
    return 'You’re at $duration.';
  }

  @override
  String get gateEyebrow => 'SUBSCRIBER';

  @override
  String get gateUnlock => 'Unlock everything →';

  @override
  String get gateKeepsYourData => 'Nothing here was deleted. It is waiting.';

  @override
  String get gateLogTitle => 'This is where the number becomes yours.';

  @override
  String get gateLogBody =>
      'Every fill and every dump you log teaches the model this van — how long your showers really are, what your fridge really costs you. Without them we’re working from an average of somebody else’s van.';

  @override
  String get gateMapTitle =>
      'Water, dumps and propane, on the road you’re already on.';

  @override
  String get gateMapBody =>
      'Service points filtered to what your van actually takes, with the region saved to the phone — so the map still works in the valley where the signal doesn’t.';

  @override
  String get gateBuildTitle => 'Change the van before you spend on it.';

  @override
  String get gateBuildBody =>
      'Move the tank, the battery or the array and watch the days answer, using the same arithmetic as your live number. It is a great deal cheaper to find out here than in a workshop.';

  @override
  String get gateForecastTitle => 'Know the day you run out. In advance.';

  @override
  String get gateForecastBody =>
      'Seven days of sun, weather and your own consumption, simulated hour by hour. It names the day, the thing that runs out, and the stop worth making before it does.';

  @override
  String get paywallClose => 'Close';

  @override
  String get paywallCloseHint =>
      'Dismisses the offer. The number stops updating; nothing is deleted.';

  @override
  String guessGapTitle(String delta) {
    return 'You were $delta out.';
  }

  @override
  String guessGap(String guess, String actual) {
    return 'You guessed $guess. You’re at $actual. That gap closes every time you log a fill.';
  }

  @override
  String get tuneDiscoveryTitle => 'You worked this out yourself.';

  @override
  String tuneDiscovery(String control, String value, String duration) {
    return '$control at $value takes you to $duration.';
  }

  @override
  String get variantPersonal => 'Now let’s keep it that way.';

  @override
  String get variantLoss =>
      'Without it that number stops updating. Every log stays yours.';

  @override
  String get variantSocial => 'Vans like yours plan a week ahead with this.';

  @override
  String get benefitsEyebrow => 'WHAT YOU GET';

  @override
  String get benefitLearnsTitle => 'It learns your van';

  @override
  String get benefitLearnsBody =>
      'log a fill now and then and, within a fortnight, the number is running on your consumption instead of our average — your showers, your fridge, your winter';

  @override
  String get benefitLiveTitle => 'A number that keeps up';

  @override
  String get benefitLiveBody =>
      'recalculated against the weather where you are, not the weather where you set off — cold snap, cloudy week, a day parked in the sun, all of it lands on the days you have left';

  @override
  String get benefitPlanTitle => 'The week, before it happens';

  @override
  String get benefitPlanBody =>
      'seven days simulated hour by hour, so you know which day you run dry, what runs out, and which stop to make before it';

  @override
  String get benefitWaterTitle =>
      'Water, dumps and propane — already on your route';

  @override
  String get benefitWaterBody =>
      'service points filtered to what your van actually takes, saved to the phone so they’re still there in the valley with no signal';

  @override
  String get benefitAheadTitle => 'Told two days out, not two hours';

  @override
  String get benefitAheadBody =>
      'a nudge while there is still somewhere to go, instead of a discovery at the wrong end of a track';

  @override
  String get benefitElectricsTitle => 'Change the van before you spend on it';

  @override
  String get benefitElectricsBody =>
      'move the tank, the battery or the array and watch the days answer — cheaper to find out here than in a workshop';

  @override
  String get benefitOfflineTitle => 'Works with no signal at all';

  @override
  String get benefitOfflineBody =>
      'every number on every screen is computed on this phone; the model, the map and the plan don’t need a bar of reception to be right';

  @override
  String get everythingStaysYoursTitle => 'Everything stays yours.';

  @override
  String get everythingStaysYoursEmpty =>
      'If you stop paying, the number freezes and the planning tools pause. Nothing is deleted, nothing is uploaded, and your position never leaves this phone either way — start again and it all picks up where it stopped.';

  @override
  String everythingStaysYours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'If you stop paying, the number freezes and the planning tools pause. Your model and all $count of your entries stay on this phone — start again and they’re exactly where you left them.',
      one:
          'If you stop paying, the number freezes and the planning tools pause. Your model and your 1 entry stay on this phone — start again and they’re exactly where you left them.',
    );
    return '$_temp0';
  }

  @override
  String get planAnnual => 'ANNUAL';

  @override
  String get planMonthly => 'MONTHLY';

  @override
  String get bestValue => 'BEST VALUE';

  @override
  String planPerYear(String price) {
    return '$price / year';
  }

  @override
  String planPerMonth(String price) {
    return '$price / month';
  }

  @override
  String planIntroThen(String offer, String price) {
    return '$offer, then $price';
  }

  @override
  String planPerMonthBilledYearly(String perMonth) {
    return '$perMonth/mo, billed yearly';
  }

  @override
  String autoRenewIntro(String offer, String price) {
    return '$offer, then $price. Renews automatically until cancelled. Cancel any time in Settings, at least 24 hours before renewal.';
  }

  @override
  String autoRenew(String price) {
    return '$price. Renews automatically until cancelled. Cancel any time in Settings, at least 24 hours before renewal.';
  }

  @override
  String get checkingPrices => 'Checking prices with the store…';

  @override
  String get priceUnreachable =>
      'The store is not reachable, so we cannot show you the price you would be charged. Try again when you have signal.';

  @override
  String get buying => 'One moment…';

  @override
  String get checkingPrice => 'Checking price…';

  @override
  String get priceUnavailable => 'Price unavailable';

  @override
  String get priceUnavailableHint =>
      'Unavailable until the store confirms the price';

  @override
  String startFree(String offer) {
    return 'Start $offer';
  }

  @override
  String get freeTrial => 'Free trial';

  @override
  String subscribeFor(String price) {
    return 'Subscribe — $price';
  }

  @override
  String get noChargeToday => 'No charge today. Cancel any time in Settings.';

  @override
  String noChargeTodayRemind(String date) {
    return 'No charge today. We’ll remind you on $date, two days before your trial ends. Cancel any time in Settings.';
  }

  @override
  String get restorePurchases => 'Restore purchases';

  @override
  String get restoring => 'Checking with the store…';

  @override
  String get terms => 'Terms';

  @override
  String get privacy => 'Privacy';

  @override
  String couldNotOpen(String url) {
    return 'Could not open $url';
  }

  @override
  String get storeNoConnectionPurchase =>
      'No connection to the store. Nothing was charged.';

  @override
  String get storeFailedPurchase =>
      'The store could not complete that. Nothing was charged.';

  @override
  String get restored => 'Restored. You’re all set.';

  @override
  String get nothingToRestore => 'Nothing to restore on this store account.';

  @override
  String get storeNoConnectionRestore =>
      'No connection to the store. Try again when you have signal.';

  @override
  String get storeFailedRestore =>
      'The store could not check that. Try again shortly.';

  @override
  String trialEndsOn(String date) {
    return 'Your trial ends $date.';
  }

  @override
  String get sinceYouStarted => 'SINCE YOU STARTED';

  @override
  String fillsLogged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'fills and dumps logged',
      one: 'fill or dump logged',
    );
    return '$_temp0';
  }

  @override
  String yourRealUse(String resource, String confidence) {
    return '$resource — your real use, $confidence';
  }

  @override
  String perDay(String amount) {
    return '$amount/day';
  }

  @override
  String get modelAccuracy => 'model accuracy, measured against your own logs';

  @override
  String get nothingToDo => 'Nothing to do if you want to continue.';

  @override
  String planStartsOn(String date) {
    return 'On $date your plan starts. Nothing to do if you want to continue.';
  }

  @override
  String get soundsGood => 'Sounds good';

  @override
  String get managePlan => 'Manage plan';

  @override
  String get recoveryEyebrow => 'SOMETHING IS WRONG';

  @override
  String recoveryTitle(String app) {
    return '$app could not open your data.';
  }

  @override
  String get recoveryBody =>
      'Your logs are still on this phone — the app just cannot read them right now. Sending the report below is the fastest way to get them back, and it contains no location data and nothing about where you have parked.';

  @override
  String get recoverySend => 'Send a report';

  @override
  String get recoveryStartOver => 'Start over';

  @override
  String get recoveryStartOverWarning =>
      'Starting over deletes every log, every downloaded region and your van setup. It cannot be undone, and your subscription is unaffected — restore it from the paywall afterwards.';

  @override
  String get recoveryDeleting => 'Deleting…';

  @override
  String get recoveryConfirmDelete => 'Yes, delete everything and restart';

  @override
  String get cancel => 'Cancel';

  @override
  String get recoveryDoneTitle => 'Done';

  @override
  String recoveryDoneBody(String app) {
    return 'Close $app completely and open it again to finish setting up.';
  }

  @override
  String get ok => 'OK';

  @override
  String gaugeOpensDetail(String resource) {
    return 'Opens $resource in detail';
  }

  @override
  String chartDayValue(
    String weekday,
    String date,
    String amount,
    String unit,
  ) {
    return '$weekday $date: $amount $unit';
  }

  @override
  String chartDayEmpty(String weekday, String date) {
    return '$weekday $date: nothing logged';
  }

  @override
  String chartEstimatePerDay(String amount, String unit) {
    return 'Estimated $amount $unit per day';
  }

  @override
  String chartEmpty(int days) {
    return 'Daily use chart. Nothing logged in the last $days days.';
  }

  @override
  String chartSummary(int days, int measured) {
    return 'Daily use chart, $days days, $measured of them measured.';
  }

  @override
  String get quickLog => 'Quick log';

  @override
  String get backToActions => 'Back to the action list';

  @override
  String get undo => 'Undo';

  @override
  String get logNotSaved =>
      'That did not save. Nothing was logged — try again.';

  @override
  String get entryDeleted => 'Entry deleted.';

  @override
  String get deleteFailed => 'Could not delete that. It is still in your log.';

  @override
  String get delete => 'Delete';

  @override
  String get keep => 'Keep';

  @override
  String get keepIt => 'Keep it';

  @override
  String get close => 'Close';

  @override
  String get done => 'Done';

  @override
  String get dismiss => 'Dismiss';

  @override
  String get deleted => 'Deleted.';

  @override
  String get routeNotFoundTitle => 'That link did not work';

  @override
  String get routeNotFoundBody =>
      'It points somewhere this version of the app does not have. Nothing is wrong with your data.';

  @override
  String get routeNotFoundAction => 'Go to my van';

  @override
  String get storeManageUnavailable =>
      'Could not open the store. Manage your subscription from your device\'s account settings.';

  @override
  String get mapLayersFailed => 'The map loaded, but its stops did not.';

  @override
  String get stopsNearYou => 'Stops near you';

  @override
  String get rankedByDetour => 'Ranked by detour, not distance.';

  @override
  String get showMap => 'Show map';

  @override
  String get showList => 'Show list';

  @override
  String get downloadThisArea => 'Download this area';

  @override
  String get water => 'Water';

  @override
  String get grey => 'Grey';

  @override
  String get propane => 'Propane';

  @override
  String get power => 'Power';

  @override
  String get filterOnRoute => 'On route';

  @override
  String get filterFree => 'Free';

  @override
  String get filterHideBlocked => 'Hide blocked';

  @override
  String get downloadAreaTitle => 'Download this area';

  @override
  String get downloadEstimating => 'Working out what this will cost you.';

  @override
  String downloadSize(String size) {
    return 'About $size, including this area\'s stops and the forecast.';
  }

  @override
  String get downloadNoPointSource =>
      'This build has no stop source configured — only map tiles and the forecast will be saved.';

  @override
  String get downloadKeepOpen =>
      'Keep this screen open. Cancelling deletes what has come down so far.';

  @override
  String get downloadStart => 'Download';

  @override
  String get downloadCancel => 'Cancel download';

  @override
  String downloadProgress(String size, int percent) {
    return '$size · $percent%';
  }

  @override
  String get downloadStageTiles => 'Map tiles…';

  @override
  String get downloadStagePoints => 'Stops…';

  @override
  String get downloadStageForecast => 'Forecast…';

  @override
  String get downloadStageDone => 'Finishing…';

  @override
  String downloadDone(String size, int stops) {
    return 'Downloaded. $size for $stops stops — this area works with no signal now.';
  }

  @override
  String get downloadFailed =>
      'That download did not finish. Whatever came down is on the storage screen and can be deleted.';

  @override
  String get downloadsTitle => 'Downloads';

  @override
  String get downloadsEmpty =>
      'Nothing is downloaded yet. Download a region from the map and it works with no signal — tiles, stops and the forecast together.';

  @override
  String get onThisPhone => 'On this phone';

  @override
  String get interrupted => 'Interrupted';

  @override
  String regionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count regions',
      one: '1 region',
    );
    return '$_temp0';
  }

  @override
  String stopCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count stops',
      one: '1 stop',
    );
    return '$_temp0';
  }

  @override
  String estimatedSize(String size) {
    return '$size est.';
  }

  @override
  String deleteRegion(String name) {
    return 'Delete $name';
  }

  @override
  String deleteRegionTitle(String name) {
    return 'Delete $name?';
  }

  @override
  String deleteRegionBody(String size) {
    return 'Frees $size. The map and its stops stop working offline in this area.';
  }

  @override
  String calibrationWithin(String percent) {
    return 'Size estimates have been within $percent% of actual.';
  }

  @override
  String calibrationUnder(String percent) {
    return 'Size estimates have been off by $percent% (under-estimating).';
  }

  @override
  String calibrationOver(String percent) {
    return 'Size estimates have been off by $percent% (over-estimating).';
  }

  @override
  String get accountHeading => 'ACCOUNT';

  @override
  String get accountChecking => 'Checking your account…';

  @override
  String get accountSignedIn =>
      'Signed in. Your logs sync to your other devices.';

  @override
  String get accountNone =>
      'No account. Everything works, and everything stays on this phone. Add one only if you want a second device or a way back after losing this one.';

  @override
  String get accountCreate => 'Create an account';

  @override
  String get accountCreateDetail =>
      'Passkey, Apple, Google or an email link. No passwords.';

  @override
  String get accountCreateUnavailable =>
      'Not available in this version yet. Everything works without one — your data lives on this phone.';

  @override
  String get accountSignOut => 'Sign out';

  @override
  String get accountSignOutDetail => 'Keeps every log on this phone.';

  @override
  String get accountExport => 'Export my data';

  @override
  String get accountExportDetail => 'Every row this app holds, as JSON.';

  @override
  String get accountManage => 'Manage subscription';

  @override
  String get accountManageDetail =>
      'Opens the store. Cancelling is done there, not here.';

  @override
  String get accountDelete => 'Delete everything';

  @override
  String get accountDeleteDetail =>
      'Account and all local data. Export first — this is final.';

  @override
  String get accountSignedInToast => 'Signed in. Nothing was moved.';

  @override
  String get accountOffline =>
      'No connection. Your data is safe here meanwhile, and nothing was changed.';

  @override
  String get accountFailed => 'That did not complete. Nothing was changed.';

  @override
  String get deleteAllTitle => 'Delete everything?';

  @override
  String get deleteAllBody =>
      'Every log, your van profile and your account. This cannot be undone, and it takes up to 30 days to finish on our side.';

  @override
  String get coldTitle => 'How many days until you have to move?';

  @override
  String get coldBody => 'Most van dwellers guess. You\'re about to know.';

  @override
  String get coldCta => 'Set up my van';

  @override
  String get coldCtaHint => 'Three questions, then your number';

  @override
  String get coldFootnote => '60 seconds · no account needed';

  @override
  String get onboardingContinue => 'Continue';

  @override
  String get onboardingBack => 'Back';

  @override
  String get onboardingReviewEyebrow => 'REVIEW';

  @override
  String onboardingStepEyebrow(int step, int total) {
    return 'STEP $step / $total';
  }

  @override
  String get onboardingReviewSpoken => 'Review your answers';

  @override
  String onboardingStepSpoken(int step, int total) {
    return 'Step $step of $total';
  }

  @override
  String onboardingAnnouncement(String step, String title) {
    return '$step. $title';
  }

  @override
  String get rigTitle => 'Which van?';

  @override
  String get rigSubtitle =>
      'Pick your base vehicle — we already know its specs.';

  @override
  String get rigSearchLabel => 'Search vans by make or model';

  @override
  String get rigSearchHint => 'Search vans';

  @override
  String get rigNoMatches =>
      'No van by that name. Enter its specs by hand below — four numbers off the door plate and we treat them as factory data.';

  @override
  String rigRowSemantic(String name, String sub, int position, int total) {
    return '$name, $sub. $position of $total';
  }

  @override
  String get rigManualFigures =>
      'your figures — check them against your V5C or title';

  @override
  String get rigFactoryData => 'confirmed from factory data';

  @override
  String rigPayloadLine(String payload, String gvwr) {
    return '$payload of payload · GVWR $gvwr';
  }

  @override
  String get rigContinueHintDisabled => 'Choose a van first';

  @override
  String get rigContinueHint => 'Goes to your systems';

  @override
  String get rigFieldWheelbase => 'wheelbase (mm)';

  @override
  String get rigFieldRoof => 'roof height (mm)';

  @override
  String get rigFieldKerb => 'kerb weight (kg)';

  @override
  String get rigFieldGvwr => 'GVWR (kg)';

  @override
  String get rigManualName => 'My van';

  @override
  String get rigManualSub => 'entered manually';

  @override
  String get rigUseTheseSpecs => 'Use these specs';

  @override
  String get rigSpecsSaved =>
      'Specs saved — treated as factory data from here on.';

  @override
  String rigErrorMissing(String field) {
    return 'Enter a $field.';
  }

  @override
  String rigErrorRange(String field, int min, int max, String unit) {
    return '$field should be between $min and $max $unit.';
  }

  @override
  String get rigErrorPayload =>
      'GVWR must be more than kerb weight — otherwise the payload is zero or negative.';

  @override
  String get rigFieldNameWheelbase => 'wheelbase';

  @override
  String get rigFieldNameRoof => 'roof height';

  @override
  String get rigFieldNameKerb => 'kerb weight';

  @override
  String get rigFieldNameGvwr => 'GVWR';

  @override
  String get systemsTitle => 'Your systems';

  @override
  String systemsSubtitle(String rig) {
    return 'Defaults are typical for a $rig build. Adjust to yours.';
  }

  @override
  String get systemsContinueHint => 'Goes to who is aboard';

  @override
  String systemsUnitsLabel(String units) {
    return '$units units';
  }

  @override
  String get systemsWeightTitle => 'Weight, everything full';

  @override
  String systemsWeightValue(String total, String limit) {
    return '$total of $limit';
  }

  @override
  String get systemsWeightNote =>
      'Estimated from your figures plus a typical conversion. Nothing here stops you building it.';

  @override
  String get systemsFreshWater => 'Fresh water';

  @override
  String get systemsFreshWaterSemantic => 'Fresh water capacity';

  @override
  String get systemsGreyTank => 'Grey tank';

  @override
  String get systemsGreyTankSemantic => 'Grey tank capacity';

  @override
  String get systemsGreyCassette => 'Cassette';

  @override
  String get systemsGreyBlack => 'Black tank';

  @override
  String get systemsGreyNone => 'None';

  @override
  String get systemsBattery => 'Leisure battery';

  @override
  String get systemsBatterySemantic => 'Leisure battery capacity';

  @override
  String systemsBatteryAh(String ah) {
    return '$ah Ah';
  }

  @override
  String systemsBatteryAmpHours(String ah) {
    return '$ah amp hours';
  }

  @override
  String get systemsChemLifepo4 => 'LiFePO₄';

  @override
  String get systemsChemAgm => 'AGM';

  @override
  String get systemsChemLead => 'Lead-acid';

  @override
  String systemsChemNoteLifepo4(String usable) {
    return 'LiFePO₄ gives you ~90% of that — $usable Ah usable.';
  }

  @override
  String systemsChemNoteAgm(String usable) {
    return 'AGM gives you ~50% of that — $usable Ah usable.';
  }

  @override
  String get systemsChemNoteLead =>
      'Lead-acid gives you ~50%, and hates deep cycles.';

  @override
  String get systemsSolar => 'Solar array';

  @override
  String get systemsSolarSemantic => 'Solar array size';

  @override
  String systemsSolarW(String watts) {
    return '$watts W';
  }

  @override
  String systemsSolarWatts(String watts) {
    return '$watts watts';
  }

  @override
  String systemsBottleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count bottles',
      one: '1 bottle',
    );
    return '$_temp0';
  }

  @override
  String get crewTitle => 'Who\'s aboard?';

  @override
  String get crewSubtitle => 'Water and power scale with people.';

  @override
  String get crewSolo => 'Just me';

  @override
  String get crewDuo => 'Two of us';

  @override
  String get crewKids => 'Two + kids';

  @override
  String get crewDog => '+ dog';

  @override
  String get crewDogLabel => 'Travelling with a dog';

  @override
  String get crewContinueHint => 'Goes to your answers, to check over';

  @override
  String get summaryTitle => 'Check this over.';

  @override
  String get summarySubtitle =>
      'Tap anything to change it. The number is only as good as this.';

  @override
  String get summaryVan => 'Van';

  @override
  String get summaryNotChosen => 'Not chosen';

  @override
  String summaryGreyValue(String size, String type) {
    return '$size · $type';
  }

  @override
  String get summaryBattery => 'Battery';

  @override
  String summaryBatteryValue(String ah, String chem) {
    return '$ah Ah · $chem';
  }

  @override
  String get summarySolar => 'Solar';

  @override
  String summaryPropaneValue(String bottles, String size) {
    return '$bottles × $size';
  }

  @override
  String get summaryCrew => 'Crew';

  @override
  String get summaryWeightNote =>
      'Weight does not change your autonomy number — it changes whether you are legal.';

  @override
  String summaryRowSemantic(String label, String value) {
    return '$label: $value';
  }

  @override
  String summaryRowSemanticDetail(String label, String value, String detail) {
    return '$label: $value, $detail';
  }

  @override
  String get summaryEdit => 'Edit';

  @override
  String get summaryGuessEyebrow => 'BEFORE WE TELL YOU';

  @override
  String get summaryGuessQuestion => 'How many days do you think you\'d last?';

  @override
  String get summaryGuessNote =>
      'No wrong answer — we just want your instinct first.';

  @override
  String get summaryGuessTwoDays => '2 days';

  @override
  String get summaryGuessFourDays => '4 days';

  @override
  String get summaryGuessWeek => 'a week';

  @override
  String get summaryGuessWeekOrMore => 'a week or more';

  @override
  String get summaryGuessWeekLabel => 'A week';

  @override
  String get summaryGuessLongerLabel => 'Longer';

  @override
  String get summaryCtaDisabled => 'Pick a guess above';

  @override
  String get summaryCta => 'Show me the number';

  @override
  String get summaryCompleteFailed => 'That did not save. Try again.';

  @override
  String get locationBackTooltip => 'Back to your number';

  @override
  String get locationPrivacy =>
      'Nothing is uploaded. Your position never leaves the phone.';

  @override
  String get locationOpenDeviceSettings => 'Open device settings';

  @override
  String get locationOpenAppSettings => 'Open app settings';

  @override
  String get locationFinding => 'Finding you…';

  @override
  String get locationAllow => 'Allow location';

  @override
  String get locationTryAgain => 'Try again';

  @override
  String get locationNotNow => 'Not now';

  @override
  String get locationContinueWithout => 'Continue without it';

  @override
  String get locationAskTitle =>
      'We need your location for one thing: sunlight.';

  @override
  String get locationAskBody =>
      'Solar yield changes enormously by latitude and season. Without it we\'d be guessing at your power.';

  @override
  String get locationGrantedTitle => 'Got it.';

  @override
  String get locationGrantedBody =>
      'Your solar figures now use the sun where you actually are.';

  @override
  String get locationApproximateDetail =>
      'Your phone gave us an approximate position, which is all a solar model needs — latitude to the nearest few kilometres is far finer than the forecast itself.';

  @override
  String get locationDeniedTitle => 'No problem — everything still works.';

  @override
  String get locationDeniedBody =>
      'Solar falls back to a typical shoulder-season day, which is roughly right most of the year and conservative in winter.';

  @override
  String get locationDeniedDetail =>
      'You can turn location on later from settings, and the number will sharpen the moment you do.';

  @override
  String get locationBlockedTitle => 'Location is blocked for this app.';

  @override
  String get locationBlockedBody =>
      'Your phone will not show the permission dialog again — it has to be changed in Settings.';

  @override
  String get locationBlockedDetail =>
      'Carry on without it if you would rather. Solar falls back to a typical shoulder-season day and everything else is unaffected.';

  @override
  String get locationServiceOffTitle => 'Location services are off.';

  @override
  String get locationServiceOffBody =>
      'That is a device-wide switch, not an app permission — no app can see where you are until it is back on.';

  @override
  String get locationServiceOffDetail =>
      'Carry on without it if you would rather. Solar falls back to a typical shoulder-season day.';

  @override
  String get locationNoFixTitle => 'Couldn\'t get a fix.';

  @override
  String get locationNoFixBody =>
      'Permission is granted, but your phone has no position right now — usually indoors, underground, or a cold start.';

  @override
  String get locationNoFixDetail =>
      'Try again, or carry on: we will pick it up the next time you open the app somewhere with a view of the sky.';

  @override
  String get keepMyNumberLive => 'Keep my number live';

  @override
  String get explainTitle => 'The arithmetic';

  @override
  String get explainSubtitle => 'We show our work. You\'d check it anyway.';

  @override
  String get explainEstimates =>
      'These are estimates from your setup. Log your fills and this gets specific to you — six in ten vans are inside 8% by the fifth fill, and five in six after six weeks.';

  @override
  String get explainWhyThisOne => 'WHY THIS ONE';

  @override
  String explainBinding(String binding) {
    return 'Each of these divides a capacity by a rate. $binding gives the smallest answer, so it is your limit.';
  }

  @override
  String explainCloseCall(String names) {
    return 'Each of these divides a capacity by a rate. $names land within the margin of each other, so we will not pretend to know which one you hit first. Logging a few fills separates them.';
  }

  @override
  String explainHeadroom(String resource, String duration, String days) {
    return 'Next is $resource at $duration — $days days of headroom you are not using.';
  }

  @override
  String explainListAnd(String items, String last) {
    return '$items and $last';
  }

  @override
  String explainResourceSemantic(
    String label,
    String days,
    String confidence,
    String cap,
    String rate,
  ) {
    return '$label, $days, $confidence. $cap. $rate';
  }

  @override
  String explainBetween(String low, String high) {
    return 'between $low and $high';
  }

  @override
  String get revealYourAutonomy => 'YOUR AUTONOMY';

  @override
  String revealYouSaid(String guess) {
    return 'YOU SAID $guess';
  }

  @override
  String revealHeroSemantic(String duration) {
    return 'Your autonomy $duration';
  }

  @override
  String revealGapMore(String delta) {
    return 'That\'s $delta more than you thought.';
  }

  @override
  String revealGapLess(String delta) {
    return 'That\'s $delta less than you thought.';
  }

  @override
  String revealGapAtLeastMore(String delta) {
    return 'That\'s at least $delta more than you thought.';
  }

  @override
  String revealGapAtLeastLess(String delta) {
    return 'That\'s at least $delta less than you thought.';
  }

  @override
  String get revealSharpenSolar => 'Sharpen my solar';

  @override
  String get revealSkip => 'Skip to the result';

  @override
  String get revealWhatWouldFixIt => 'So what would fix it?';

  @override
  String get revealWhatWouldFixItHint =>
      'Move your build and watch the number follow';

  @override
  String get tuneTitle => 'What would fix it?';

  @override
  String get tuneSubtitle => 'Move anything. The number follows.';

  @override
  String get tuneDisclaimer =>
      'Nothing here changes your build — it is the same arithmetic run against a van you might have.';

  @override
  String get tuneHowWeGotThis => 'How we got this';

  @override
  String get tuneFreshWater => 'Fresh water';

  @override
  String get tuneGreyWater => 'Grey water';

  @override
  String get tuneGreyTank => 'Grey tank';

  @override
  String get tunePropaneBottles => 'Propane bottles';

  @override
  String get tuneSolar => 'Solar';

  @override
  String get tuneBattery => 'Battery';

  @override
  String tuneWatts(String value) {
    return '$value W';
  }

  @override
  String tuneAmpHours(String value) {
    return '$value Ah';
  }

  @override
  String get confirmedTitle => 'You\'re in. The trial has started.';

  @override
  String get confirmedTrialEndsPrefix => 'Your trial ends on ';

  @override
  String get confirmedRemindSuffix =>
      '. Cancel any time in your store\'s subscription settings.';

  @override
  String get confirmedLogFirstPrefix =>
      'One thing to do first: log your current water level. That’s what turns our estimate into ';

  @override
  String get confirmedYour => 'your';

  @override
  String get confirmedNumberSuffix => ' number.';

  @override
  String get confirmedLogMyLevels => 'Log my levels';

  @override
  String get confirmedLater => 'I\'ll do it later';

  @override
  String get logActionFillWater => 'Filled fresh water';

  @override
  String get logActionDumpGrey => 'Dumped grey';

  @override
  String get logActionFillPropane => 'Topped up propane';

  @override
  String get logActionShorePower => 'On shore power';

  @override
  String get logConfirmFillWater => 'Fresh water logged.';

  @override
  String get logConfirmDumpGrey => 'Grey dump logged.';

  @override
  String get logConfirmFillPropane => 'Propane logged.';

  @override
  String get logConfirmShorePower => 'Shore power logged.';

  @override
  String get logFullHintWater => 'filled to the top';

  @override
  String get logFullHintGrey => 'emptied completely';

  @override
  String get logFullHintPropane => 'bottles full';

  @override
  String get logFullHintPower => 'battery back to full';

  @override
  String get logModeFilledUp => 'Filled up';

  @override
  String get logModeEmptied => 'Emptied';

  @override
  String get logModeAdded => 'Added';

  @override
  String get logModeDumped => 'Dumped';

  @override
  String get logModeTankReads => 'Tank reads';

  @override
  String get logIt => 'Log it';

  @override
  String get logStepLess => 'Less';

  @override
  String get logStepMore => 'More';

  @override
  String get logExactTitle => 'Exact amount';

  @override
  String get logExactHint => 'Enter an exact amount';

  @override
  String logLevelSemantic(String action) {
    return '$action level';
  }

  @override
  String logPercentSemantic(int percent) {
    return '$percent percent';
  }

  @override
  String logAmountSemantic(String action, String amount) {
    return '$action, $amount';
  }

  @override
  String get modelShiftEyebrow => 'MODEL MATURED';

  @override
  String modelShiftLead(String noun) {
    return 'Your actual $noun is ';
  }

  @override
  String modelShiftRate(String rate) {
    return '$rate/day';
  }

  @override
  String modelShiftMiddle(String prior) {
    return ', not the $prior we assumed. Your number ';
  }

  @override
  String modelShiftGain(String days, String direction) {
    return 'just got $days days $direction';
  }

  @override
  String get modelShiftLonger => 'longer';

  @override
  String get modelShiftShorter => 'shorter';

  @override
  String get modelShiftBody =>
      'We’ve got enough data. Switching from estimates to your actual consumption.';

  @override
  String get modelShiftNounWater => 'water use';

  @override
  String get modelShiftNounGrey => 'grey water production';

  @override
  String get modelShiftNounPower => 'power draw';

  @override
  String get modelShiftNounPropane => 'propane use';

  @override
  String get analyticsTitle => 'Help improve the app';

  @override
  String get analyticsBody =>
      'Off by default. Turning it on sends which screens you reached and roughly how far your setup gets you, in bands rather than exact figures. Never your position, never your logs, never anything that identifies you or your van. You can turn it off again at any time.';

  @override
  String get buildTitle => 'Your build';

  @override
  String get buildSubtitle => 'Move anything. The number follows.';

  @override
  String get buildFreshWater => 'Fresh water';

  @override
  String get buildGreyWater => 'Grey water';

  @override
  String get buildBattery => 'Battery';

  @override
  String get buildSolar => 'Solar';

  @override
  String buildAmpHours(String value) {
    return '$value Ah';
  }

  @override
  String buildWatts(String value) {
    return '$value W';
  }

  @override
  String get buildCrew => 'Crew';

  @override
  String get buildCrewSolo => 'Solo';

  @override
  String get buildCrewTwo => 'Two';

  @override
  String get buildCrewTwoKids => 'Two + kids';

  @override
  String get buildSave => 'Save to my build';

  @override
  String get buildDiscard => 'Discard';

  @override
  String get buildShare => 'Share my setup';

  @override
  String get shareEmpty => 'Working out how long my van lasts off-grid.';

  @override
  String shareFresh(String amount) {
    return '$amount fresh';
  }

  @override
  String shareGrey(String amount) {
    return '$amount grey';
  }

  @override
  String shareSolar(String watts) {
    return '$watts W solar';
  }

  @override
  String get buildOfflineMaps => 'Offline maps & storage';

  @override
  String get buildSubscription => 'Subscription';

  @override
  String get buildDiagnostics => 'Diagnostics';

  @override
  String get notifyHeading => 'NOTIFICATIONS';

  @override
  String get notifyVanLabel => 'Your van';

  @override
  String get notifyVanDetail =>
      'Tanks, power and the forecast — only when something is about to change what you can do. Worked out on this phone, so they arrive with no signal.';

  @override
  String get notifySilent => 'Off. We will not notify you about anything.';

  @override
  String notifyQuietHours(String from, String until, int cap) {
    return 'Nothing is ever sent between $from:00 and $until:00, and never more than $cap in a week. Turn both off and we say nothing at all.';
  }

  @override
  String get notifyOngoingLabel => 'Keep the number in the shade';

  @override
  String get notifyOngoingDetail =>
      'A silent, permanent notification showing your autonomy. It never makes a sound and never counts toward the weekly cap.';

  @override
  String get notifyObserveLabel => 'Let the app notice where I am';

  @override
  String get notifyObserveDetail =>
      'One position fix each time you open the app, used to work out which days you drove. Nothing is sent anywhere.';

  @override
  String get whatIfWouldBe => 'WOULD BE';

  @override
  String whatIfNoChange(String resource) {
    return 'Doesn’t move it — $resource still runs out first.';
  }

  @override
  String whatIfLimit(String resource, String days) {
    return '$resource is the limit · $days';
  }

  @override
  String get factCost => 'Cost';

  @override
  String get factAccess => 'Access';

  @override
  String get factFitting => 'Fitting';

  @override
  String get factWaterPressure => 'Water pressure';

  @override
  String get factOperator => 'Operator';

  @override
  String get factHeightBarrier => 'Height barrier';

  @override
  String get factNotKnown => 'Not known';

  @override
  String get disagreementTitle => 'Reports disagree';

  @override
  String disagreementCount(int count, String verdict) {
    return '$count × $verdict';
  }

  @override
  String disagreementBodyNoConsensus(String counts) {
    return '$counts. Nothing here is settled.';
  }

  @override
  String disagreementBody(String counts, String verdict) {
    return '$counts. Nothing here is settled — the most recent report said $verdict.';
  }

  @override
  String get verdictWorking => 'working';

  @override
  String get verdictBlocked => 'blocked';

  @override
  String get verdictClosed => 'closed for good';

  @override
  String get verdictPriceChanged => 'price changed';

  @override
  String get verdictBarrierWrong => 'barrier height wrong';

  @override
  String get verdictMoved => 'moved';

  @override
  String get verdictBroken => 'broken';

  @override
  String get reportSheetTitle => 'What is wrong?';

  @override
  String get reportSheetNoteHint => 'Anything else? (optional)';

  @override
  String get reportSheetAddPhoto => 'Add a photo';

  @override
  String get reportSheetPhotoAttached => 'Photo attached · remove';

  @override
  String get reportSheetSubmit => 'Send report';

  @override
  String reportSheetPhotoRejected(String reason) {
    return 'Photo not usable: $reason';
  }

  @override
  String get reportSheetThanks => 'Reported — thank you';

  @override
  String get reportSheetRateLimited =>
      'That is a lot of reports. Try again shortly.';

  @override
  String get detailOwnPhotoNote =>
      'Your photo. Stored on this phone, not shared.';

  @override
  String get directions => 'Directions';

  @override
  String get details => 'Details';

  @override
  String get detailConfirm => 'Confirm';

  @override
  String get detailConfirmed => 'Confirmed';

  @override
  String get detailReportProblem => 'Report a problem';

  @override
  String get detailConfirmThanks => 'Confirmed — thank you';

  @override
  String get detailConfirmFailed => 'That did not save. Try again.';

  @override
  String get detailLoadFailedTitle => 'Could not load this stop';

  @override
  String get detailLoadFailedBody =>
      'The read failed — the stop may still be on this phone. Go back and try again.';

  @override
  String get detailConfirmRateLimited =>
      'That is a lot of confirmations. Try again shortly.';

  @override
  String noMapsApp(String coordinate) {
    return 'No maps app — $coordinate';
  }

  @override
  String noMapsAppCopied(String coordinate) {
    return 'No maps app — $coordinate copied';
  }

  @override
  String get detailAttribution =>
      'Data © OpenStreetMap contributors, ODbL. Community reports are from people who stood here.';

  @override
  String get detailMissingTitle => 'Stop not downloaded';

  @override
  String get detailMissingBody =>
      'This stop is not in any region on this phone. Download the region it is in and it will be here, with no signal.';

  @override
  String get nearestWater => 'Nearest fresh water';

  @override
  String get nearestGrey => 'Nearest grey dump';

  @override
  String get nearestPropane => 'Nearest propane';

  @override
  String get nearestHookup => 'Nearest hook-up';

  @override
  String get nearestNoLocation => 'Add your location to see stops near you';

  @override
  String get nearestNoStops => 'No stops cached for this area yet';

  @override
  String nearestBest(String name, int minutes) {
    return '$name · $minutes min detour';
  }

  @override
  String get listEmptyNoLocationTitle => 'No location yet';

  @override
  String get listEmptyNoLocationBody =>
      'Stops are ranked by how far they take you off your route, so this needs to know where you are.';

  @override
  String get listEmptyNoTilesTitle => 'No map in this build';

  @override
  String get listEmptyNoTilesBody =>
      'This build has no tile source configured, so stops can be listed but not drawn. The ranking still works.';

  @override
  String get listEmptyNoDataTitle => 'Nothing downloaded here';

  @override
  String get listEmptyNoDataBody =>
      'No stops have been downloaded for this area. Download a region to use it offline — and stops you log become part of the map.';

  @override
  String listSemanticDetour(int minutes) {
    return '$minutes minute detour';
  }

  @override
  String get listSemanticEstimated => 'estimated';

  @override
  String listSemanticKilometres(int km) {
    return '$km kilometres away';
  }

  @override
  String get listSemanticBlocked => 'reported blocked';

  @override
  String minutesShort(int minutes) {
    return '$minutes min';
  }

  @override
  String kilometresShort(int km) {
    return '$km km';
  }

  @override
  String kilometresApprox(int km) {
    return '~$km km';
  }

  @override
  String freshnessBlocked(String ago) {
    return 'Reported blocked $ago';
  }

  @override
  String freshnessVans(int count, String ago) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Confirmed by $count vans · last $ago',
      one: 'Confirmed by 1 van · $ago',
    );
    return '$_temp0';
  }

  @override
  String freshnessConfirmed(String ago) {
    return 'Last confirmed $ago';
  }

  @override
  String agoMonths(int count) {
    return '$count months ago';
  }

  @override
  String agoWeeks(int count) {
    return '$count weeks ago';
  }

  @override
  String agoDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days ago',
      one: '1 day ago',
    );
    return '$_temp0';
  }

  @override
  String agoHours(int count) {
    return '$count h ago';
  }

  @override
  String get agoJustNow => 'just now';

  @override
  String cardDetour(int minutes) {
    return '$minutes min detour';
  }

  @override
  String cardDetourEstimated(int minutes) {
    return '~$minutes min detour, estimated';
  }

  @override
  String get chipPotableWater => 'Potable water';

  @override
  String get chipBlack => 'Black';

  @override
  String get chipLpg => 'LPG';

  @override
  String get chipShorePower => 'Shore power';

  @override
  String chipHeightLimit(String height) {
    return '$height limit';
  }

  @override
  String get chipHeightUnknown => 'Height unknown';

  @override
  String get back => 'Back';

  @override
  String get forecastTitle => 'Next 7 days';

  @override
  String get forecastPlanEyebrow => 'THE PLAN';

  @override
  String get forecastEmpty =>
      'No plan can be drawn yet — log a level or two and come back.';

  @override
  String get forecastLive => 'Live forecast.';

  @override
  String forecastLiveKnown(String age) {
    return 'Updated $age.';
  }

  @override
  String get forecastCached => 'Cached forecast.';

  @override
  String forecastCachedKnown(String age) {
    return 'Last updated $age — no connection since.';
  }

  @override
  String get forecastClimatology => 'No forecast for part of this week.';

  @override
  String get forecastClimatologyKnown =>
      'Using the seasonal average for where you are.';

  @override
  String get today => 'Today';

  @override
  String get tomorrow => 'Tomorrow';

  @override
  String forecastDaySemantic(
    String when,
    String limitedBy,
    String remaining,
    String weather,
  ) {
    return '$when, limited by $limitedBy, $remaining left, $weather';
  }

  @override
  String forecastBand(String low, String high) {
    return '$low–$high';
  }

  @override
  String forecastActions(String actions) {
    return '$actions.';
  }

  @override
  String get weatherTypicalSun => 'typical sun';

  @override
  String weatherSunHours(String value) {
    return '$value sun-h';
  }

  @override
  String weatherCelsius(String value) {
    return '$value °C';
  }

  @override
  String get rungForecast => 'forecast';

  @override
  String get rungCached => 'cached';

  @override
  String get rungSeasonal => 'seasonal';

  @override
  String get rungNoData => 'no data';

  @override
  String get spokenFreshWater => 'fresh water';

  @override
  String get spokenGreyWater => 'grey water';

  @override
  String get spokenPower => 'power';

  @override
  String get spokenPropane => 'propane';

  @override
  String get spokenBattery => 'the battery';

  @override
  String whyRunsOutFirst(String resource) {
    return '$resource runs out first on this day.';
  }

  @override
  String whyRange(String low, String high, String basis) {
    return 'Between $low and $high at this rate — $basis.';
  }

  @override
  String get whyBasisToday => 'today’s weather is the best known';

  @override
  String whyBasisDay(int day) {
    return 'day $day of the forecast';
  }

  @override
  String caveatAssumingFull(String resources) {
    return 'Assuming full tanks — nothing logged for $resources yet. Log a level and this plan becomes a measurement instead of an assumption.';
  }

  @override
  String caveatList(String items, String last) {
    return '$items and $last';
  }

  @override
  String get diagnosticsTitle => 'Diagnostics';

  @override
  String get clockSkewWhat => 'Your phone\'s clock has moved.';

  @override
  String clockSkewKnown(String duration) {
    return 'Some of your logs are dated $duration in the future, so times in the app may be wrong until it catches up. Your levels and totals are unaffected.';
  }

  @override
  String durationDays(int count) {
    return '$count days';
  }

  @override
  String durationHours(int count) {
    return '$count hours';
  }

  @override
  String get diagnosticsRecentErrors => 'RECENT ERRORS';

  @override
  String get diagnosticsNoErrors => 'Nothing has gone wrong this session.';

  @override
  String get diagnosticsBreadcrumbs => 'BREADCRUMBS';

  @override
  String get diagnosticsNoBreadcrumbs => 'Nothing recorded yet.';

  @override
  String get diagnosticsExport => 'Export support bundle';

  @override
  String get diagnosticsExportHint =>
      'Opens the share sheet with a plain-text report. It contains no location data.';

  @override
  String get diagnosticsExportNoDb =>
      'Nothing to export — the database could not be opened on this launch.';

  @override
  String get diagnosticsExportFailed =>
      'Could not build the bundle. Try again.';

  @override
  String get diagnosticsBundleNote =>
      'The bundle lists counts, versions and error messages. It never contains your positions, your log contents, or your email.';

  @override
  String get recent => 'RECENT';

  @override
  String get last14Days => 'LAST 14 DAYS';

  @override
  String get yourLog => 'Your log';

  @override
  String get worksOffline => 'works offline · syncs later';

  @override
  String get opensAmountEntry => 'Opens amount entry';

  @override
  String get filterAll => 'All';

  @override
  String get filterFresh => 'Fresh';

  @override
  String get logEmptyFilteredTitle => 'Nothing here yet';

  @override
  String get logEmptyTitle => 'No entries yet';

  @override
  String get logEmptyFilteredBody =>
      'Nothing logged for this resource. Other resources may have entries.';

  @override
  String get logEmptyBody =>
      'Your number is an estimate from your setup until you log a fill or a dump. The first one is the one that teaches the model the most.';

  @override
  String get logLoadFailedWhat => 'Your log could not be loaded.';

  @override
  String get logLoadFailedKnown =>
      'Your entries are still saved on this phone — restart the app to try again.';

  @override
  String logReads(String amount) {
    return 'reads $amount';
  }

  @override
  String get logWaitingToSync => 'waiting to sync';

  @override
  String get logRowFresh => 'Fresh water';

  @override
  String get logRowGrey => 'Grey water';

  @override
  String get logRowPropane => 'Propane';

  @override
  String get logRowPower => 'Power';

  @override
  String get undoFailed => 'Couldn’t restore that entry.';

  @override
  String get recentUnavailable =>
      'Couldn’t load recent entries. They are still saved on this phone.';

  @override
  String get resourceNoEntries => 'No entries for this resource yet.';

  @override
  String percentAccurate(int percent) {
    return '$percent% accurate';
  }

  @override
  String modelAccurateSemantic(int percent) {
    return 'model $percent percent accurate';
  }

  @override
  String vsEstimate(String delta) {
    return '$delta% vs. est.';
  }

  @override
  String get chartCaptionMeasured =>
      'Bars are what you used. The dashed line is what we estimated.';

  @override
  String get chartCaptionEstimated =>
      'Nothing logged in this window yet — the dashed line is our estimate for your setup.';

  @override
  String get confidenceEstimated => 'estimated from your setup';

  @override
  String get confidenceLearning => 'learning from your logs';

  @override
  String get confidenceMeasured => 'measured from your logs';

  @override
  String get unitSpokenLitres => 'litres';

  @override
  String get unitSpokenGallons => 'gallons';

  @override
  String get unitSpokenKilograms => 'kilograms';

  @override
  String get unitSpokenPounds => 'pounds';

  @override
  String get unitSpokenWattHours => 'watt-hours';

  @override
  String get breakdownShowers => 'showers';

  @override
  String get breakdownDishes => 'dishes';

  @override
  String get breakdownDrinkingCooking => 'drinking + cooking';

  @override
  String get breakdownHygiene => 'hygiene';

  @override
  String get breakdownDog => 'dog';

  @override
  String get breakdownShowerDishesHygiene => 'shower + dishes + hygiene';

  @override
  String get breakdownCaptured => 'captured';

  @override
  String get breakdownGenerated => 'generated';

  @override
  String get breakdownLoad => 'load';

  @override
  String get breakdownSolar => 'solar';

  @override
  String get breakdownAlternator => 'alternator';

  @override
  String get breakdownFridge => 'fridge';

  @override
  String get breakdownDevices => 'devices';

  @override
  String get breakdownWaterPump => 'water pump';

  @override
  String get breakdownHeaterFan => 'heater fan';

  @override
  String get breakdownInverterIdle => 'inverter idle';

  @override
  String get breakdownParasitic => 'parasitic';

  @override
  String get breakdownCooking => 'cooking';

  @override
  String get breakdownHeating => 'heating';

  @override
  String get downloadsLoadFailedWhat => 'Your downloads could not be listed.';

  @override
  String get downloadsLoadFailedKnown =>
      'The maps themselves are still on this phone.';

  @override
  String get deleteRegionFailed =>
      'Could not delete that download. It is still on this phone.';

  @override
  String get nearestUnavailable => 'Couldn’t check nearby stops';

  @override
  String get stopsLoadFailed =>
      'Couldn’t load stops. Your downloads are still on this phone.';

  @override
  String get reportSheetFailed =>
      'Couldn’t send the report. Your note and photo are still here — try again.';

  @override
  String get reportSheetPhotoFailed => 'Couldn’t attach the photo.';

  @override
  String get verdictOther => 'a change';

  @override
  String get photoConsent =>
      'Photos are stored on this phone only. Location and camera information is removed before the photo is saved, and nothing is uploaded or shown to anyone else.';

  @override
  String get dwellPromptArrived =>
      'Settled in. A quick tank check now makes the next few days more accurate.';

  @override
  String get dwellPromptDeparted =>
      'On the move again. What you used while you were parked is the most useful thing you can tell us.';

  @override
  String get dwellPromptLogLevels => 'Log levels';

  @override
  String get dwellPromptLogFillDump => 'Log a fill or dump';

  @override
  String get dwellPromptNotNow => 'Not now';

  @override
  String get dwellPromptStopAsking => 'Stop asking';

  @override
  String get dwellStopTitle => 'Stop these check-ins?';

  @override
  String get dwellStopBody =>
      'The app will stop noticing when you’ve parked and won’t suggest logging again. You can turn it back on any time from the Build tab’s notification settings.';

  @override
  String get dwellStopCancel => 'Keep them';

  @override
  String get dwellStopDone =>
      'Check-ins are off. Turn them back on any time from the Build tab.';

  @override
  String get dwellStopFailed => 'Couldn’t save that. Check-ins are still on.';
}
// x
