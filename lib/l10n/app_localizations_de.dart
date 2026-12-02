// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class LDe extends L {
  LDe([String locale = 'de']) : super(locale);

  @override
  String get appTitle => 'Vantera';

  @override
  String get autonomyEyebrow => 'NETZUNABHÄNGIG FÜR';

  @override
  String lastUpdated(String date) {
    return 'paused · zuletzt aktualisiert $date';
  }

  @override
  String get notUpdating => 'pausiert';

  @override
  String get logCtaEmpty =>
      'Noch nichts protokolliert.Schätzungen, bis Sie eine Füllung protokollieren.';

  @override
  String logCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count Einträge protokolliert · Modellgenauigkeit verbessert sich',
      one: '1 Eintrag protokolliert · Modellgenauigkeit verbessert sich',
    );
    return '$_temp0';
  }

  @override
  String get logAFillOrDump => 'Eine Füllung oder einen Dump protokollieren';

  @override
  String get sevenDayPlan => 'Sieben-Tage-Plan';

  @override
  String get sevenDayPlanHint => 'Öffnet den vollständigen Plan';

  @override
  String get solarUnavailable => 'Solarprognosenicht verfügbar.';

  @override
  String get solarUnavailableKnown =>
      'Verwendet den typischen Ertrag Ihres Setups.';

  @override
  String get syncedNoForecast =>
      'Synchronisiert.Sonnenprognose immer noch nicht verfügbar.';

  @override
  String failureOffline(String feature) {
    return '$feature offline nicht verfügbar.';
  }

  @override
  String failureStorageFull(String feature) {
    return 'Ihr Telefon hat keinen Speicherplatz mehr, daher kann $feature nicht gespeichert werden.';
  }

  @override
  String failureClockSkew(String feature) {
    return 'Die Uhr Ihres Telefons hat sich geändert, daher wurde $feature neu berechnet.';
  }

  @override
  String failurePermissionRevoked(String feature) {
    return '$feature benötigt eine Berechtigung, die deaktiviert wurde.';
  }

  @override
  String failureDatabaseCorrupt(String feature) {
    return '$feature couldn\'t be opened — restart the app, and contact support if it happens again.';
  }

  @override
  String failureMigrationFailed(String feature) {
    return '$feature couldn\'t be updated — restart the app, and contact support if it happens again.';
  }

  @override
  String failureUnavailable(String feature) {
    return '${feature}nicht verfügbar.';
  }

  @override
  String get retry => 'Erneut versuchen';

  @override
  String get online => 'Online';

  @override
  String offlineWith(String detail) {
    return 'Offline.$detail';
  }

  @override
  String get allSynced => 'ALLE SYNCED';

  @override
  String toSync(int count) {
    return '$count TO SYNC';
  }

  @override
  String paywallSetUp(String rig) {
    return '$rig – einrichten';
  }

  @override
  String paywallWelcomeBack(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Willkommen zurück – Ihre $count-Protokolle und Ihr Modell sind genau dort, wo Sie sie verlassen habensie.',
      one:
          'Willkommen zurück – Ihr 1-Protokoll und Ihr Modell sind genau dort, wo Sie sie verlassen haben.',
    );
    return '$_temp0';
  }

  @override
  String paywallHeadline(String duration) {
    return 'Du bist bei $duration – heute.';
  }

  @override
  String get paywallPromise =>
      'Das ändert sich mit dem Wetter und mit jeder Füllung, die du protokollierst.Vantera hält es richtig und nennt die Stopps, die Sie machen müssen, bevor Sie leer ausgehen.';

  @override
  String get gateEyebrow => 'NUR FÜR ABONNENTEN';

  @override
  String get gateUnlock => 'See plans →';

  @override
  String get gateKeepsYourData =>
      'Kostenlose Testversion für neue Abonnenten.Sie können jederzeit kündigen – Ihre Protokolle bleiben in jedem Fall auf diesem Telefon.';

  @override
  String get gateLogTitle => 'Hier wird die Nummer zu Ihnen.';

  @override
  String get gateLogBody =>
      'Jedes Füllen und Entleeren Ihres Protokolls lehrt das Modell dieses Transporters – Ihre Duschen, Ihren Kühlschrank.Ohne sie verwenden wir den Durchschnittswert von jemand anderem.';

  @override
  String get gateMapTitle =>
      'Wasser, Müll und Propangas auf der Straße, auf der Sie sich bereits befinden.';

  @override
  String get gateMapBody =>
      'Haltestellen werden nach dem gefiltert, was Ihr Transporter tatsächlich zurücklegt, und nach Umweg sortiert, auf dem Telefon gespeichert – sodass die Karte auch im Tal ohne Signal funktioniert.';

  @override
  String get gateBuildTitle =>
      'Wechseln Sie den Transporter, bevor Sie dafür Geld ausgeben.';

  @override
  String get gateBuildBody =>
      'Bewegen Sie den Tank, die Batterie oder das Array undBeobachten Sie die Tagesantwort – die gleiche Arithmetik wie Ihre Live-Nummer.Hier ist es günstiger, es herauszufinden als in einer Werkstatt.';

  @override
  String get gateForecastTitle =>
      'Erkennen Sie den Tag, an dem Ihnen die Energie ausgeht.Im Voraus.';

  @override
  String get gateForecastBody =>
      'Sieben Tage Sonne, Wetter und Eigenbedarf, Stunde für Stunde simuliert.Es benennt den Tag, die Sache, die zur Neige geht, und die Haltestelle, die zuerst eingelegt werden muss.';

  @override
  String get gateHomeTitle => 'Ihre Nummer, live.';

  @override
  String get gateHomeBody =>
      'Das ist Ihr Transporter hinter der Unschärfe – Ihre Tanks, Ihre Batterie, das Wetter an Ihrem Aufenthaltsort, das jeden Tag neu berechnet wird.Es ist real;Es läuft einfach noch nicht.';

  @override
  String get gateResourceTitle => 'Die ganze Geschichte an einem Tank.';

  @override
  String get gateResourceBody =>
      'Was es enthält, was Sie tatsächlich verwenden, wie sicher wir sind und den Trend bei jeder Füllung, die Sie protokolliert haben.';

  @override
  String get gateServiceTitle => 'Alles, was Sie über diesen Stopp wissen.';

  @override
  String get gateServiceBody =>
      'Was es braucht, was es kostet, wann jemand es zuletzt als funktionsfähig empfunden hat und wie weit es wirklich von Ihrer Route entfernt ist.';

  @override
  String get gateRegionsTitle =>
      'Nehmen Sie die Karte mit, wo kein Signal ist.';

  @override
  String get gateRegionsBody =>
      'Laden Sie eine Region herunter – Kacheln, Stopps und Vorhersage – und jeder Bildschirm funktioniert weiterder Fähre und am anderen Ende der Strecke.Sie wählen, was gespeichert wird, und sehen, was es kostet.';

  @override
  String get gateMyData => 'Meine Daten exportieren oder löschen';

  @override
  String get accountTitle => 'Ihre Daten';

  @override
  String get paywallClose => 'Schließen';

  @override
  String get paywallCloseHint =>
      'Das Angebot wird abgelehnt.Die App erledigt nichts mehr für Sie;Es wird nichts gelöscht und Sie können immer noch alles exportieren.';

  @override
  String guessGapTitle(String delta) {
    return 'Sie waren $delta raus.';
  }

  @override
  String guessGap(String guess, String actual) {
    return 'Sie haben $guess erraten.Du bist bei $actual.Diese Lücke schließt sich jedes Mal, wenn Sie eine Füllung protokollieren.';
  }

  @override
  String get tuneDiscoveryTitle => 'Das haben Sie selbst herausgefunden.';

  @override
  String tuneDiscovery(String control, String value, String duration) {
    return '$control bei $value bringt Sie zu $duration.';
  }

  @override
  String get variantPersonal =>
      'Das ist die Nummer Ihres Lieferwagens, keine Faustregel.';

  @override
  String get variantLoss =>
      'Ohne Abonnement ist es ein Screenshot – eingefroren an dem Tag, an dem Sie anhalten.Ihre Protokolle bleiben in jedem Fall Ihnen.';

  @override
  String get variantSocial =>
      'Jedes Mal, wenn Sie eine Füllung protokollieren, wird es schärfer.Unser Durchschnitt wird das nie tun.';

  @override
  String calibrationFills(int count, String resource) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count MEHR FÜLLUNGEN UND IHRE $resource-RATE KANN GEMESSEN, NICHT GESCHÄTZT WERDEN',
      one:
          'EINE MEHR FÜLLUNG UND IHRE $resource-RATE KANN GEMESSEN, NICHT GESCHÄTZT WERDEN',
    );
    return '$_temp0';
  }

  @override
  String get paywallSeePlans => 'Sehen Sie sich den Preis an→';

  @override
  String get paywallAboveCtaHeadline =>
      'Get your first perfect overnight in 7 days';

  @override
  String get paywallAboveCtaBullet1 => 'Know your limit daily';

  @override
  String get paywallAboveCtaBullet2 => 'Stops on your route';

  @override
  String get paywallAboveCtaBullet3 => 'Works with no signal';

  @override
  String get trialTimelineEyebrow =>
      'SO FUNKTIONIERT DIE KOSTENLOSE TESTVERSION';

  @override
  String get trialTodayWhen => 'Heute';

  @override
  String trialTodayWhat(String offer) {
    return '$offer beginnt jetzt.Alles wird entsperrt, und Ihnen werden keine Kosten berechnet.';
  }

  @override
  String get trialEndsWhen => 'Dann';

  @override
  String get trialEndsWhat =>
      'Es verlängert sich zum oben genannten Preis, es sei denn, Sie kündigen – zwei Fingertipps in den Einstellungen.';

  @override
  String get benefitsEyebrow => 'WAS SIE ERHALTEN';

  @override
  String get benefitLearnsTitle =>
      'Es wird zu Ihrem Van, nicht zu einem durchschnittlichen';

  @override
  String get benefitLearnsBody =>
      'Ihr erster Eintrag verschiebt die Nummer mehr als jeder andere;Jede Füllung danach tauscht unsere Schätzung gegen Ihre Duschen, Ihren Kühlschrank, Ihren Winter ein.';

  @override
  String get benefitLiveTitle => 'Eine Zahl, die mit dem Wetter Schritt hält';

  @override
  String get benefitLiveBody =>
      'wird jeden Tag anhand des Wetters neu berechnet, an dem Sie sich tatsächlich befinden, nicht an dem Ort, an dem Sie aufgebrochen sind';

  @override
  String get benefitPlanTitle => 'Die Woche, bevor es passiert';

  @override
  String get benefitPlanBody =>
      'Sieben Tage werden Stunde für Stunde simuliert: Welcher Tag Ihnen ausgeht und was zuerst ausgeht';

  @override
  String get benefitWaterTitle => 'Wasser, Müll und Propan anIhre Route';

  @override
  String get benefitWaterBody =>
      'Haltestellen gefiltert nach dem, was Ihr Van nimmt, nach Umweg geordnet, auf dem Telefon gespeichert';

  @override
  String get benefitOfflineTitle => 'Funktioniert ohne Signal';

  @override
  String get benefitOfflineBody =>
      'Laden Sie eine Region herunter und jeder Bildschirm wird weiterhin offline auf diesem Telefon berechnet';

  @override
  String get planAnnual => 'JÄHRLICH';

  @override
  String get planMonthly => 'MONATLICH';

  @override
  String get bestValue => 'BESTEWERT';

  @override
  String get periodYear => 'Jahr';

  @override
  String get periodMonth => 'Monat';

  @override
  String planPerYear(String price) {
    return '$price / Jahr';
  }

  @override
  String planPerMonth(String price) {
    return '$price / Monat';
  }

  @override
  String planIntroThen(String offer, String price) {
    return '$offer, dann $price';
  }

  @override
  String planPerMonthBilledYearly(String perMonth) {
    return '$perMonth/Monat, jährliche Abrechnung';
  }

  @override
  String planPerMonthSaving(String perMonth, int percent) {
    return '$perMonth/Monat, jährliche Abrechnung – $percent % weniger als monatlich';
  }

  @override
  String autoRenewIntro(String offer, String price) {
    return '$offer, dann $price.Verlängert sich automatisch bis zur Kündigung.Kündigen Sie jederzeit in den Einstellungen, mindestens 24 Stunden vor der Verlängerung.';
  }

  @override
  String autoRenew(String price) {
    return '$price.Verlängert sich automatisch bis zur Kündigung.Sie können jederzeit in den Einstellungen kündigen, mindestens 24 Stunden vor der Verlängerung.';
  }

  @override
  String get checkingPrices => 'Preise im Shop prüfen…';

  @override
  String get priceUnreachable =>
      'Der Shop ist nicht erreichbar, daher können wir Ihnen den Preis, der Ihnen berechnet wird, nicht anzeigen.Versuchen Sie es erneut, wenn Sie ein Signal haben.';

  @override
  String get buying => 'Einen Moment…';

  @override
  String get checkingPrice => 'Preis prüfen…';

  @override
  String get priceUnavailable => 'Preis nicht verfügbar';

  @override
  String get priceUnavailableHint =>
      'Nicht verfügbar, bis das Geschäft den Preis bestätigt';

  @override
  String startFree(String offer) {
    return 'Starten $offer';
  }

  @override
  String subscribeFor(String price) {
    return 'Abonnieren – $price';
  }

  @override
  String get noChargeToday =>
      'Heute keine Gebühr.Der Abbruch ist jederzeit in den Einstellungen möglich.';

  @override
  String get restorePurchases => 'Käufe wiederherstellen';

  @override
  String get restoring => 'Im Shop nachfragen…';

  @override
  String get terms => 'Nutzungsbedingungen';

  @override
  String get privacy => 'Datenschutz';

  @override
  String couldNotOpen(String url) {
    return 'Konnte nicht geöffnet werden $url';
  }

  @override
  String get storeNoConnectionPurchase =>
      'Keine Verbindung zum Shop.Es wurde nichts berechnet.';

  @override
  String get storeFailedPurchase =>
      'Der Shop konnte dies nicht abschließen.Es wurde nichts berechnet.';

  @override
  String get storePurchasePending =>
      'Ihr Kauf wartet auf die Genehmigung.Alles wird automatisch entsperrt, sobald es genehmigt wurde.';

  @override
  String get restored => 'Wiederhergestellt.Sie sind fertig.';

  @override
  String get nothingToRestore =>
      'Auf diesem Store-Konto kann nichts wiederhergestellt werden.';

  @override
  String get storeNoConnectionRestore =>
      'Keine Verbindung zum Store.Versuchen Sie es erneut, wenn Sie ein Signal haben.';

  @override
  String get storeFailedRestore =>
      'Der Shop konnte das nicht überprüfen.Versuchen Sie es in Kürze noch einmal.';

  @override
  String trialEndsOn(String date) {
    return 'Ihre Testversion endet am $date.';
  }

  @override
  String get sinceYouStarted => 'Seit Sie begonnen haben';

  @override
  String fillsLogged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Fills- und Dump-Protokollierung',
      one: 'Fill- oder Dump-Protokollierung',
    );
    return '$_temp0';
  }

  @override
  String yourRealUse(String resource, String confidence) {
    return '$resource – Ihr tatsächlicher Nutzen,$confidence';
  }

  @override
  String perDay(String amount) {
    return '$amount/Tag';
  }

  @override
  String get modelAccuracy =>
      'Modellgenauigkeit, gemessen an Ihren eigenen Protokollen';

  @override
  String get nothingToDo => 'Nichts zu tun, wenn Sie fortfahren möchten.';

  @override
  String planStartsOn(String date) {
    return 'Am $date beginnt Ihr Plan.Sie müssen nichts tun, wenn Sie fortfahren möchten.';
  }

  @override
  String get soundsGood => 'Hört sich gut an';

  @override
  String get managePlan => 'Plan verwalten';

  @override
  String get recoveryEyebrow => 'ETWAS IST FALSCH';

  @override
  String recoveryTitle(String app) {
    return '$app konnte nicht gestartet werden.';
  }

  @override
  String get recoveryBody =>
      'Ihre Protokolle befinden sich noch auf diesem Telefon – die App kann derzeit einfach nicht geöffnet werden.Das Senden des untenstehenden Berichts ist der schnellste Weg, sie zurückzubekommen. Er enthält keine Standortdaten und nichts darüber, wo Sie geparkt haben.';

  @override
  String get recoverySend => 'Senden Sie einen Bericht';

  @override
  String get recoverySendFailed =>
      'Couldn\'t open the share sheet. Try again, or contact support.';

  @override
  String get recoveryStartOver => 'Von vorne beginnen';

  @override
  String get recoveryStartOverWarning =>
      'Wenn Sie von vorne beginnen, werden alle Protokolle, alle heruntergeladenen Regionen und Ihr Van-Setup gelöscht.Es kann nicht rückgängig gemacht werden und Ihr Abonnement ist davon nicht betroffen – stellen Sie es anschließend über die Paywall wieder her.';

  @override
  String get recoveryDeleting => 'Löschen…';

  @override
  String get recoveryConfirmDelete => 'Ja, alles löschen und neu starten';

  @override
  String get cancel => 'Abbrechen';

  @override
  String get recoveryDoneTitle => 'Fertig';

  @override
  String recoveryDoneBody(String app) {
    return 'Schließen Sie $app vollständig und öffnen Sie es erneut, um die Einrichtung abzuschließen.';
  }

  @override
  String get ok => 'OK';

  @override
  String gaugeOpensDetail(String resource) {
    return 'Öffnet$resource im Detail';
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
    return '$weekday $date: nichts protokolliert';
  }

  @override
  String chartEstimatePerDay(String amount, String unit) {
    return 'Geschätzte $amount $unit pro Tag';
  }

  @override
  String chartEmpty(int days) {
    return 'Tägliche Nutzungstabelle.In den letzten $days Tagen wurde nichts protokolliert.';
  }

  @override
  String chartSummary(int days, int measured) {
    return 'Tägliches Nutzungsdiagramm, $days Tage, $measured davon gemessen.';
  }

  @override
  String get quickLog => 'Schnellprotokoll';

  @override
  String get backToActions => 'Zurück zur Aktionsliste';

  @override
  String get undo => 'Rückgängig';

  @override
  String get logNotSaved =>
      'Das wurde nicht gespeichert.Es wurde nichts protokolliert – versuchen Sie es erneut.';

  @override
  String get entryDeleted => 'Eintrag gelöscht.';

  @override
  String get deleteFailed =>
      'Das konnte nicht gelöscht werden.Es befindet sich immer noch in Ihrem Protokoll.';

  @override
  String get delete => 'Löschen';

  @override
  String get keep => 'Behalten';

  @override
  String get keepIt => 'Behalten';

  @override
  String get close => 'Schließen';

  @override
  String get done => 'Fertig';

  @override
  String get dismiss => 'Entlassen';

  @override
  String get deleted => 'Gelöscht.';

  @override
  String get routeNotFoundTitle => 'Dieser Link hat nicht funktioniert';

  @override
  String get routeNotFoundBody =>
      'Er verweist auf eine Stelle, die diese Version der App nicht hat.Mit Ihren Daten stimmt nichts.';

  @override
  String get routeNotFoundAction => 'Gehen Sie zu meinem Van';

  @override
  String get genericErrorTitle => 'Etwas ist schiefgelaufen';

  @override
  String get genericErrorBody =>
      'Dieser Teil der App funktioniert nicht mehr.Normalerweise wird das Problem durch einen Neustart der App behoben.';

  @override
  String get storeManageUnavailable =>
      'Der Store konnte nicht geöffnet werden.Verwalten Sie Ihr Abonnement über die Kontoeinstellungen Ihres Geräts.';

  @override
  String get mapLayersFailed =>
      'Die Karte wurde geladen, die Haltestellen jedoch nicht.';

  @override
  String get stopsNearYou => 'Haltestellen in Ihrer Nähe';

  @override
  String get rankedByDetour => 'Nach Umweg geordnet, nicht nach Entfernung.';

  @override
  String get showMap => 'Karte anzeigen';

  @override
  String get showList => 'Liste anzeigen';

  @override
  String get downloadThisArea => 'Diesen Bereich herunterladen';

  @override
  String get water => 'Wasser';

  @override
  String get grey => 'Grau';

  @override
  String get propane => 'Propan';

  @override
  String get power => 'Strom';

  @override
  String get filterOnRoute => 'Unterwegs';

  @override
  String get filterFree => 'Kostenlos';

  @override
  String get filterHideBlocked => 'Gesperrt ausblenden';

  @override
  String get downloadAreaTitle => 'Diesen Bereich herunterladen';

  @override
  String get downloadEstimating =>
      'Ermitteln Sie, was Sie dafür kosten werden.';

  @override
  String downloadSize(String size) {
    return 'Etwa $size, einschließlich der Haltestellen in diesem Bereich und derPrognose.';
  }

  @override
  String get downloadNoPointSource =>
      'Für diesen Build ist keine Stoppquelle konfiguriert – nur Kartenkacheln und die Vorhersage werden gespeichert.';

  @override
  String get downloadKeepOpen =>
      'Lassen Sie diesen Bildschirm geöffnet.Durch Abbrechen wird alles gelöscht, was bisher heruntergeladen wurde.';

  @override
  String get downloadStart => 'Herunterladen';

  @override
  String get downloadCancel => 'Download abbrechen';

  @override
  String get downloadCancelConfirm =>
      'Stop here? What has come down so far is removed.';

  @override
  String get downloadNeedsArea =>
      'No area to download yet — pan the map or wait for your location.';

  @override
  String downloadProgress(String size, int percent) {
    return '$size · $percent%';
  }

  @override
  String get downloadStageTiles => 'Kartenkacheln…';

  @override
  String get downloadStagePoints => 'Stopps…';

  @override
  String get downloadStageForecast => 'Prognose…';

  @override
  String get downloadStageDone => 'Fertig stellen…';

  @override
  String downloadDone(String size, int stops) {
    return 'Heruntergeladen.$size für $stops Haltestellen – dieser Bereich funktioniert jetzt ohne Signal.';
  }

  @override
  String get downloadFailed =>
      'Der Download wurde nicht abgeschlossen.Was auch immer heruntergeladen wurde, wird auf dem Speicherbildschirm angezeigt und kann gelöscht werden.';

  @override
  String get downloadsTitle => 'Downloads';

  @override
  String get downloadsEmpty =>
      'Es wurde noch nichts heruntergeladen.Laden Sie eine Region von der Karte herunter und es funktioniert ohne Signal – Kacheln, Stopps und die Wettervorhersage zusammen.';

  @override
  String get onThisPhone => 'Auf diesem Telefon';

  @override
  String get interrupted => 'Unterbrochen';

  @override
  String regionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Regionen',
      one: '1 Region',
    );
    return '$_temp0';
  }

  @override
  String stopCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count stoppt',
      one: '1 Stopp',
    );
    return '$_temp0';
  }

  @override
  String estimatedSize(String size) {
    return '$size geschätzt.';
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
    return 'Gibt $size frei.Die Karte und ihre Haltestellen funktionieren in diesem Bereich offline nicht mehr.';
  }

  @override
  String calibrationWithin(String percent) {
    return 'Die Größenschätzungen lagen innerhalb von $percent % der tatsächlichen Größe.';
  }

  @override
  String calibrationUnder(String percent) {
    return 'Die Größenschätzungen lagen um $percent % daneben (Unterschätzung).';
  }

  @override
  String calibrationOver(String percent) {
    return 'Die Größenschätzungen lagen um $percent % daneben (Überschätzung).';
  }

  @override
  String get accountHeading => 'KONTO';

  @override
  String get accountChecking => 'Überprüfen Sie IhrKonto…';

  @override
  String get accountSignedIn =>
      'Angemeldet. Ihre Protokolle werden mit Ihren anderen Geräten synchronisiert.';

  @override
  String get accountNone =>
      'Kein Konto.Alles funktioniert und alles bleibt auf diesem Telefon.Fügen Sie eines nur hinzu, wenn Sie ein zweites Gerät oder einen Weg zurück wünschen, nachdem Sie dieses verloren haben.';

  @override
  String get accountCreate => 'Erstellen Sie ein Konto';

  @override
  String get accountCreateDetail =>
      'Passkey, Apple, Google oder einen E-Mail-Link.Keine Passwörter.';

  @override
  String get accountCreateUnavailable =>
      'In dieser Version noch nicht verfügbar.Alles funktioniert auch ohne – Ihre Daten bleiben auf diesem Telefon.';

  @override
  String get accountSignOut => 'Abmelden';

  @override
  String get accountSignOutDetail =>
      'Behält alle Protokolle auf diesem Telefon.';

  @override
  String get accountExport => 'Meine Daten exportieren';

  @override
  String get accountExportDetail =>
      'Jede Zeile, die diese App enthält, als JSON.';

  @override
  String get accountManage => 'Abonnement verwalten';

  @override
  String get accountManageDetail =>
      'Öffnet den Store.Die Stornierung erfolgt dort, nicht hier.';

  @override
  String get accountDelete => 'Alles löschen';

  @override
  String get accountDeleteDetail =>
      'Konto und alle lokalen Daten.Zuerst exportieren – das ist endgültig.';

  @override
  String get accountSignedInToast => 'Angemeldet. Es wurde nichts verschoben.';

  @override
  String get accountOffline =>
      'Keine Verbindung.Ihre Daten sind hier inzwischen sicher und es wurde nichts geändert.';

  @override
  String get accountFailed =>
      'Das wurde nicht abgeschlossen.Es wurde nichts geändert.';

  @override
  String get deleteAllTitle => 'Alles löschen?';

  @override
  String get deleteAllBody =>
      'Jedes Protokoll, Ihr Van-Profil und Ihr Konto.Dies kann nicht rückgängig gemacht werden und es kann bis zu 30 Tage dauern, bis es auf unserer Seite erledigt ist.';

  @override
  String get coldTitle => 'Wie viele Tage dauert es, bis Sie umziehen müssen?';

  @override
  String get coldBody =>
      'Die meisten Bewohner eines Lieferwagens vermuten es.Du wirst es gleich erfahren.';

  @override
  String get coldCta => 'Meinen Van einrichten';

  @override
  String get coldCtaHint => 'Drei Fragen, dann deine Nummer';

  @override
  String get coldFootnote => 'Etwa eine Minute · kein Konto, keine Karte';

  @override
  String get onboardingContinue => 'Weiter';

  @override
  String get onboardingBack => 'Zurück';

  @override
  String get onboardingReviewEyebrow => 'REVIEW';

  @override
  String onboardingStepEyebrow(int step, int total) {
    return 'SCHRITT $step / $total';
  }

  @override
  String get onboardingReviewSpoken => 'Überprüfen Sie Ihre Antworten';

  @override
  String onboardingStepSpoken(int step, int total) {
    return 'Schritt $step von $total';
  }

  @override
  String onboardingAnnouncement(String step, String title) {
    return '$step.$title';
  }

  @override
  String get rigTitle => 'Welcher Transporter?';

  @override
  String get rigSubtitle =>
      'Wählen Sie Ihr Basisfahrzeug – wir kennen seine Spezifikationen bereits.';

  @override
  String get rigSearchLabel => 'Suchen Sie Transporter nach Marke oder Modell';

  @override
  String get rigSearchHint => 'Suchen Sie Transporter';

  @override
  String get rigNoMatches =>
      'Kein Transporter mit diesem Namen.Geben Sie die technischen Daten unten handschriftlich ein – vier Zahlen auf dem Türschild, und wir behandeln sie als Werksdaten.';

  @override
  String rigRowSemantic(String name, String sub, int position, int total) {
    return '$name, $sub.$position von $total';
  }

  @override
  String get rigManualFigures =>
      'Ihre Zahlen – vergleichen Sie sie mit Ihrem V5C oder Titel';

  @override
  String get rigFactoryData => 'bestätigt anhand der Werksdaten';

  @override
  String rigPayloadLine(String payload, String gvwr) {
    return '$payload der Nutzlast · zulässiges Gesamtgewicht $gvwr';
  }

  @override
  String get rigContinueHintDisabled => 'Wählen Sie zuerst einen Transporter';

  @override
  String get rigContinueHint => 'Geht zu Ihren Systemen';

  @override
  String get rigFieldWheelbase => 'Radstand(mm)';

  @override
  String get rigFieldRoof => 'Dachhöhe (mm)';

  @override
  String get rigFieldKerb => 'Leergewicht (kg)';

  @override
  String get rigFieldGvwr => 'GVWR (kg)';

  @override
  String get rigManualName => 'Mein Transporter';

  @override
  String get rigManualSub => 'manuell eingegeben';

  @override
  String get rigUseTheseSpecs => 'Diese Spezifikationen verwenden';

  @override
  String get rigSpecsSaved =>
      'Spezifikationen gespeichert – werden von nun an als Werksdaten behandelt.';

  @override
  String rigErrorMissing(String field) {
    return 'Geben Sie einen $field ein.';
  }

  @override
  String rigErrorRange(String field, int min, int max, String unit) {
    return '$field sollte zwischen $min und $max liegen.$unit.';
  }

  @override
  String get rigErrorPayload =>
      'Das zulässige Gesamtgewicht (GVWR) muss größer als das Leergewicht sein – andernfalls ist die Nutzlast null oder negativ.';

  @override
  String get rigFieldNameWheelbase => 'Radstand';

  @override
  String get rigFieldNameRoof => 'Dachhöhe';

  @override
  String get rigFieldNameKerb => 'Leergewicht';

  @override
  String get rigFieldNameGvwr => 'GVWR';

  @override
  String get systemsTitle => 'Ihre Systeme';

  @override
  String systemsSubtitle(String rig) {
    return 'Standardwerte sind typisch für einen $rig-Build.Passen Sie sich an Ihre an.';
  }

  @override
  String get systemsContinueHint => 'Geht an die Person, die an Bord ist';

  @override
  String systemsUnitsLabel(String units) {
    return '$units Einheiten';
  }

  @override
  String get systemsWeightTitle => 'Gewicht, alles voll';

  @override
  String systemsWeightValue(String total, String limit) {
    return '$total von $limit';
  }

  @override
  String get systemsWeightNote =>
      'Geschätzt anhand Ihrer Zahlen plus einer typischen Umrechnung.Hier hält Sie nichts davon ab, es zu bauen.';

  @override
  String get systemsFreshWater => 'Frisches Wasser';

  @override
  String get systemsFreshWaterSemantic => 'Frischwasserkapazität';

  @override
  String get systemsGreyTank => 'Grauer Tank';

  @override
  String get systemsGreyTankSemantic => 'Grauer Tankkapazität';

  @override
  String get systemsGreyCassette => 'Kassette';

  @override
  String get systemsGreyBlack => 'Schwarzer Tank';

  @override
  String get systemsGreyNone => 'Keine';

  @override
  String get systemsBattery => 'Freizeitbatterie';

  @override
  String get systemsBatterySemantic => 'Freizeitbatteriekapazität';

  @override
  String systemsBatteryAh(String ah) {
    return '$ah Ah';
  }

  @override
  String systemsBatteryAmpHours(String ah) {
    return '$ah AmpereStunden';
  }

  @override
  String get systemsChemLifepo4 => 'LiFePO₄';

  @override
  String get systemsChemAgm => 'AGM';

  @override
  String get systemsChemLead => 'Blei-Säure';

  @override
  String systemsChemNoteLifepo4(String usable) {
    return 'LiFePO₄ gibt Ihnen ~90 % davon – $usable Ah nutzbar.';
  }

  @override
  String systemsChemNoteAgm(String usable) {
    return 'AGM gibt Ihnen ~50 % davon – $usable Ah nutzbar.';
  }

  @override
  String get systemsChemNoteLead =>
      'Blei-Säure gibt Ihnen~50 % und hasst tiefe Zyklen.';

  @override
  String get systemsSolar => 'Solaranlage';

  @override
  String get systemsSolarSemantic => 'Solaranlagegröße';

  @override
  String systemsSolarW(String watts) {
    return '$watts W';
  }

  @override
  String systemsSolarWatts(String watts) {
    return '$watts Watt';
  }

  @override
  String systemsBottleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Flaschen',
      one: '1 Flasche',
    );
    return '$_temp0';
  }

  @override
  String get systemsHeaterLabel => 'Heizungsbrennstoff';

  @override
  String get systemsHeaterDiesel => 'Diesel';

  @override
  String get systemsHeaterPropane => 'Propan';

  @override
  String get systemsHeaterNote =>
      'Eine Dieselheizung verbraucht immer noch Strom für ihren Ventilator – sie berührt Ihre Flaschen einfach nie.';

  @override
  String get widgetPromptEyebrow => 'IHRE NUMMER, AUSSERHALB DERAPP';

  @override
  String get widgetPromptTitle => 'Legen Sie es auf Ihren Startbildschirm.';

  @override
  String get widgetPromptIos =>
      'Berühren und halten Sie Ihren Startbildschirm, tippen Sie auf Bearbeiten, dann Widget hinzufügen – und suchen Sie nach Vantera.';

  @override
  String get widgetPromptAndroid =>
      'Berühren und halten Sie Ihren Startbildschirm, tippen Sie auf Widgets und suchen Sie dann nach Vantera.';

  @override
  String get widgetPromptDismiss => 'Verstanden';

  @override
  String get payoffEyebrow => 'DEINE ECHTEN LEVEL';

  @override
  String payoffChange(String from, String to) {
    return '$from →$to';
  }

  @override
  String get payoffBody =>
      'Das ist der heutige Plan mit den Levels, die Sie gerade protokolliert haben, statt mit vollen Tanks.Der Rest wird immer noch als voll angesehen, bis Sie sie protokollieren.';

  @override
  String get heroDeltaYesterday => 'SINCE YESTERDAY';

  @override
  String heroDeltaDaysAgo(int days) {
    return 'SEIT $days TAGE VOR';
  }

  @override
  String heroDeltaGain(String hours) {
    return '+$hours';
  }

  @override
  String heroDeltaLoss(String hours) {
    return '−$hours';
  }

  @override
  String heroDeltaBody(String resource) {
    return '$resource ist das, was heute darüber entscheidet.';
  }

  @override
  String get heroDeltaHint => 'Öffnet Ihre sieben Tageplan';

  @override
  String get crewTitle => 'Wer ist an Bord?';

  @override
  String get crewSubtitle => 'Wasser- und Stromwaage mit Menschen.';

  @override
  String get crewSolo => 'Nur ich';

  @override
  String get crewDuo => 'Zwei von uns';

  @override
  String get crewKids => 'Zwei + Kinder';

  @override
  String get crewDog => '+ Hund';

  @override
  String get crewDogLabel => 'Reisen mit einem Hund';

  @override
  String get crewContinueHint =>
      'Geht zu Ihren Antworten, um sie noch einmal zu überprüfen';

  @override
  String get summaryTitle => 'Überprüfen Sie dies noch einmal.';

  @override
  String get summarySubtitle =>
      'Tippen Sie auf etwas, um es zu ändern.Die Zahl ist nur so gut wie diese.';

  @override
  String get summaryVan => 'Van';

  @override
  String get summaryNotChosen => 'Nicht ausgewählt';

  @override
  String summaryGreyValue(String size, String type) {
    return '$size · $type';
  }

  @override
  String get summaryBattery => 'Batterie';

  @override
  String summaryBatteryValue(String ah, String chem) {
    return '$ah Ah · $chem';
  }

  @override
  String get summarySolar => 'Solar';

  @override
  String summaryPropaneValue(String bottles, String size) {
    return '$bottles ×$size';
  }

  @override
  String get summaryCrew => 'Crew';

  @override
  String get summaryWeightNote =>
      'Das Gewicht ändert nichts an Ihren Tagen außerhalb des Stromnetzes – es ändert, ob Sie legal sind.';

  @override
  String summaryRowSemantic(String label, String value) {
    return '$label: $value';
  }

  @override
  String summaryRowSemanticDetail(String label, String value, String detail) {
    return '$label: $value, $detail';
  }

  @override
  String get summaryEdit => 'Bearbeiten';

  @override
  String get summaryGuessEyebrow => 'BEVOR WIR ES IHNEN SAGEN';

  @override
  String get summaryGuessQuestion =>
      'Wie viele Tage würden Sie Ihrer Meinung nach durchhalten?';

  @override
  String get summaryGuessNote =>
      'Keine falsche Antwort – wir wollen nur Ihren Instinkt zuerst.';

  @override
  String get summaryGuessTwoDays => '2 Tage';

  @override
  String get summaryGuessFourDays => '4 Tage';

  @override
  String get summaryGuessWeek => 'eine Woche';

  @override
  String get summaryGuessWeekOrMore => 'eine Woche oder mehr';

  @override
  String get summaryGuessWeekLabel => 'AWoche';

  @override
  String get summaryGuessLongerLabel => 'Länger';

  @override
  String get summaryCtaDisabled => 'Wählen Sie oben einen Tipp aus';

  @override
  String get summaryCta => 'Zeigen Sie mir die Nummer';

  @override
  String get summaryCompleteFailed =>
      'Das wurde nicht gespeichert.Versuchen Sie es erneut.';

  @override
  String get locationBackTooltip => 'Zurück zu Ihrer Nummer';

  @override
  String get locationPrivacy =>
      'Es wurde nichts hochgeladen.Ihre Position verlässt nie das Telefon.';

  @override
  String get locationOpenDeviceSettings => 'Geräteeinstellungen öffnen';

  @override
  String get locationOpenAppSettings => 'App-Einstellungen öffnen';

  @override
  String get locationFinding => 'Ich suche Sie…';

  @override
  String get locationAllow => 'Standort zulassen';

  @override
  String get locationTryAgain => 'Erneut versuchen';

  @override
  String get locationNotNow => 'Nicht jetzt';

  @override
  String get locationContinueWithout => 'Ohne fortfahren';

  @override
  String get locationAskTitle =>
      'Wir brauchen Ihren Standort für eines: Sonnenlicht.';

  @override
  String get locationAskBody =>
      'Der Solarertrag ändert sich enorm je nach Breitengrad und Jahreszeit.Ohne sie würden wir Ihre Leistung schätzen.';

  @override
  String get locationGrantedTitle => 'Verstanden.';

  @override
  String get locationGrantedBody =>
      'Ihre Solarzahlen basieren jetzt auf der Sonne, an der Sie sich tatsächlich befinden.';

  @override
  String get locationApproximateDetail =>
      'Ihr Telefon hat uns eine ungefähre Position angegeben, was alles ist, was ein Solarmodell braucht – der Breitengrad auf die nächsten paar Kilometer ist weitaus feiner als die Vorhersage selbst.';

  @override
  String get locationDeniedTitle =>
      'Kein Problem – alles funktioniert immer noch.';

  @override
  String get locationDeniedBody =>
      'Solar fällt auf einen typischen Wert zurückTag in der Zwischensaison, der fast das ganze Jahr über ungefähr richtig und im Winter konservativ ist.';

  @override
  String get locationDeniedDetail =>
      'Sie können den Standort später in den Einstellungen aktivieren, und die Zahl wird sofort schärfer angezeigt.';

  @override
  String get locationBlockedTitle => 'Der Standort ist für diese App gesperrt.';

  @override
  String get locationBlockedBody =>
      'Auf Ihrem Telefon wird das Berechtigungsdialogfeld nicht mehr angezeigt – es muss in den Einstellungen geändert werden.';

  @override
  String get locationBlockedDetail =>
      'Fahren Sie ohne fort, wenn Sie möchten.Solar fällt auf einen typischen Tag in der Nebensaison zurück und alles andere bleibt davon unberührt.';

  @override
  String get locationServiceOffTitle => 'Ortungsdienste sind ausgeschaltet.';

  @override
  String get locationServiceOffBody =>
      'Das ist eine geräteweite Umstellung, keine App-Berechtigung – keine App kann sehen, wo Sie sich befinden, bis sie wieder eingeschaltet ist.';

  @override
  String get locationServiceOffDetail =>
      'Machen Sie auch ohne weiter, wenn Sie möchten.Solar fällt auf einen typischen Tag in der Zwischensaison zurück.';

  @override
  String get locationNoFixTitle => 'Konnte keine Lösung finden.';

  @override
  String get locationNoFixBody =>
      'Die Erlaubnis wurde erteilt, aber Ihr Telefon hat momentan keine Position – normalerweise drinnen, unter der Erde oder bei einem Kaltstart.';

  @override
  String get locationNoFixDetail =>
      'Versuchen Sie es noch einmal oder machen Sie weiter: Wir holen es ab, wenn Sie die App das nächste Mal an einem Ort mit Blick auf den Himmel öffnen.';

  @override
  String get keepMyNumberLive => 'Starten Sie meine kostenlose Testversion';

  @override
  String get explainTitle => 'Die Arithmetik';

  @override
  String get explainSubtitle =>
      'Wir zeigen unsere Arbeit.Sie würden es auf jeden Fall überprüfen.';

  @override
  String get explainEstimates =>
      'Dies sind Schätzungen aus Ihrem Setup.Protokollieren Sie Ihre Füllungen und das wird für Sie spezifisch – sechs von zehn Transportern liegen bei der fünften Füllung innerhalb von 8 % und fünf von sechs nach sechs Wochen.';

  @override
  String get explainWhyThisOne => 'WARUM DIESES';

  @override
  String explainBinding(String binding) {
    return 'Jeder davon dividiert eine Kapazität durch eine Rate.$binding gibt die kleinste Antwort, also ist es Ihr Limit.';
  }

  @override
  String explainCloseCall(String names) {
    return 'Jedes davon dividiert eine Kapazität durch eine Rate.$names landen im Abstand voneinander, daher geben wir nicht vor zu wissen, welches Sie zuerst treffen.Durch das Protokollieren einiger Füllungen werden sie getrennt.';
  }

  @override
  String explainHeadroom(String resource, String duration, String days) {
    return 'Als nächstes folgt $resource bei $duration – $days Tage Headroom, die Sie nicht nutzen.';
  }

  @override
  String explainListAnd(String items, String last) {
    return '$items und $last';
  }

  @override
  String explainResourceSemantic(
    String label,
    String days,
    String confidence,
    String cap,
    String rate,
  ) {
    return '$label, $days, $confidence.$cap.$rate';
  }

  @override
  String explainBetween(String low, String high) {
    return 'zwischen $low und $high';
  }

  @override
  String get revealYourAutonomy => 'Sie können draußen bleiben';

  @override
  String revealYouSaid(String guess) {
    return 'Sie haben gesagt: $guess';
  }

  @override
  String revealHeroSemantic(String duration) {
    return 'Sie können draußen bleiben $duration';
  }

  @override
  String revealGapMore(String delta) {
    return 'Das sind $delta mehr als Sie dachten.';
  }

  @override
  String revealGapLess(String delta) {
    return 'Das ist$delta weniger als Sie dachten.';
  }

  @override
  String revealGapAtLeastMore(String delta) {
    return 'Das sind mindestens $delta mehr als Sie dachten.';
  }

  @override
  String revealWall(String wall, String behind) {
    return '$wall is your wall. Behind it: $behind.';
  }

  @override
  String revealWallClose(String wall, String behind) {
    return 'You called it — but $wall sets that number. Behind it: $behind.';
  }

  @override
  String paywallWallTitle(String wall) {
    return '$wall is the wall.';
  }

  @override
  String paywallWall(String behind) {
    return 'Behind it: $behind. What burns it fastest is in the full estimate.';
  }

  @override
  String revealGapAtLeastLess(String delta) {
    return 'Das sind mindestens $delta weniger als Sie dachten.';
  }

  @override
  String horizonUntil(String weekday) {
    return 'Du bist gut bis $weekday.';
  }

  @override
  String get horizonTodayMorning => 'Du bist heute Morgen trocken.';

  @override
  String get horizonTodayAfternoon => 'Du bist heute Nachmittag trocken.';

  @override
  String get horizonTodayEvening => 'Du läufst heute Abend trocken.';

  @override
  String get horizonTodayNight => 'Du läufst heute Nacht trocken.';

  @override
  String get horizonTomorrowMorning => 'Du läufst morgen früh trocken.';

  @override
  String get horizonTomorrowAfternoon => 'Du läufst morgen Nachmittag trocken.';

  @override
  String get horizonTomorrowEvening => 'Du läufst morgen Abend trocken.';

  @override
  String get horizonTomorrowNight => 'Du läufst morgen Abend trocken.';

  @override
  String get horizonBeyond =>
      'Über eine Woche aus.Wir werden es eingrenzen, sobald die Prognose eintrifft.';

  @override
  String get revealSharpenSolar => 'Sharpen my solar';

  @override
  String get revealSkip => 'Zum Ergebnis springen';

  @override
  String get revealWhatWouldFixIt => 'Was würde mir länger geben?';

  @override
  String get revealWhatWouldFixItHint =>
      'Verschieben Sie Ihren Build und beobachten Sie, wie die Zahl folgt';

  @override
  String get tuneTitle => 'Was würde Ihnen länger geben?';

  @override
  String get tuneSubtitle => 'Verschieben Sie alles.Die Zahl folgt.';

  @override
  String get tuneDisclaimer =>
      'Hier ändert sich nichts an Ihrem Aufbau – es ist der gleiche Rechenlauf gegen einen Transporter, den Sie vielleicht haben.';

  @override
  String get tuneHowWeGotThis => 'Wie wir darauf gekommen sind';

  @override
  String get tuneFreshWater => 'Frischwasser';

  @override
  String get tuneGreyWater => 'Grauwasser';

  @override
  String get tuneGreyTank => 'Grauer Tank';

  @override
  String get tunePropaneBottles => 'Propanflaschen';

  @override
  String get tuneSolar => 'Solar';

  @override
  String get tuneBattery => 'Batterie';

  @override
  String tuneWatts(String value) {
    return '$value W';
  }

  @override
  String tuneAmpHours(String value) {
    return '$value Ah';
  }

  @override
  String get confirmedTitle => 'Sie sind dabei. Die Testversion hat begonnen.';

  @override
  String get confirmedTrialEndsPrefix => 'Ihre Testversion endet am';

  @override
  String get confirmedRemindSuffix =>
      '.Sie können es jederzeit in den Abonnementeinstellungen Ihres Shops kündigen.';

  @override
  String get confirmedLogFirstPrefix =>
      'Eine Sache, die Sie zuerst tun müssen: Protokollieren Sie Ihren aktuellen Wasserstand.Dadurch wird aus unserer Schätzung';

  @override
  String get confirmedYour => 'Ihre';

  @override
  String get confirmedNumberSuffix => 'Nummer.';

  @override
  String get confirmedLogMyLevels => 'Meine Füllstände protokollieren';

  @override
  String get confirmedLater => 'Ich mache es später';

  @override
  String get logActionFillWater => 'Gefülltes Frischwasser';

  @override
  String get logActionDumpGrey => 'Entleertes Grauwasser';

  @override
  String get logActionFillPropane => 'Nachgefülltes Propan';

  @override
  String get logActionShorePower => 'Landstrom';

  @override
  String get logConfirmFillWater => 'Frischwasserprotokolliert.';

  @override
  String get logConfirmDumpGrey => 'Graudeponie protokolliert.';

  @override
  String get logConfirmFillPropane => 'Propan protokolliert.';

  @override
  String get logConfirmShorePower => 'Landstrom protokolliert.';

  @override
  String get logFullHintWater => 'bis zum Rand gefüllt';

  @override
  String get logFullHintGrey => 'vollständig geleert';

  @override
  String get logFullHintPropane => 'Flaschen voll';

  @override
  String get logFullHintPower => 'Batterie wieder voll';

  @override
  String get logModeFilledUp => 'Aufgefüllt';

  @override
  String get logModeEmptied => 'Entleert';

  @override
  String get logModeAdded => 'Hinzugefügt';

  @override
  String get logModeDumped => 'Entleert';

  @override
  String get logModeTankReads => 'Tankwerte';

  @override
  String get logIt => 'Protokollit';

  @override
  String get logStepLess => 'Weniger';

  @override
  String get logStepMore => 'Mehr';

  @override
  String get logExactTitle => 'Genauer Betrag';

  @override
  String get logExactHint => 'Geben Sie einen genauen Betrag ein';

  @override
  String logExactRange(String min, String max) {
    return 'Geben Sie eine Zahl zwischen $min und $max';
  }

  @override
  String logLevelSemantic(String action) {
    return '$action Niveau';
  }

  @override
  String logPercentSemantic(int percent) {
    return '$percent Prozent';
  }

  @override
  String logAmountSemantic(String action, String amount) {
    return '$action ein,$amount';
  }

  @override
  String get modelShiftEyebrow => 'MODEL REIF';

  @override
  String modelShiftLead(String noun) {
    return 'Ihr tatsächlicher $noun beträgt';
  }

  @override
  String modelShiftRate(String rate) {
    return '$rate/Tag';
  }

  @override
  String modelShiftMiddle(String prior) {
    return ', nicht der $prior, den wir angenommen haben.Ihre Nummer';
  }

  @override
  String modelShiftGain(String days, String direction) {
    return 'hat gerade $days Tage $direction';
  }

  @override
  String get modelShiftLonger => 'länger';

  @override
  String get modelShiftShorter => 'kürzer';

  @override
  String get modelShiftBody =>
      'Wir haben genügend Daten.Wechseln Sie von Schätzungen zu Ihrem tatsächlichen Verbrauch.';

  @override
  String get modelShiftNounWater => 'Wasserverbrauch';

  @override
  String get modelShiftNounGrey => 'Grauwasserproduktion';

  @override
  String get modelShiftNounPower => 'Stromverbrauch';

  @override
  String get modelShiftNounPropane => 'Propanverbrauch';

  @override
  String get analyticsTitle => 'Helfen Sie dabei, die App zu verbessern';

  @override
  String get analyticsBody =>
      'Standardmäßig deaktiviert.Wenn Sie es einschalten, wird gesendet, welche Bildschirme Sie erreicht haben und wie weit Sie mit Ihrem Setup ungefähr kommen, und zwar in Bändern und nicht in genauen Zahlen.Niemals Ihre Position, nie Ihre Protokolle, nie irgendetwas, das Sie oder Ihren Transporter identifiziert.Sie können es jederzeit wieder deaktivieren.';

  @override
  String get buildTitle => 'Ihr Build';

  @override
  String get buildSubtitle => 'Alles verschieben.Die Nummer folgt.';

  @override
  String get buildFreshWater => 'Süßwasser';

  @override
  String get buildGreyWater => 'Grauwasser';

  @override
  String get buildBattery => 'Batterie';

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
  String get buildCrewTwo => 'Zwei';

  @override
  String get buildCrewTwoKids => 'Zwei + Kinder';

  @override
  String get buildSave => 'In meinem Build speichern';

  @override
  String get buildSaved => 'Build saved.';

  @override
  String get buildSaveFailed =>
      'Couldn\'t save your build. Your changes are still here.';

  @override
  String get buildDiscard => 'Verwerfen';

  @override
  String get buildDiscardTitle => 'Discard changes?';

  @override
  String get buildDiscardBody =>
      'Your edited setup hasn\'t been saved. Discard it and go back to your saved build?';

  @override
  String get buildShare => 'Mein Setup teilen';

  @override
  String get shareEmpty =>
      'Ich finde heraus, wie lange mein Van netzunabhängig hält.';

  @override
  String shareFresh(String amount) {
    return '$amount frisch';
  }

  @override
  String shareGrey(String amount) {
    return '${amount}grey';
  }

  @override
  String shareSolar(String watts) {
    return '$watts W solar';
  }

  @override
  String get buildOfflineMaps => 'Offline-Karten und -Speicher';

  @override
  String get buildSubscription => 'Abonnement';

  @override
  String get buildDiagnostics => 'Diagnose';

  @override
  String get notifyHeading => 'BENACHRICHTIGUNGEN';

  @override
  String get notifyVanLabel => 'Ihr Transporter';

  @override
  String get notifyVanDetail =>
      'Tanks, Leistung und die Wettervorhersage – was Sie nur tun können, wenn sich etwas ändern wird.Auf diesem Telefon hat es geklappt, daher kommen sie ohne Signal an.';

  @override
  String get notifySilent => 'Aus.Wir werden Sie über nichts benachrichtigen.';

  @override
  String notifyQuietHours(String from, String until, int cap) {
    return 'Zwischen $from:00 und $until:00 wird nie etwas gesendet, und nie mehr als $cap in einer Woche.Schalten Sie beides aus und wir sagen überhaupt nichts.';
  }

  @override
  String get notifyOngoingLabel => 'Halten Sie die Nummer im Schatten';

  @override
  String get notifyOngoingDetail =>
      'Eine stille, permanente Benachrichtigung, die anzeigt, wie viel Zeit Ihnen noch bleibt.Es gibt keinen Ton von sich und wird nie auf die wöchentliche Obergrenze angerechnet.';

  @override
  String get notifyObserveLabel => 'Lassen Sie die App erkennen, wo ich bin';

  @override
  String get notifyObserveDetail =>
      'Bei jedem Öffnen der App wird eine Position festgelegt, um herauszufinden, an welchen Tagen Sie gefahren sind.Nichts wird irgendwohin gesendet.';

  @override
  String get notifyOffWhat =>
      'Benachrichtigungen sind für Vantera deaktiviert.';

  @override
  String get notifyOffKnown =>
      'Es kommt nichts an, bis Sie sie wieder aktivieren – alles andere in der App bleibt davon unberührt.';

  @override
  String get notifyOpenSettings => 'Benachrichtigungseinstellungen öffnen';

  @override
  String get whatIfWouldBe => 'WÜRDE SEIN';

  @override
  String whatIfNoChange(String resource) {
    return 'Verschiebt es nicht – $resource läuft immer noch zuerst ab.';
  }

  @override
  String whatIfLimit(String resource, String days) {
    return '$resource istdie Grenze · $days';
  }

  @override
  String get factCost => 'Kosten';

  @override
  String get factAccess => 'Zugang';

  @override
  String get factFitting => 'Montage';

  @override
  String get factWaterPressure => 'Wasserdruck';

  @override
  String get factOperator => 'Betreiber';

  @override
  String get factHeightBarrier => 'Höhenbarriere';

  @override
  String get factNotKnown => 'Nicht bekannt';

  @override
  String get disagreementTitle => 'Berichte stimmen nicht überein';

  @override
  String disagreementCount(int count, String verdict) {
    return '$count ×$verdict';
  }

  @override
  String disagreementBodyNoConsensus(String counts) {
    return '$counts.Hier ist nichts geklärt.';
  }

  @override
  String disagreementBody(String counts, String verdict) {
    return '$counts.Hier ist noch nichts geklärt – der letzte Bericht besagt, dass $verdict.';
  }

  @override
  String get verdictWorking => 'funktioniert';

  @override
  String get verdictBlocked => 'blockiert';

  @override
  String get verdictClosed => 'endgültig geschlossen';

  @override
  String get verdictPriceChanged => 'Preis geändert';

  @override
  String get verdictBarrierWrong => 'Barrierehöhe falsch';

  @override
  String get verdictMoved => 'verschoben';

  @override
  String get verdictBroken => 'kaputt';

  @override
  String get reportSheetTitle => 'Was ist los?';

  @override
  String get reportSheetNoteHint => 'Sonst noch etwas?(optional)';

  @override
  String get reportSheetTakePhoto => 'Machen Sie ein Foto';

  @override
  String get reportSheetChoosePhoto => 'Aus der Bibliothek auswählen';

  @override
  String get photoDeniedTitle => 'Zugriff ist deaktiviert';

  @override
  String get photoDeniedBody =>
      'Vantera benötigt Zugriff, um Ihrem Bericht ein Foto anzuhängen.Sie können es in den Einstellungen Ihres Telefons für diese App aktivieren – Fotos bleiben weiterhin auf diesem Telefon.';

  @override
  String get reportSheetPhotoAttached => 'Foto angehängt · entfernen';

  @override
  String get reportSheetSubmit => 'Bericht senden';

  @override
  String reportSheetPhotoRejected(String reason) {
    return 'Foto nicht verwendbar: $reason';
  }

  @override
  String get reportSheetThanks => 'Gemeldet – vielen Dank';

  @override
  String get reportSheetRateLimited =>
      'Das sind viele Berichte.Versuchen Sie es in Kürze noch einmal.';

  @override
  String get detailOwnPhotoNote =>
      'Ihr Foto.Auf diesem Telefon gespeichert, nicht geteilt.';

  @override
  String get detailPhotoMissing =>
      'Your photo for this stop is no longer on this phone. Take a new one below to attach it again.';

  @override
  String get directions => 'Wegbeschreibung';

  @override
  String get details => 'Details';

  @override
  String get detailConfirm => 'Bestätigen';

  @override
  String get detailConfirmed => 'Bestätigt';

  @override
  String get detailReportProblem => 'Ein Problem melden';

  @override
  String get detailConfirmThanks => 'Bestätigt – vielen Dank';

  @override
  String get detailConfirmFailed =>
      'Das hat nicht gespeichert.Versuchen Sie es erneut.';

  @override
  String get detailLoadFailedTitle =>
      'Dieser Stopp konnte nicht geladen werden';

  @override
  String get detailLoadFailedBody =>
      'Der Lesevorgang ist fehlgeschlagen – der Stopp befindet sich möglicherweise immer noch auf diesem Telefon.Gehen Sie zurück und versuchen Sie es erneut.';

  @override
  String get detailConfirmRateLimited =>
      'Das sind viele Bestätigungen.Versuchen Sie es in Kürze noch einmal.';

  @override
  String noMapsApp(String coordinate) {
    return 'Keine Karten-App – $coordinate';
  }

  @override
  String noMapsAppCopied(String coordinate) {
    return 'Keine Karten-App – $coordinate kopiert';
  }

  @override
  String get detailAttribution =>
      'Daten © OpenStreetMap-Mitwirkende, ODbL.Community-Berichte stammen von Personen, die hier gestanden haben.';

  @override
  String get detailMissingTitle => 'Haltestelle nicht heruntergeladen';

  @override
  String get detailMissingBody =>
      'Diese Haltestelle befindet sich in keiner Region auf diesem Telefon.Laden Sie die Region herunter, in der es sich befindet, und es wird hier sein, ohne Signal.';

  @override
  String get nearestWater => 'Nächstes Süßwasser';

  @override
  String get nearestGrey => 'Nächste Graudeponie';

  @override
  String get nearestPropane => 'Nächstes Propan';

  @override
  String get nearestHookup => 'Nächster Anschluss';

  @override
  String get nearestNoLocation =>
      'Fügen Sie Ihren Standort hinzu, um Haltestellen in Ihrer Nähe anzuzeigen';

  @override
  String get nearestNoStops =>
      'Noch keine Haltestellen für dieses Gebiet zwischengespeichert';

  @override
  String nearestBest(String name, int minutes) {
    return '$name ·$minutes min Umweg';
  }

  @override
  String get listEmptyNoLocationTitle => 'Noch kein Standort';

  @override
  String get listEmptyNoLocationBody =>
      'Haltestellen werden danach geordnet, wie weit sie Sie von Ihrer Route entfernen, daher muss dieser wissen, wo Sie sich befinden.';

  @override
  String get listEmptyNoTilesTitle => 'Keine Karte in diesem Build';

  @override
  String get listEmptyNoTilesBody =>
      'In diesem Build ist keine Kachelquelle konfiguriert, daher können Haltestellen aufgelistet, aber nicht gezeichnet werden.Das Ranking funktioniert immer noch.';

  @override
  String get listEmptyNoDataTitle => 'Hier wurde nichts heruntergeladen';

  @override
  String get listEmptyNoDataBody => 'No stops saved for this area yet.';

  @override
  String listSemanticDetour(int minutes) {
    return '$minutes Minute Umweg';
  }

  @override
  String get listSemanticEstimated => 'geschätzt';

  @override
  String listSemanticKilometres(int km) {
    return '$km Kilometer entfernt';
  }

  @override
  String listSemanticDistance(String distance) {
    return '$distance entfernt';
  }

  @override
  String get listSemanticBlocked => 'als blockiert gemeldet';

  @override
  String minutesShort(int minutes) {
    return '$minutes min';
  }

  @override
  String kilometresShort(int km) {
    return '${km}km';
  }

  @override
  String kilometresApprox(int km) {
    return '~$km km';
  }

  @override
  String freshnessBlocked(String ago) {
    return 'Als blockiert gemeldet $ago';
  }

  @override
  String freshnessVans(int count, String ago) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Bestätigt von $count Transportern · letzte $ago',
      one: 'Bestätigt von 1 Transporter · $ago',
    );
    return '$_temp0';
  }

  @override
  String freshnessConfirmed(String ago) {
    return 'Zuletzt bestätigt$ago';
  }

  @override
  String agoMonths(int count) {
    return '$count vor Monaten';
  }

  @override
  String agoWeeks(int count) {
    return '$count vor Wochen';
  }

  @override
  String agoDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count vor Tagen',
      one: 'vor 1 Tag',
    );
    return '$_temp0';
  }

  @override
  String agoHours(int count) {
    return '$count h vor';
  }

  @override
  String get agoJustNow => 'gerade';

  @override
  String cardDetour(int minutes) {
    return '$minutes Min. Umweg';
  }

  @override
  String cardDetourEstimated(int minutes) {
    return '~$minutes Min. Umweg, geschätzt';
  }

  @override
  String get chipPotableWater => 'Trinkwasser';

  @override
  String get chipBlack => 'Schwarz';

  @override
  String get chipLpg => 'LPG';

  @override
  String get chipShorePower => 'Landstrom';

  @override
  String chipHeightLimit(String height) {
    return '${height}Limit';
  }

  @override
  String get chipHeightUnknown => 'Höhe unbekannt';

  @override
  String get back => 'Zurück';

  @override
  String get forecastTitle => 'Nächste 7 Tage';

  @override
  String get forecastPlanEyebrow => 'DER PLAN';

  @override
  String get forecastEmpty =>
      'Es kann noch kein Plan erstellt werden – ein oder zwei Level protokollieren und zurückkommen.';

  @override
  String get forecastRefreshFailed =>
      'Couldn\'t refresh the forecast. Showing the last saved plan.';

  @override
  String get forecastLive => 'Live-Vorhersage.';

  @override
  String forecastLiveKnown(String age) {
    return 'Aktualisiert $age.';
  }

  @override
  String get forecastCached => 'Im Cache gespeichertVorhersage.';

  @override
  String forecastCachedKnown(String age) {
    return 'Letzte Aktualisierung $age – keine Verbindung seit.';
  }

  @override
  String get forecastClimatology =>
      'Keine Vorhersage für einen Teil dieser Woche.';

  @override
  String get forecastClimatologyKnown =>
      'Verwendet den saisonalen Durchschnitt für Ihren Standort.';

  @override
  String get today => 'Heute';

  @override
  String get tomorrow => 'Morgen';

  @override
  String forecastDaySemantic(
    String when,
    String limitedBy,
    String remaining,
    String weather,
  ) {
    return '$when, begrenzt durch $limitedBy, $remaining übrig, $weather';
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
  String get weatherTypicalSun => 'typische Sonne';

  @override
  String weatherSunHours(String value) {
    return '${value}Sonne-h';
  }

  @override
  String weatherCelsius(String value) {
    return '$value °C';
  }

  @override
  String get rungForecast => 'Vorhersage';

  @override
  String get rungCached => 'cached';

  @override
  String get rungSeasonal => 'saisonal';

  @override
  String get rungNoData => 'keine Daten';

  @override
  String get spokenFreshWater => 'Süßwasser';

  @override
  String get spokenGreyWater => 'Grauwasser';

  @override
  String get spokenPower => 'Leistung';

  @override
  String get spokenPropane => 'Propan';

  @override
  String get spokenBattery => 'theBatterie';

  @override
  String whyRunsOutFirst(String resource) {
    return '$resource ist an diesem Tag zuerst leer.';
  }

  @override
  String whyRange(String low, String high, String basis) {
    return 'Zwischen $low und $high bei dieser Geschwindigkeit – $basis.';
  }

  @override
  String get whyBasisToday => 'Das heutige Wetter ist das bekannteste';

  @override
  String whyBasisDay(int day) {
    return 'Tag $day der Vorhersage';
  }

  @override
  String caveatAssumingFull(String resources) {
    return 'Vorausgesetzt, die Tanks sind voll – für $resources wurde noch nichts aufgezeichnet.Protokollieren Sie einen Level und dieser Plan wird zu einer Messung und nicht zu einer Annahme.';
  }

  @override
  String caveatList(String items, String last) {
    return '$items und $last';
  }

  @override
  String get diagnosticsTitle => 'Diagnose';

  @override
  String get clockSkewWhat => 'Die Uhr Ihres Telefons hat sich verschoben.';

  @override
  String clockSkewKnown(String duration) {
    return 'Einige Ihrer Protokolle sind auf $duration in der Zukunft datiert, sodass die Zeiten in der App möglicherweise falsch sind, bis sie aufgeholt wird.Ihre Ebenen und Summen sind davon nicht betroffen.';
  }

  @override
  String durationDays(int count) {
    return '$count Tage';
  }

  @override
  String durationHours(int count) {
    return '$count Stunden';
  }

  @override
  String get diagnosticsRecentErrors => 'KÜRZIGE FEHLER';

  @override
  String get diagnosticsNoErrors =>
      'In dieser Sitzung ist nichts schiefgelaufen.';

  @override
  String get diagnosticsBreadcrumbs => 'BREADCRUMBS';

  @override
  String get diagnosticsNoBreadcrumbs => 'Noch nichts aufgezeichnet.';

  @override
  String get diagnosticsExport => 'Supportpaket exportieren';

  @override
  String get diagnosticsExportHint =>
      'Öffnet dieBlatt mit einer Berichtsdatei teilen.Es enthält keine Standortdaten.';

  @override
  String get diagnosticsExportNoDb =>
      'Nichts zum Exportieren – die Datenbank konnte bei diesem Start nicht geöffnet werden.';

  @override
  String get diagnosticsExportFailed =>
      'Das Bundle konnte nicht erstellt werden.Versuchen Sie es erneut.';

  @override
  String get diagnosticsCopy => 'Copy';

  @override
  String get diagnosticsCopied => 'Copied to clipboard.';

  @override
  String get diagnosticsOutbox => 'OUTBOX';

  @override
  String diagnosticsOutboxLine(int pending, int terminal) {
    return '$pending pending · $terminal terminal';
  }

  @override
  String get diagnosticsBundleNote =>
      'Das Bundle listet Anzahl, Versionen und Fehlermeldungen auf.Es enthält niemals Ihre Positionen, Ihre Protokollinhalte oder Ihre E-Mail-Adresse.';

  @override
  String get recent => 'AKTUELL';

  @override
  String get last14Days => 'LAST 14 DAYS';

  @override
  String get yourLog => 'Ihr Protokoll';

  @override
  String get worksOffline => 'Funktioniert offline · Synchronisierung später';

  @override
  String get opensAmountEntry => 'Öffnet Betragseintrag';

  @override
  String get filterAll => 'Alle';

  @override
  String get filterFresh => 'Frisch';

  @override
  String get logEmptyFilteredTitle => 'Noch nichts hier';

  @override
  String get logEmptyTitle => 'Noch keine Einträge';

  @override
  String get logEmptyFilteredBody =>
      'Für diese Ressource wurde nichts protokolliert.Andere Ressourcen verfügen möglicherweise über Einträge.';

  @override
  String get logEmptyBody =>
      'Ihre Zahl ist eine Schätzung Ihrer Einrichtung, bis Sie eine Füllung oder einen Dump protokollieren.Der erste ist derjenige, der dem Modell am meisten beibringt.';

  @override
  String get logLoadFailedWhat => 'Ihr Protokoll konnte nicht geladen werden.';

  @override
  String get logLoadFailedKnown =>
      'Ihre Einträge werden noch auf diesem Telefon gespeichert – starten Sie die App neu, um es erneut zu versuchen.';

  @override
  String logReads(String amount) {
    return 'liest $amount';
  }

  @override
  String get logWaitingToSync => 'wartet auf Synchronisierung';

  @override
  String get logRowFresh => 'Frisches Wasser';

  @override
  String get logRowGrey => 'GrauWasser';

  @override
  String get logRowPropane => 'Propan';

  @override
  String get logRowPower => 'Strom';

  @override
  String get undoFailed =>
      'Dieser Eintrag konnte nicht wiederhergestellt werden.';

  @override
  String get recentUnavailable =>
      'Letzte Einträge konnten nicht geladen werden.Sie sind noch auf diesem Telefon gespeichert.';

  @override
  String get resourceNoEntries => 'Noch keine Einträge für diese Ressource.';

  @override
  String get resourceMissingTitle => 'Nicht angepasst';

  @override
  String resourceMissingBody(Object resource) {
    return 'Für diesen Transporter ist kein $resource-System eingerichtet, daher gibt es hier nichts zu messen.';
  }

  @override
  String percentAccurate(int percent) {
    return '$percent% genau';
  }

  @override
  String modelAccurateSemantic(int percent) {
    return 'Modell $percent Prozent genau';
  }

  @override
  String vsEstimate(String delta) {
    return '$delta% gegenüber dem Schätzwert.';
  }

  @override
  String get chartCaptionMeasured =>
      'Die von Ihnen verwendeten Balken sind.Die gestrichelte Linie ist unsere Schätzung.';

  @override
  String get chartCaptionEstimated =>
      'In diesem Fenster wurde noch nichts protokolliert – die gestrichelte Linie ist unsere Schätzung für Ihr Setup.';

  @override
  String get confidenceEstimated => 'geschätzt anhand Ihres Setups';

  @override
  String get confidenceLearning => 'Lernen aus Ihren Protokollen';

  @override
  String get confidenceMeasured => 'gemessen von IhremLogs';

  @override
  String get unitSpokenLitres => 'Liter';

  @override
  String get unitSpokenGallons => 'Gallonen';

  @override
  String get unitSpokenKilograms => 'Kilogramm';

  @override
  String get unitSpokenPounds => 'Pfund';

  @override
  String get unitSpokenWattHours => 'Wattstunden';

  @override
  String get breakdownShowers => 'Duschen';

  @override
  String get breakdownDishes => 'Geschirr';

  @override
  String get breakdownDrinkingCooking => 'Trinken + Kochen';

  @override
  String get breakdownHygiene => 'Hygiene';

  @override
  String get breakdownDog => 'Hund';

  @override
  String get breakdownShowerDishesHygiene => 'Dusche+ Geschirr + Hygiene';

  @override
  String get breakdownCaptured => 'erfasst';

  @override
  String get breakdownGenerated => 'erzeugt';

  @override
  String get breakdownLoad => 'Last';

  @override
  String get breakdownSolar => 'Solar';

  @override
  String get breakdownAlternator => 'Lichtmaschine';

  @override
  String get breakdownFridge => 'Kühlschrank';

  @override
  String get breakdownDevices => 'Geräte';

  @override
  String get breakdownWaterPump => 'Wasserpumpe';

  @override
  String get breakdownHeaterFan => 'Heizungsventilator';

  @override
  String get breakdownInverterIdle => 'Wechselrichterim Leerlauf';

  @override
  String get breakdownParasitic => 'parasitisch';

  @override
  String get breakdownCooking => 'Kochen';

  @override
  String get breakdownHeating => 'Heizung';

  @override
  String get downloadsLoadFailedWhat =>
      'Ihre Downloads konnten nicht aufgelistet werden.';

  @override
  String get downloadsLoadFailedKnown =>
      'Die Karten selbst befinden sich noch auf diesem Telefon.';

  @override
  String get deleteRegionFailed =>
      'Dieser Download konnte nicht gelöscht werden.Es ist immer noch auf diesem Telefon.';

  @override
  String get nearestUnavailable =>
      'Haltestellen in der Nähe konnten nicht überprüft werden';

  @override
  String get stopsLoadFailed =>
      'Haltestellen konnten nicht geladen werden.Ihre Downloads befinden sich noch auf diesem Telefon.';

  @override
  String get reportSheetFailed =>
      'Der Bericht konnte nicht gesendet werden.Ihre Notiz und Ihr Foto sind immer noch hier – versuchen Sie es erneut.';

  @override
  String get reportSheetPhotoFailed =>
      'Das Foto konnte nicht angehängt werden.';

  @override
  String get verdictOther => 'eine Änderung';

  @override
  String get photoConsent =>
      'Fotos werden nur auf diesem Telefon gespeichert.Standort- und Kamerainformationen werden entfernt, bevor das Foto gespeichert wird, und es wird nichts hochgeladen oder anderen angezeigt.';

  @override
  String get dwellPromptArrived =>
      'Eingewöhnt. Ein kurzer Tankcheck macht jetzt die nächsten Tage genauer.';

  @override
  String get dwellPromptDeparted =>
      'Wieder unterwegs.Was Sie während des Parkens verbraucht haben, ist das Nützlichste, was Sie uns mitteilen können.';

  @override
  String get dwellPromptLogLevels => 'Protokollierungsstände';

  @override
  String get dwellPromptLogFillDump =>
      'Auffüllen oder Entleeren protokollieren';

  @override
  String get dwellPromptNotNow => 'Nicht jetzt';

  @override
  String get dwellPromptStopAsking => 'Hören Sie auf zu fragen';

  @override
  String get dwellStopTitle => 'Diese Check-Ins stoppen?';

  @override
  String get dwellStopBody =>
      'Die App bemerkt es nicht mehr, wenn Sie geparkt haben, und schlägt keine erneute Protokollierung vor.Sie können es jederzeit über die Benachrichtigungseinstellungen der Registerkarte „Build“ wieder aktivieren.';

  @override
  String get dwellStopCancel => 'Behalten Sie sie bei';

  @override
  String get dwellStopDone =>
      'Check-ins sind deaktiviert.Sie können sie jederzeit über die Registerkarte „Erstellen“ wieder aktivieren.';

  @override
  String get dwellStopFailed =>
      'Das konnte nicht gespeichert werden.Die Check-ins laufen noch.';

  @override
  String verdictCloseCall(String list) {
    return '$list gehen zusammen aus.';
  }

  @override
  String get verdictCloseCallDetail =>
      'Sie liegen innerhalb der Spanne dieser Schätzung – protokollieren Sie ein paar Füllungen und wir können sie unterscheiden.';

  @override
  String get verdictGrey => 'Grauwasser geht zuerst aus.';

  @override
  String get verdictWater => 'Frischwasser geht zuerst aus.';

  @override
  String get verdictPower => 'Strom geht zuerst aus.';

  @override
  String get verdictPropane => 'Propan geht ausErstens.';

  @override
  String get verdictNotPower =>
      'Kein Strom.Die meisten Leute verstehen das falsch.';

  @override
  String verdictPowerHeadroom(int days) {
    return 'Ihr grauer Tank hat $days Tage Spielraum, den Sie nicht nutzen.';
  }

  @override
  String get verdictPowerNoHeadroom => 'Nichts anderes hält Sie zurück.';

  @override
  String get verdictPropaneDetail =>
      'Nicht Wasser – Ihre Tanks halten länger als Ihre Flaschen.';

  @override
  String get stripNow => 'Jetzt';

  @override
  String stripDaySemantic(String when, String resource) {
    return '$when, begrenzt durch $resource';
  }

  @override
  String stripFlipTail(String resource) {
    return '.Stattdessen wird $resource zu Ihrem Limit.';
  }

  @override
  String stripFlipTailBecause(String because, String resource) {
    return '– $because.Stattdessen wird $resource zu Ihrem Limit.';
  }

  @override
  String get tabHome => 'HOME';

  @override
  String get tabLog => 'LOG';

  @override
  String get tabMap => 'MAP';

  @override
  String get tabBuild => 'BUILD';

  @override
  String get pillOnline => 'ONLINE';

  @override
  String get pillOffline => 'OFFLINE';

  @override
  String get listEmptyFilteredTitle =>
      'Keine Haltestellen entsprechen Ihren Filtern';

  @override
  String listEmptyFilteredBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count Stopps werden hier heruntergeladen, aber Ihre Filter verbergen sie alle.',
      one:
          '1 Haltestelle wird hier heruntergeladen, aber Ihre Filter werden ausgeblendetit.',
    );
    return '$_temp0';
  }

  @override
  String get listClearFilters => 'Filter löschen';

  @override
  String get mapRecentre => 'Auf meinen Van zentrieren';

  @override
  String get gateDiagnostics => 'Diagnose und Support';

  @override
  String resourceLogCta(String resource) {
    return 'Protokoll $resource';
  }

  @override
  String get logActionDumpBlack => 'Schwarz entsorgt';

  @override
  String get logConfirmDumpBlack => 'Schwarzer Dump protokolliert.';

  @override
  String get logFullHintBlack => 'vollständig geleert';

  @override
  String get logRowBlack => 'Schwarzes Wasser';

  @override
  String get logWhenEyebrow => 'WANN';

  @override
  String get logWhenNow => 'Gerade jetzt';

  @override
  String get logWhenHint => 'Ändern, wann dies passiert ist';

  @override
  String get logWhenFuture =>
      'Wählen Sie einen Zeitpunkt in der Vergangenheit aus – ein Eintrag kann nicht später als jetzt erfolgt sein.';

  @override
  String logWhenSemantic(String when) {
    return 'Passiert $when';
  }

  @override
  String get recoveryVaultTitle => 'Startetfresh';

  @override
  String get recoveryVaultBody =>
      'Dieses Gerät konnte die vorherige Datenbank nicht entsperren, daher wurde eine neue gestartet.Es wurde nichts gelöscht: Die alte Datei wurde im Speicher der App als vantera.sqlite.orphaned aufbewahrt und der Support kann Sie bei der Wiederherstellung unterstützen.';

  @override
  String get provenanceManual => 'you logged this';

  @override
  String get provenanceInferred => 'inferred by the app';

  @override
  String get provenanceSensor => 'read from a sensor';

  @override
  String get trialExpiredTitle => 'Your trial has ended';

  @override
  String get trialExpiredBody => 'See plans to keep your number live.';

  @override
  String get storePurchaseSucceededButNotSaved =>
      'Purchase succeeded but wasn\'t saved. Restore to finish.';

  @override
  String get periodWeek => 'week';

  @override
  String get periodLifetime => 'lifetime';

  @override
  String shareBattery(String capacity) {
    return '$capacity battery';
  }

  @override
  String batteryChemName(String chem) {
    return '$chem';
  }

  @override
  String get explainListSeparator => ', ';

  @override
  String get mapSemantic =>
      'Map of nearby stops. The stop list beside the map has the same stops as text.';
}
