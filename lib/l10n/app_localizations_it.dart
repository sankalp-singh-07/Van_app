// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Italian (`it`).
class LIt extends L {
  LIt([String locale = 'it']) : super(locale);

  @override
  String get appTitle => 'Vantera';

  @override
  String get autonomyEyebrow => 'FUORI RETE PER';

  @override
  String lastUpdated(String date) {
    return 'in pausa · ultimo aggiornamento $date';
  }

  @override
  String get notUpdating => 'in pausa';

  @override
  String get logCtaEmpty =>
      'Ancora non è stato registrato nulla.Stime finché non registri un riempimento.';

  @override
  String logCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count voci registrate · accuratezza del modello in miglioramento',
      one: '1 voce registrata · accuratezza del modello in miglioramento',
    );
    return '$_temp0';
  }

  @override
  String get logAFillOrDump => 'Registra un riempimento o uno scarico';

  @override
  String get sevenDayPlan => 'Piano di sette giorni';

  @override
  String get sevenDayPlanHint => 'Apre il piano completopiano';

  @override
  String get solarUnavailable => 'Previsioni solari non disponibili.';

  @override
  String get solarUnavailableKnown =>
      'Utilizzo della resa tipica della tua configurazione.';

  @override
  String get syncedNoForecast =>
      'Sincronizzato.Previsioni solari ancora non disponibili.';

  @override
  String failureOffline(String feature) {
    return '$feature non disponibile offline.';
  }

  @override
  String failureStorageFull(String feature) {
    return 'Il tuo telefono ha esaurito lo spazio, quindi $feature non può essere salvato.';
  }

  @override
  String failureClockSkew(String feature) {
    return 'L\'orologio del tuo telefono è cambiato, quindi $feature è stato ricalcolato.';
  }

  @override
  String failurePermissionRevoked(String feature) {
    return '$feature necessita di un\'autorizzazione che è stata attivatadisattivato.';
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
    return 'PH_0__ non disponibile.';
  }

  @override
  String get retry => 'Riprova';

  @override
  String get online => 'Online';

  @override
  String offlineWith(String detail) {
    return 'Offline.$detail';
  }

  @override
  String get allSynced => 'TUTTO SINCRONIZZATO';

  @override
  String toSync(int count) {
    return '$count TO SYNC';
  }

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
          'Bentornato: i tuoi $count log e il tuo modello sono esattamentedove li hai lasciati.',
      one:
          'Bentornato: il tuo 1 log e il tuo modello sono esattamente dove li hai lasciati.',
    );
    return '$_temp0';
  }

  @override
  String paywallHeadline(String duration) {
    return 'Sei a $duration — oggi.';
  }

  @override
  String get paywallPromise =>
      'Che cambia con il tempo e con ogni riempimento che registri.Vantera non sbaglia e nomina la fermata da fare prima di rimanere a secco.';

  @override
  String get gateEyebrow => 'SOLO ABBONATI';

  @override
  String get gateUnlock => 'See plans →';

  @override
  String get gateKeepsYourData =>
      'Prova gratuita per i nuovi abbonati.Annulla in qualsiasi momento: i tuoi registri rimangono in ogni caso su questo telefono.';

  @override
  String get gateLogTitle => 'Qui è dove il numero diventa tuo.';

  @override
  String get gateLogBody =>
      'Ogni riempimento e scarico che registri insegna al modello di questo furgone: le tue docce, il tuo frigorifero.Senza di essi stiamo utilizzando la media di qualcun altro.';

  @override
  String get gateMapTitle =>
      'Acqua, discariche e propano, sulla strada che stai già percorrendo.';

  @override
  String get gateMapBody =>
      'Le fermate vengono filtrate in base a ciò che fa effettivamente il tuo furgone e classificate per deviazione, salvate sul telefono, così la mappa funziona ancora nella valle senza segnale.';

  @override
  String get gateBuildTitle => 'Cambia il furgone prima di spenderci sopra.';

  @override
  String get gateBuildBody =>
      'Sposta ilserbatoio, la batteria o l\'array e guarda la risposta dei giorni: la stessa aritmetica del tuo numero live.È più economico scoprirlo qui che in un laboratorio.';

  @override
  String get gateForecastTitle =>
      'Conosci il giorno in cui finirai.In anticipo.';

  @override
  String get gateForecastBody =>
      'Sette giorni di sole, meteo e uso personale, simulati ora per ora.Indica il giorno, la cosa che finisce e la fermata da fare per prima.';

  @override
  String get gateHomeTitle => 'Il tuo numero, in tempo reale.';

  @override
  String get gateHomeBody =>
      'Quello è il tuo furgone dietro la macchia: i tuoi serbatoi, la tua batteria, il tempo in cui ti trovi, ricalcolato ogni giorno.È reale;semplicemente non è ancora in funzione.';

  @override
  String get gateResourceTitle => 'Tutta la storia su un serbatoio.';

  @override
  String get gateResourceBody =>
      'Cosa contiene, cosa usi effettivamente, quanto ne siamo sicuri e la tendenza di ogni riempimento che hai registrato.';

  @override
  String get gateServiceTitle => 'Tutto ciò che sappiamo su questa fermata.';

  @override
  String get gateServiceBody =>
      'Quanto serve, quanto costa, quando qualcuno l\'ha trovata funzionante per l\'ultima volta e quanto è realmente lontano dal tuo percorso.';

  @override
  String get gateRegionsTitle => 'Prendi la mappa dove non c\'è il segnale.';

  @override
  String get gateRegionsBody =>
      'Scarica una regione: riquadri,fermate e previsioni - e ogni schermo continua a funzionare sul traghetto e all\'estremità del binario.Scegli cosa archiviare e vedi quanto costa.';

  @override
  String get gateMyData => 'Esporta o elimina i miei dati';

  @override
  String get accountTitle => 'I tuoi dati';

  @override
  String get paywallClose => 'Chiudi';

  @override
  String get paywallCloseHint =>
      'Ignora l\'offerta.L\'app smette di risolvere le cose per te;nulla viene eliminato e puoi comunque esportare tutto.';

  @override
  String guessGapTitle(String delta) {
    return 'Eri $delta fuori.';
  }

  @override
  String guessGap(String guess, String actual) {
    return 'Hai indovinato $guess.Sei a $actual.Questo divario si chiude ogni volta che registri un riempimento.';
  }

  @override
  String get tuneDiscoveryTitle => 'L\'hai risolto tu stesso.';

  @override
  String tuneDiscovery(String control, String value, String duration) {
    return '$control a $value ti porta a $duration.';
  }

  @override
  String get variantPersonal =>
      'Questo è il numero del tuo furgone, non una regola pratica.';

  @override
  String get variantLoss =>
      'Senza un abbonamento è uno screenshot: congelato il giorno in cui ti fermi.I tuoi log restano tuoi in ogni caso.';

  @override
  String get variantSocial =>
      'Diventa più nitido ogni volta che registri un riempimento.La nostra media non lo farà mai.';

  @override
  String calibrationFills(int count, String resource) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count PIÙ COMPLETI E LA TUA TARIFFA $resource PUÒ ESSERE MISURATA, NON STIMA',
      one:
          'UN ALTRO COMPIL E LA TUA TARIFFA $resource PUÒ ESSERE MISURATA, NON STIMA',
    );
    return '$_temp0';
  }

  @override
  String get paywallSeePlans => 'Vedi il prezzo→';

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
  String get trialTimelineEyebrow => 'COME FUNZIONA LA PROVA GRATUITA';

  @override
  String get trialTodayWhen => 'Oggi';

  @override
  String trialTodayWhat(String offer) {
    return '$offer inizia adesso.Tutto si sblocca e non ti viene addebitato alcun costo.';
  }

  @override
  String get trialEndsWhen => 'Poi';

  @override
  String get trialEndsWhat =>
      'Si rinnova al prezzo indicato sopra a meno che non annulli: due tocchi in Impostazioni.';

  @override
  String get benefitsEyebrow => 'COSA OTTIENI';

  @override
  String get benefitLearnsTitle => 'Diventa il tuo furgone, non uno medio';

  @override
  String get benefitLearnsBody =>
      'la tua prima voce sposta il numero più di ogni altra;ogni pieno dopo scambia la nostra stima per le tue docce, il tuo frigorifero, il tuo inverno';

  @override
  String get benefitLiveTitle => 'Un numero che tiene il passo';

  @override
  String get benefitLiveBody =>
      'ricalcolato ogni giorno rispetto al tempo in cui ti trovi effettivamente, non dove sei partito';

  @override
  String get benefitPlanTitle => 'La settimana, prima che accada';

  @override
  String get benefitPlanBody =>
      'sette giorni simulati ora per ora: quale giorno rimani asciutto e cosa finiscefirst';

  @override
  String get benefitWaterTitle => 'Acqua, scarichi e propano sul tuo percorso';

  @override
  String get benefitWaterBody =>
      'fermate filtrate in base a ciò che prende il tuo furgone, classificate per deviazione, salvate sul telefono';

  @override
  String get benefitOfflineTitle => 'Funziona senza segnale';

  @override
  String get benefitOfflineBody =>
      'scarica una regione e ogni schermata esegue ancora i calcoli, offline, su questotelefono';

  @override
  String get planAnnual => 'ANNUALE';

  @override
  String get planMonthly => 'MESE';

  @override
  String get bestValue => 'MIGLIORE VALORE';

  @override
  String get periodYear => 'anno';

  @override
  String get periodMonth => 'mese';

  @override
  String planPerYear(String price) {
    return '$price / anno';
  }

  @override
  String planPerMonth(String price) {
    return '$price / mese';
  }

  @override
  String planIntroThen(String offer, String price) {
    return '$offer, quindi $price';
  }

  @override
  String planPerMonthBilledYearly(String perMonth) {
    return '$perMonth/mese, fatturato annualmente';
  }

  @override
  String planPerMonthSaving(String perMonth, int percent) {
    return '$perMonth/mese, fatturato annuale — $percent% in meno rispetto al mese';
  }

  @override
  String autoRenewIntro(String offer, String price) {
    return '$offer, quindi $price.Si rinnova automaticamente fino alla cancellazione.Annulla in qualsiasi momento nelle Impostazioni, almeno 24 ore prima del rinnovo.';
  }

  @override
  String autoRenew(String price) {
    return '$price.Si rinnova automaticamente fino alla cancellazione.Annulla in qualsiasi momento nelle Impostazioni, almeno 24 ore prima del rinnovo.';
  }

  @override
  String get checkingPrices => 'Verifica dei prezzi con il negozio…';

  @override
  String get priceUnreachable =>
      'Il negozio non è raggiungibile, quindi non possiamo mostrarti il ​​prezzo che ti verrà addebitato.Riprova quando ricevi il segnale.';

  @override
  String get buying => 'Un momento…';

  @override
  String get checkingPrice => 'Verifica prezzo…';

  @override
  String get priceUnavailable => 'Prezzo non disponibile';

  @override
  String get priceUnavailableHint =>
      'Non disponibile finché il negozio non conferma il prezzo';

  @override
  String startFree(String offer) {
    return 'Inizia $offer';
  }

  @override
  String subscribeFor(String price) {
    return 'Iscriviti — $price';
  }

  @override
  String get noChargeToday =>
      'Nessun addebito oggi.Annulla in qualsiasi momento in Impostazioni.';

  @override
  String get restorePurchases => 'Ripristina acquisti';

  @override
  String get restoring => 'Verifica con il negozio…';

  @override
  String get terms => 'Termini';

  @override
  String get privacy => 'Privacy';

  @override
  String couldNotOpen(String url) {
    return 'Impossibile aprire $url';
  }

  @override
  String get storeNoConnectionPurchase =>
      'Nessuna connessione al negozio.Non è stato addebitato nulla.';

  @override
  String get storeFailedPurchase =>
      'Il negozio non è riuscito a completarlo.Non è stato addebitato nulla.';

  @override
  String get storePurchasePending =>
      'Il tuo acquisto è in attesa di approvazione.Tutto si sblocca automaticamente una volta approvato.';

  @override
  String get restored => 'Ripristinato.È tutto pronto.';

  @override
  String get nothingToRestore =>
      'Niente da ripristinare in questo account del negozio.';

  @override
  String get storeNoConnectionRestore =>
      'Nessuna connessione al negozio.Riprova quando ricevi il segnale.';

  @override
  String get storeFailedRestore =>
      'Il negozio non ha potuto verificarlo.Riprova a breve.';

  @override
  String trialEndsOn(String date) {
    return 'Il tuo periodo di prova termina $date.';
  }

  @override
  String get sinceYouStarted => 'SINCE YOU STARTED';

  @override
  String fillsLogged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'riempimenti e dump registrati',
      one: 'fill or dump registrati',
    );
    return '$_temp0';
  }

  @override
  String yourRealUse(String resource, String confidence) {
    return '$resource — il tuo utilizzo reale,$confidence';
  }

  @override
  String perDay(String amount) {
    return '$amount/giorno';
  }

  @override
  String get modelAccuracy =>
      'precisione del modello, misurata rispetto ai tuoi registri';

  @override
  String get nothingToDo => 'Niente da fare se vuoi continuare.';

  @override
  String planStartsOn(String date) {
    return 'Il $date il tuo piano inizia.Niente da fare se vuoi continuare.';
  }

  @override
  String get soundsGood => 'Sembra buono';

  @override
  String get managePlan => 'Gestisci piano';

  @override
  String get recoveryEyebrow => 'QUALCOSA È SBAGLIATO';

  @override
  String recoveryTitle(String app) {
    return '$app impossibile avviarsi.';
  }

  @override
  String get recoveryBody =>
      'I tuoi registri sono ancora su questo telefono: l\'app non può essere aperta in questo momento.Inviare la segnalazione di seguito è il modo più rapido per recuperarli e non contiene dati sulla posizione né informazioni su dove hai parcheggiato.';

  @override
  String get recoverySend => 'Invia un rapporto';

  @override
  String get recoverySendFailed =>
      'Couldn\'t open the share sheet. Try again, or contact support.';

  @override
  String get recoveryStartOver => 'Ricomincia';

  @override
  String get recoveryStartOverWarning =>
      'Ricominciare cancella ogni registro, ogni regione scaricata e la configurazione del tuo furgone.Non può essere annullato e il tuo abbonamento non viene influenzato: ripristinalo successivamente dal paywall.';

  @override
  String get recoveryDeleting => 'Eliminazione in corso…';

  @override
  String get recoveryConfirmDelete => 'Sì, elimina tutto e riavvia';

  @override
  String get cancel => 'Annulla';

  @override
  String get recoveryDoneTitle => 'Fatto';

  @override
  String recoveryDoneBody(String app) {
    return 'Chiudi $app completamente e riaprilo per completare l\'impostazionesu.';
  }

  @override
  String get ok => 'OK';

  @override
  String gaugeOpensDetail(String resource) {
    return 'Apre $resource in dettaglio';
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
    return '$weekday $date: niente registrato';
  }

  @override
  String chartEstimatePerDay(String amount, String unit) {
    return 'Stima $amount$unit al giorno';
  }

  @override
  String chartEmpty(int days) {
    return 'Tabella di utilizzo quotidiano.Non è stato registrato nulla negli ultimi $days giorni.';
  }

  @override
  String chartSummary(int days, int measured) {
    return 'Grafico sull\'utilizzo quotidiano, $days giorni, $measured di cui misurati.';
  }

  @override
  String get quickLog => 'Registro rapido';

  @override
  String get backToActions => 'Torna all\'elenco delle azioni';

  @override
  String get undo => 'Annulla';

  @override
  String get logNotSaved =>
      'Non è stato salvato.Non è stato registrato nulla: riprova.';

  @override
  String get entryDeleted => 'Voce eliminata.';

  @override
  String get deleteFailed =>
      'Impossibile eliminarlo.È ancora nel tuo registro.';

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
  String get routeNotFoundTitle => 'Il collegamento non è statowork';

  @override
  String get routeNotFoundBody =>
      'Punta da qualche parte che questa versione dell\'app non ha.Non c\'è niente che non va nei tuoi dati.';

  @override
  String get routeNotFoundAction => 'Vai al mio furgone';

  @override
  String get genericErrorTitle => 'Qualcosa è andato storto';

  @override
  String get genericErrorBody =>
      'Questa parte dell\'app ha smesso di funzionare.Il riavvio dell\'app in genere risolve il problema.';

  @override
  String get storeManageUnavailable =>
      'Impossibile aprire lo store.Gestisci il tuo abbonamento dalle impostazioni dell\'account del tuo dispositivo.';

  @override
  String get mapLayersFailed => 'La mappa è stata caricata, ma le fermate no.';

  @override
  String get stopsNearYou => 'Fermate vicino a te';

  @override
  String get rankedByDetour => 'Classificate per deviazione, non per distanza.';

  @override
  String get showMap => 'Mostra mappa';

  @override
  String get showList => 'Mostra elenco';

  @override
  String get downloadThisArea => 'Scarica quest\'area';

  @override
  String get water => 'Acqua';

  @override
  String get grey => 'Grigio';

  @override
  String get propane => 'Propane';

  @override
  String get power => 'Energia';

  @override
  String get filterOnRoute => 'Sul percorso';

  @override
  String get filterFree => 'Gratuito';

  @override
  String get filterHideBlocked => 'Nascondi bloccato';

  @override
  String get downloadAreaTitle => 'Scarica quest\'area';

  @override
  String get downloadEstimating => 'Calcolo del costotu.';

  @override
  String downloadSize(String size) {
    return 'Informazioni su $size, incluse le fermate di quest\'area e le previsioni.';
  }

  @override
  String get downloadNoPointSource =>
      'Per questa build non è configurata alcuna origine delle fermate: verranno salvati solo i riquadri della mappa e le previsioni.';

  @override
  String get downloadKeepOpen =>
      'Mantieni questa schermata aperta.L\'annullamento elimina ciò che è arrivato fino a quel momento.';

  @override
  String get downloadStart => 'Download';

  @override
  String get downloadCancel => 'Annulla download';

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
  String get downloadStageTiles => 'Mappapiastrelle…';

  @override
  String get downloadStagePoints => 'Fermi…';

  @override
  String get downloadStageForecast => 'Previsione…';

  @override
  String get downloadStageDone => 'Finitura…';

  @override
  String downloadDone(String size, int stops) {
    return 'Scaricato.$size per $stops fermate: quest\'area ora funziona senza segnale.';
  }

  @override
  String get downloadFailed =>
      'Il download non è terminato.Tutto ciò che è arrivato si trova nella schermata di archiviazione e può essere eliminato.';

  @override
  String get downloadsTitle => 'Download';

  @override
  String get downloadsEmpty =>
      'Non è stato ancora scaricato nulla.Scarica una regione dalla mappa e funzionerà senza segnale: riquadri, fermate e previsioni insieme.';

  @override
  String get onThisPhone => 'Su questo telefono';

  @override
  String get interrupted => 'Interrupted';

  @override
  String regionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count regioni',
      one: '1 regione',
    );
    return '$_temp0';
  }

  @override
  String stopCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fermate',
      one: '1 fermata',
    );
    return '$_temp0';
  }

  @override
  String estimatedSize(String size) {
    return '$size est.';
  }

  @override
  String deleteRegion(String name) {
    return 'Elimina $name';
  }

  @override
  String deleteRegionTitle(String name) {
    return 'Elimina $name?';
  }

  @override
  String deleteRegionBody(String size) {
    return 'Libera $size.La mappa e le relative fermate smettono di funzionare offline in quest\'area.';
  }

  @override
  String calibrationWithin(String percent) {
    return 'Le dimensioni stimate sono state entro il $percent% rispetto a quelle effettive.';
  }

  @override
  String calibrationUnder(String percent) {
    return 'Le dimensioni stimate sono state sbagliate del $percent% (sottostima).';
  }

  @override
  String calibrationOver(String percent) {
    return 'Le dimensioni stimate sono state sbagliate del $percent%(stima eccessiva).';
  }

  @override
  String get accountHeading => 'ACCOUNT';

  @override
  String get accountChecking => 'Verifica del tuo account…';

  @override
  String get accountSignedIn =>
      'Accesso effettuato. I tuoi registri si sincronizzano con gli altri dispositivi.';

  @override
  String get accountNone =>
      'Nessun account.Funziona tutto e rimane tutto su questo telefono.Aggiungine uno solo se desideri un secondo dispositivo o un modo per tornare indietro dopo aver perso questo.';

  @override
  String get accountCreate => 'Crea un account';

  @override
  String get accountCreateDetail =>
      'Passkey, Apple, Google o un collegamento e-mail.Nessuna password.';

  @override
  String get accountCreateUnavailable =>
      'Non ancora disponibile in questa versione.Tutto funziona senza uno: i tuoi dati risiedono su questo telefono.';

  @override
  String get accountSignOut => 'Esci';

  @override
  String get accountSignOutDetail =>
      'Conserva tutti i registri su questo telefono.';

  @override
  String get accountExport => 'Esporta i miei dati';

  @override
  String get accountExportDetail =>
      'Ogni riga conservata da questa app, come JSON.';

  @override
  String get accountManage => 'Gestisci abbonamento';

  @override
  String get accountManageDetail =>
      'Apre lo store.L\'annullamento viene effettuato lì, non qui.';

  @override
  String get accountDelete => 'Elimina tutto';

  @override
  String get accountDeleteDetail =>
      'Account e tutti i dati locali.Esporta prima: è definitivo.';

  @override
  String get accountSignedInToast =>
      'Accesso effettuato. Non è stato spostato nulla.';

  @override
  String get accountOffline =>
      'Nessuna connessione.Nel frattempo i tuoi dati sono al sicuro qui e nulla è stato modificato.';

  @override
  String get accountFailed =>
      'Operazione non completata.Non è stato cambiato nulla.';

  @override
  String get deleteAllTitle => 'Cancellare tutto?';

  @override
  String get deleteAllBody =>
      'Ogni registro, il profilo del tuo furgone e il tuo account.Questo non può essere annullato e ci vogliono fino a 30 giorni per finire dalla nostra parte.';

  @override
  String get coldTitle => 'Quanti giorni prima dovrai trasferirti?';

  @override
  String get coldBody =>
      'La maggior parte degli abitanti dei furgoni indovina.Stai per saperlo.';

  @override
  String get coldCta => 'Prepara il mio furgone';

  @override
  String get coldCtaHint => 'Tre domande, poi il tuo numero';

  @override
  String get coldFootnote => 'Circa un minuto · nessun account, nessuna carta';

  @override
  String get onboardingContinue => 'Continua';

  @override
  String get onboardingBack => 'Indietro';

  @override
  String get onboardingReviewEyebrow => 'REVIEW';

  @override
  String onboardingStepEyebrow(int step, int total) {
    return 'PASSO $step / $total';
  }

  @override
  String get onboardingReviewSpoken => 'Rivedi le tue risposte';

  @override
  String onboardingStepSpoken(int step, int total) {
    return 'Passaggio $step di $total';
  }

  @override
  String onboardingAnnouncement(String step, String title) {
    return '$step.$title';
  }

  @override
  String get rigTitle => 'Quale furgone?';

  @override
  String get rigSubtitle =>
      'Scegli il tuo veicolo base: conosciamo già le sue specifiche.';

  @override
  String get rigSearchLabel => 'Cerca furgoni per marca o modello';

  @override
  String get rigSearchHint => 'Cerca furgoni';

  @override
  String get rigNoMatches =>
      'Nessun furgone con quel nome.Inserisci le sue specifiche manualmente di seguito: quattro numeri sulla targhetta della portiera e li tratteremo come dati di fabbrica.';

  @override
  String rigRowSemantic(String name, String sub, int position, int total) {
    return '$name, $sub.$position di $total';
  }

  @override
  String get rigManualFigures =>
      'i tuoi dati: confrontali con il tuo V5C o titolo';

  @override
  String get rigFactoryData => 'confermato dai dati di fabbrica';

  @override
  String rigPayloadLine(String payload, String gvwr) {
    return '$payload di carico utile · GVWR $gvwr';
  }

  @override
  String get rigContinueHintDisabled => 'Scegli prima un furgone';

  @override
  String get rigContinueHint => 'Va al tuosistemi';

  @override
  String get rigFieldWheelbase => 'interasse (mm)';

  @override
  String get rigFieldRoof => 'altezza tetto (mm)';

  @override
  String get rigFieldKerb => 'peso a vuoto (kg)';

  @override
  String get rigFieldGvwr => 'GVWR (kg)';

  @override
  String get rigManualName => 'Il mio furgone';

  @override
  String get rigManualSub => 'inserito manualmente';

  @override
  String get rigUseTheseSpecs => 'Utilizza queste specifiche';

  @override
  String get rigSpecsSaved =>
      'Specifiche salvate: trattate come dati di fabbrica da qui in poi.';

  @override
  String rigErrorMissing(String field) {
    return 'Inserisci un $field.';
  }

  @override
  String rigErrorRange(String field, int min, int max, String unit) {
    return '$field dovrebbe essere compreso tra $min e$max $unit.';
  }

  @override
  String get rigErrorPayload =>
      'GVWR deve essere superiore al peso a vuoto, altrimenti il carico utile è pari a zero o negativo.';

  @override
  String get rigFieldNameWheelbase => 'interasse';

  @override
  String get rigFieldNameRoof => 'altezza tetto';

  @override
  String get rigFieldNameKerb => 'peso a bordo marciapiede';

  @override
  String get rigFieldNameGvwr => 'GVWR';

  @override
  String get systemsTitle => 'Il tuoSystems';

  @override
  String systemsSubtitle(String rig) {
    return 'I valori predefiniti sono tipici per una build $rig.Adatta al tuo.';
  }

  @override
  String get systemsContinueHint => 'Va a chi è a bordo';

  @override
  String systemsUnitsLabel(String units) {
    return '$units unità';
  }

  @override
  String get systemsWeightTitle => 'Peso, tutto pieno';

  @override
  String systemsWeightValue(String total, String limit) {
    return '$total di $limit';
  }

  @override
  String get systemsWeightNote =>
      'Stima in base alle tue cifre più una conversione tipica.Niente qui ti impedisce di costruirlo.';

  @override
  String get systemsFreshWater => 'Acqua dolce';

  @override
  String get systemsFreshWaterSemantic => 'Capacità acqua dolce';

  @override
  String get systemsGreyTank => 'Serbatoio grigio';

  @override
  String get systemsGreyTankSemantic => 'Capacità serbatoio grigio';

  @override
  String get systemsGreyCassette => 'Cassetta';

  @override
  String get systemsGreyBlack => 'Serbatoio nero';

  @override
  String get systemsGreyNone => 'Nessuno';

  @override
  String get systemsBattery => 'Batteria di servizio';

  @override
  String get systemsBatterySemantic => 'Capacità batteria di servizio';

  @override
  String systemsBatteryAh(String ah) {
    return '${ah}Ah';
  }

  @override
  String systemsBatteryAmpHours(String ah) {
    return '$ah ore amp';
  }

  @override
  String get systemsChemLifepo4 => 'LiFePO₄';

  @override
  String get systemsChemAgm => 'AGM';

  @override
  String get systemsChemLead => 'Lead-acid';

  @override
  String systemsChemNoteLifepo4(String usable) {
    return 'LiFePO₄ ti dà circa il 90% di quello — $usable Ah utilizzabile.';
  }

  @override
  String systemsChemNoteAgm(String usable) {
    return 'AGM ti dà circa il 50% di quello— $usable Ah utilizzabile.';
  }

  @override
  String get systemsChemNoteLead =>
      'Il piombo-acido fornisce circa il 50% e odia i cicli profondi.';

  @override
  String get systemsSolar => 'Pannello solare';

  @override
  String get systemsSolarSemantic => 'Dimensioni del pannello solare';

  @override
  String systemsSolarW(String watts) {
    return '$watts W';
  }

  @override
  String systemsSolarWatts(String watts) {
    return '$watts watt';
  }

  @override
  String systemsBottleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count bottiglie',
      one: '1 bottiglia',
    );
    return '$_temp0';
  }

  @override
  String get systemsHeaterLabel => 'Carburante per riscaldatore';

  @override
  String get systemsHeaterDiesel => 'Diesel';

  @override
  String get systemsHeaterPropane => 'Propane';

  @override
  String get systemsHeaterNote =>
      'Un riscaldatore diesel continua ad assorbire energia dalla ventola: non tocca mai le bottiglie.';

  @override
  String get widgetPromptEyebrow => 'IL TUONUMERO, FUORI DALL\'APP';

  @override
  String get widgetPromptTitle => 'Mettilo sulla schermata iniziale.';

  @override
  String get widgetPromptIos =>
      'Tocca e tieni premuta la schermata iniziale, tocca Modifica, quindi Aggiungi widget e cerca Vantera.';

  @override
  String get widgetPromptAndroid =>
      'Tocca e tieni premuta la schermata iniziale, tocca Widget, quindi trova Vantera.';

  @override
  String get widgetPromptDismiss => 'Capito';

  @override
  String get payoffEyebrow => 'IL TUO REALELIVELLI';

  @override
  String payoffChange(String from, String to) {
    return '$from → $to';
  }

  @override
  String get payoffBody =>
      'Questo è il piano di oggi sui livelli che hai appena registrato, invece che sui serbatoi pieni.Gli altri sono ancora considerati completi finché non li registri.';

  @override
  String get heroDeltaYesterday => 'SINCE IERI';

  @override
  String heroDeltaDaysAgo(int days) {
    return 'SINCE $days GIORNI FA';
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
    return '$resource è ciò che decide oggi.';
  }

  @override
  String get heroDeltaHint => 'Apreil tuo programma di sette giorni';

  @override
  String get crewTitle => 'Chi c\'è a bordo?';

  @override
  String get crewSubtitle => 'Scala acqua ed elettricità con le persone.';

  @override
  String get crewSolo => 'Solo io';

  @override
  String get crewDuo => 'Due di noi';

  @override
  String get crewKids => 'Due + bambini';

  @override
  String get crewDog => '+ cane';

  @override
  String get crewDogLabel => 'Viaggiare con un cane';

  @override
  String get crewContinueHint => 'Vai alle tue risposte, per controllare';

  @override
  String get summaryTitle => 'Controlla questofinito.';

  @override
  String get summarySubtitle =>
      'Tocca qualsiasi cosa per cambiarlo.Il numero è valido solo quanto questo.';

  @override
  String get summaryVan => 'Van';

  @override
  String get summaryNotChosen => 'Non scelto';

  @override
  String summaryGreyValue(String size, String type) {
    return '$size · $type';
  }

  @override
  String get summaryBattery => 'Batteria';

  @override
  String summaryBatteryValue(String ah, String chem) {
    return '$ah Ah · $chem';
  }

  @override
  String get summarySolar => 'Solare';

  @override
  String summaryPropaneValue(String bottles, String size) {
    return '$bottles ×$size';
  }

  @override
  String get summaryCrew => 'Crew';

  @override
  String get summaryWeightNote =>
      'Il peso non cambia i tuoi giorni fuori rete, cambia se sei legale.';

  @override
  String summaryRowSemantic(String label, String value) {
    return '$label: $value';
  }

  @override
  String summaryRowSemanticDetail(String label, String value, String detail) {
    return '$label: $value, $detail';
  }

  @override
  String get summaryEdit => 'Modifica';

  @override
  String get summaryGuessEyebrow => 'PRIMA CHE TE LO DICIAMO';

  @override
  String get summaryGuessQuestion => 'Quanti giorni pensi che dureresti?';

  @override
  String get summaryGuessNote =>
      'Nessuna risposta sbagliata: vogliamo solo prima il tuo istinto.';

  @override
  String get summaryGuessTwoDays => '2 giorni';

  @override
  String get summaryGuessFourDays => '4 giorni';

  @override
  String get summaryGuessWeek => 'una settimana';

  @override
  String get summaryGuessWeekOrMore => 'una settimana oaltro';

  @override
  String get summaryGuessWeekLabel => 'Una settimana';

  @override
  String get summaryGuessLongerLabel => 'Più lunga';

  @override
  String get summaryCtaDisabled => 'Scegli un\'ipotesi sopra';

  @override
  String get summaryCta => 'Mostrami il numero';

  @override
  String get summaryCompleteFailed => 'Non è stato salvato.Riprova.';

  @override
  String get locationBackTooltip => 'Torna al tuo numero';

  @override
  String get locationPrivacy =>
      'Non è stato caricato nulla.La tua posizione non viene mai lasciata al telefono.';

  @override
  String get locationOpenDeviceSettings =>
      'Apri le impostazioni del dispositivo';

  @override
  String get locationOpenAppSettings => 'Apri le impostazioni dell\'app';

  @override
  String get locationFinding => 'Ti ho trovato…';

  @override
  String get locationAllow => 'Consenti posizione';

  @override
  String get locationTryAgain => 'Riprova';

  @override
  String get locationNotNow => 'Non ora';

  @override
  String get locationContinueWithout => 'Continua anche senza';

  @override
  String get locationAskTitle =>
      'Abbiamo bisogno della tua posizione per una cosa: la luce solare.';

  @override
  String get locationAskBody =>
      'La resa solare cambia enormemente in base alla latitudine e alla stagione.Senza di esso staremmo indovinando la tua potenza.';

  @override
  String get locationGrantedTitle => 'Capito.';

  @override
  String get locationGrantedBody =>
      'Le tue cifre solari ora usano il sole dove ti trovi effettivamente.';

  @override
  String get locationApproximateDetail =>
      'Il tuo telefono ci ha fornito una posizione approssimativa, che è tutto ciò di cui ha bisogno un modello solare: la latitudine fino a pochi chilometri più vicini è molto più precisa della previsione stessa.';

  @override
  String get locationDeniedTitle => 'Nessun problema, tutto fermofunziona.';

  @override
  String get locationDeniedBody =>
      'Solar torna a una tipica giornata di mezza stagione, che è più o meno quella giusta per la maggior parte dell\'anno e conservativa in inverno.';

  @override
  String get locationDeniedDetail =>
      'Puoi attivare la geolocalizzazione in un secondo momento dalle impostazioni e il numero diventerà più nitido nel momento in cui lo fai.';

  @override
  String get locationBlockedTitle => 'La posizione è bloccata per questa app.';

  @override
  String get locationBlockedBody =>
      'Il tuo telefono non mostrerà più la finestra di dialogo di autorizzazione: deve essere modificata inImpostazioni.';

  @override
  String get locationBlockedDetail =>
      'Se preferisci, continua senza.Il sole torna a una tipica giornata di mezza stagione e tutto il resto rimane inalterato.';

  @override
  String get locationServiceOffTitle =>
      'I servizi di localizzazione sono disattivati.';

  @override
  String get locationServiceOffBody =>
      'Si tratta di un passaggio a livello di dispositivo, non di un\'autorizzazione per l\'app: nessuna app può vedere dove ti trovi finché non viene riattivata.';

  @override
  String get locationServiceOffDetail =>
      'Se preferisci, continua senza.Il sole torna a una tipica giornata di mezza stagione.';

  @override
  String get locationNoFixTitle => 'Impossibile trovare una soluzione.';

  @override
  String get locationNoFixBody =>
      'L\'autorizzazione è concessa, ma il tuo telefono non ha posizione in questo momento: di solito all\'interno, sottoterra o con avvio a freddo.';

  @override
  String get locationNoFixDetail =>
      'Riprova o prosegui: lo ritireremo la prossima volta che apri l\'app da qualche parte con vista sul cielo.';

  @override
  String get keepMyNumberLive => 'Inizia la mia prova gratuita';

  @override
  String get explainTitle => 'L\'aritmetica';

  @override
  String get explainSubtitle =>
      'Mostriamo il nostro lavoro.Lo controllerai comunque.';

  @override
  String get explainEstimates =>
      'Queste sono stime basate sulla tua configurazione.Registra i tuoi riempimenti e questo diventa specifico per te: sei furgoni su dieci si trovano all\'interno dell\'8% al quinto riempimento e cinque su sei dopo sei settimane.';

  @override
  String get explainWhyThisOne => 'PERCHÉ QUESTO';

  @override
  String explainBinding(String binding) {
    return 'Ognuno di questi divide una capacità per una tariffa.$binding fornisce la risposta più piccola, quindi è il tuo limite.';
  }

  @override
  String explainCloseCall(String names) {
    return 'Ognuno di questi divide una capacità per una velocità.$names atterrano entro il margine l\'uno dall\'altro, quindi non faremo finta di sapere quale colpirai per primo.La registrazione di alcuni riempimenti li separa.';
  }

  @override
  String explainHeadroom(String resource, String duration, String days) {
    return 'Il successivo è $resource a $duration — $days giorni di headroom che non utilizzi.';
  }

  @override
  String explainListAnd(String items, String last) {
    return '$items e $last';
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
    return 'tra $low e $high';
  }

  @override
  String get revealYourAutonomy => 'PUOI STARE FUORI';

  @override
  String revealYouSaid(String guess) {
    return 'HAI DETTO $guess';
  }

  @override
  String revealHeroSemantic(String duration) {
    return 'Puoi stare fuori $duration';
  }

  @override
  String revealGapMore(String delta) {
    return 'Questo è $delta più di tepensato.';
  }

  @override
  String revealGapLess(String delta) {
    return 'È $delta meno di quanto pensavi.';
  }

  @override
  String revealGapAtLeastMore(String delta) {
    return 'È almeno $delta più di quanto pensavi.';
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
    return 'È almeno $delta meno di quanto pensavi.';
  }

  @override
  String horizonUntil(String weekday) {
    return 'Stai bene finché non $weekday.';
  }

  @override
  String get horizonTodayMorning => 'Non finiscimattina.';

  @override
  String get horizonTodayAfternoon => 'Sei a secco questo pomeriggio.';

  @override
  String get horizonTodayEvening => 'Sei a secco stasera.';

  @override
  String get horizonTodayNight => 'Sei a secco stasera.';

  @override
  String get horizonTomorrowMorning => 'Sei a secco domani mattina.';

  @override
  String get horizonTomorrowAfternoon => 'Sei a secco domani pomeriggio.';

  @override
  String get horizonTomorrowEvening => 'Sei a secco domani sera.';

  @override
  String get horizonTomorrowNight => 'Sei a secco domani sera.';

  @override
  String get horizonBeyond =>
      'Più di una settimana fuori.Lo restringeremo man mano che arrivano le previsioni.';

  @override
  String get revealSharpenSolar => 'Affila il mio solare';

  @override
  String get revealSkip => 'Vai al risultato';

  @override
  String get revealWhatWouldFixIt => 'Cosa mi darebbe più tempo?';

  @override
  String get revealWhatWouldFixItHint =>
      'Sposta la tua build e guarda il numero che segue';

  @override
  String get tuneTitle => 'Cosa ti darebbe più tempo?';

  @override
  String get tuneSubtitle => 'Sposta qualsiasi cosa.Il numero segue.';

  @override
  String get tuneDisclaimer =>
      'Niente qui cambia la tua build: è la stessa corsa aritmetica contro un furgone che potresti avere.';

  @override
  String get tuneHowWeGotThis => 'Come abbiamo ottenuto questo';

  @override
  String get tuneFreshWater => 'Acqua dolce';

  @override
  String get tuneGreyWater => 'Acqua grigia';

  @override
  String get tuneGreyTank => 'Serbatoio grigio';

  @override
  String get tunePropaneBottles => 'Propanobottiglie';

  @override
  String get tuneSolar => 'Solare';

  @override
  String get tuneBattery => 'Batteria';

  @override
  String tuneWatts(String value) {
    return '$value W';
  }

  @override
  String tuneAmpHours(String value) {
    return '$value Ah';
  }

  @override
  String get confirmedTitle => 'Sei entrato. La prova è iniziata.';

  @override
  String get confirmedTrialEndsPrefix => 'La tua prova termina il';

  @override
  String get confirmedRemindSuffix =>
      '.Annulla in qualsiasi momento nelle impostazioni di abbonamento del tuo negozio.';

  @override
  String get confirmedLogFirstPrefix =>
      'Una cosa da fare prima: registra il tuo livello d\'acqua attuale.Questo è ciò che trasforma la nostra stima in';

  @override
  String get confirmedYour => 'tuo';

  @override
  String get confirmedNumberSuffix => 'numero.';

  @override
  String get confirmedLogMyLevels => 'Registra i miei livelli';

  @override
  String get confirmedLater => 'Lo farò più tardi';

  @override
  String get logActionFillWater => 'Acqua dolce riempita';

  @override
  String get logActionDumpGrey => 'Scaricata grigia';

  @override
  String get logActionFillPropane => 'Rabboccata con propano';

  @override
  String get logActionShorePower => 'A terraalimentazione';

  @override
  String get logConfirmFillWater => 'Acqua dolce registrata.';

  @override
  String get logConfirmDumpGrey => 'Discarica grigia registrata.';

  @override
  String get logConfirmFillPropane => 'Propano registrata.';

  @override
  String get logConfirmShorePower => 'Alimentazione da terra registrata.';

  @override
  String get logFullHintWater => 'riempito fino all\'inizio';

  @override
  String get logFullHintGrey => 'svuotato completamente';

  @override
  String get logFullHintPropane => 'bottiglie piene';

  @override
  String get logFullHintPower => 'batteria tornata al massimo';

  @override
  String get logModeFilledUp => 'Piena';

  @override
  String get logModeEmptied => 'Svuotata';

  @override
  String get logModeAdded => 'Aggiunto';

  @override
  String get logModeDumped => 'Scaricato';

  @override
  String get logModeTankReads => 'Lettura del serbatoio';

  @override
  String get logIt => 'Logit';

  @override
  String get logStepLess => 'Meno';

  @override
  String get logStepMore => 'Più';

  @override
  String get logExactTitle => 'Importo esatto';

  @override
  String get logExactHint => 'Inserisci un importo esatto';

  @override
  String logExactRange(String min, String max) {
    return 'Inserisci un numero compreso tra $min e $max';
  }

  @override
  String logLevelSemantic(String action) {
    return '$action livello';
  }

  @override
  String logPercentSemantic(int percent) {
    return '${percent}percentuale';
  }

  @override
  String logAmountSemantic(String action, String amount) {
    return '$action, $amount';
  }

  @override
  String get modelShiftEyebrow => 'MODELLO MATURATO';

  @override
  String modelShiftLead(String noun) {
    return 'Il tuo $noun attuale è';
  }

  @override
  String modelShiftRate(String rate) {
    return '$rate/giorno';
  }

  @override
  String modelShiftMiddle(String prior) {
    return ', non il $prior che avevamo ipotizzato.Il tuo numero';
  }

  @override
  String modelShiftGain(String days, String direction) {
    return 'ha appena ricevuto $days giorni $direction';
  }

  @override
  String get modelShiftLonger => 'longer';

  @override
  String get modelShiftShorter => 'shorter';

  @override
  String get modelShiftBody =>
      'Abbiamo dati sufficienti.Passaggio dalle stime al consumo effettivo.';

  @override
  String get modelShiftNounWater => 'uso dell\'acqua';

  @override
  String get modelShiftNounGrey => 'produzione di acque grigie';

  @override
  String get modelShiftNounPower => 'assorbimento di energia';

  @override
  String get modelShiftNounPropane => 'uso del propano';

  @override
  String get analyticsTitle => 'Aiuta a migliorare l\'app';

  @override
  String get analyticsBody =>
      'Disattivato per impostazione predefinita.L\'attivazione invia quali schermate hai raggiunto e approssimativamente quanto lontano ti porta la tua configurazione, in bande anziché in cifre esatte.Mai la tua posizione, mai i tuoi registri, mai nulla che identifichi te o il tuo furgone.Puoi disattivarlo di nuovo in qualsiasi momento.';

  @override
  String get buildTitle => 'La tua build';

  @override
  String get buildSubtitle => 'Sposta qualsiasi cosa.Segue il numero.';

  @override
  String get buildFreshWater => 'Acqua dolce';

  @override
  String get buildGreyWater => 'Acque grigie';

  @override
  String get buildBattery => 'Batteria';

  @override
  String get buildSolar => 'Solare';

  @override
  String buildAmpHours(String value) {
    return '$value Ah';
  }

  @override
  String buildWatts(String value) {
    return '$value W';
  }

  @override
  String get buildCrew => 'Equipaggio';

  @override
  String get buildCrewSolo => 'Solo';

  @override
  String get buildCrewTwo => 'Due';

  @override
  String get buildCrewTwoKids => 'Due + bambini';

  @override
  String get buildSave => 'Salva nella mia build';

  @override
  String get buildSaved => 'Build saved.';

  @override
  String get buildSaveFailed =>
      'Couldn\'t save your build. Your changes are still here.';

  @override
  String get buildDiscard => 'Elimina';

  @override
  String get buildDiscardTitle => 'Discard changes?';

  @override
  String get buildDiscardBody =>
      'Your edited setup hasn\'t been saved. Discard it and go back to your saved build?';

  @override
  String get buildShare => 'Condividi la mia configurazione';

  @override
  String get shareEmpty =>
      'Sto calcolando quanto dura il mio furgone fuori rete.';

  @override
  String shareFresh(String amount) {
    return '${amount}fresh';
  }

  @override
  String shareGrey(String amount) {
    return 'PH_0__ grigio';
  }

  @override
  String shareSolar(String watts) {
    return '$watts W solar';
  }

  @override
  String get buildOfflineMaps => 'Mappe e archiviazione offline';

  @override
  String get buildSubscription => 'Abbonamento';

  @override
  String get buildDiagnostics => 'Diagnostica';

  @override
  String get notifyHeading => 'NOTIFICHE';

  @override
  String get notifyVanLabel => 'Il tuo furgone';

  @override
  String get notifyVanDetail =>
      'Serbatoi, alimentazione ele previsioni: solo quando qualcosa sta per cambiare ciò che puoi fare.Ha funzionato su questo telefono, quindi arrivano senza segnale.';

  @override
  String get notifySilent => 'Off.Non ti informeremo di nulla.';

  @override
  String notifyQuietHours(String from, String until, int cap) {
    return 'Non verrà mai inviato nulla tra le $from:00 e le $until:00 e mai più di $cap in una settimana.Disattivali entrambi e non diciamo nulla.';
  }

  @override
  String get notifyOngoingLabel => 'Mantieni il numero nell\'ombra';

  @override
  String get notifyOngoingDetail =>
      'Una notifica silenziosa e permanente che mostra quanto tempo ti resta.Non fa mai rumore e non conta mai ai fini del limite settimanale.';

  @override
  String get notifyObserveLabel => 'Lascia che l\'app noti dove mi trovo';

  @override
  String get notifyObserveDetail =>
      'Una posizione fissa ogni volta che apri l\'app, utilizzata per calcolare in quali giorni hai guidato.Non viene inviato nulla da nessuna parte.';

  @override
  String get notifyOffWhat => 'Le notifiche sono disattivate per Vantera.';

  @override
  String get notifyOffKnown =>
      'Non arriverà nulla finché non le riattivi: tutto il resto nell\'app rimane inalterato.';

  @override
  String get notifyOpenSettings => 'Apri le impostazioni delle notifiche';

  @override
  String get whatIfWouldBe => 'WOULD BE';

  @override
  String whatIfNoChange(String resource) {
    return 'Non lo sposta: $resource è ancora esauritoprimo.';
  }

  @override
  String whatIfLimit(String resource, String days) {
    return 'PH_0__ è il limite · $days';
  }

  @override
  String get factCost => 'Costo';

  @override
  String get factAccess => 'Accesso';

  @override
  String get factFitting => 'Raccordo';

  @override
  String get factWaterPressure => 'Pressione acqua';

  @override
  String get factOperator => 'Operatore';

  @override
  String get factHeightBarrier => 'Altezza barriera';

  @override
  String get factNotKnown => 'Nonnoto';

  @override
  String get disagreementTitle => 'I rapporti non sono d\'accordo';

  @override
  String disagreementCount(int count, String verdict) {
    return '$count × $verdict';
  }

  @override
  String disagreementBodyNoConsensus(String counts) {
    return '$counts.Qui non c\'è niente di deciso.';
  }

  @override
  String disagreementBody(String counts, String verdict) {
    return '$counts.Qui non c\'è niente di deciso: il rapporto più recente dice $verdict.';
  }

  @override
  String get verdictWorking => 'working';

  @override
  String get verdictBlocked => 'bloccato';

  @override
  String get verdictClosed => 'chiuso definitivamente';

  @override
  String get verdictPriceChanged => 'prezzo modificato';

  @override
  String get verdictBarrierWrong => 'altezza barriera errata';

  @override
  String get verdictMoved => 'spostato';

  @override
  String get verdictBroken => 'rotto';

  @override
  String get reportSheetTitle => 'Cosa c\'è che non va?';

  @override
  String get reportSheetNoteHint => 'C\'è altro?(facoltativo)';

  @override
  String get reportSheetTakePhoto => 'Scatta una foto';

  @override
  String get reportSheetChoosePhoto => 'Scegli dalla libreria';

  @override
  String get photoDeniedTitle => 'L\'accesso è disattivato';

  @override
  String get photoDeniedBody =>
      'Vantera ha bisogno dell\'accesso per allegare una foto alla tua segnalazione.Puoi attivarla nelle impostazioni del telefono per questa app: le foto rimarranno comunque su questo telefono.';

  @override
  String get reportSheetPhotoAttached => 'Foto allegata · rimuovi';

  @override
  String get reportSheetSubmit => 'Invia segnalazione';

  @override
  String reportSheetPhotoRejected(String reason) {
    return 'Foto non utilizzabile: $reason';
  }

  @override
  String get reportSheetThanks => 'Segnalata: grazie';

  @override
  String get reportSheetRateLimited =>
      'Sono tantissime segnalazioni.Riprova a breve.';

  @override
  String get detailOwnPhotoNote =>
      'La tua foto.Memorizzato su questo telefono, non condiviso.';

  @override
  String get detailPhotoMissing =>
      'Your photo for this stop is no longer on this phone. Take a new one below to attach it again.';

  @override
  String get directions => 'Indicazioni';

  @override
  String get details => 'Dettagli';

  @override
  String get detailConfirm => 'Conferma';

  @override
  String get detailConfirmed => 'Confermato';

  @override
  String get detailReportProblem => 'Segnala un problema';

  @override
  String get detailConfirmThanks => 'Confermato — grazie';

  @override
  String get detailConfirmFailed => 'Non è stato salvato.Riprova.';

  @override
  String get detailLoadFailedTitle => 'Impossibile caricare questa fermata';

  @override
  String get detailLoadFailedBody =>
      'Lettura non riuscita: la fermata potrebbe essere ancora su questo telefono.Torna indietro e riprova.';

  @override
  String get detailConfirmRateLimited =>
      'Ci sono molte conferme.Riprova a breve.';

  @override
  String noMapsApp(String coordinate) {
    return 'Nessuna app per le mappe — $coordinate';
  }

  @override
  String noMapsAppCopied(String coordinate) {
    return 'Nessuna app per le mappe — $coordinate copiata';
  }

  @override
  String get detailAttribution =>
      'Dati © Collaboratori di OpenStreetMap, ODbL.Le segnalazioni della community provengono da persone che si trovavano qui.';

  @override
  String get detailMissingTitle => 'Fermata non scaricata';

  @override
  String get detailMissingBody =>
      'Questa fermata non si trova in nessuna regione su questo telefono.Scarica la regione in cui si trova e sarà qui, senza segnale.';

  @override
  String get nearestWater => 'Acqua dolce più vicina';

  @override
  String get nearestGrey => 'Discarica grigia più vicina';

  @override
  String get nearestPropane => 'Propane più vicino';

  @override
  String get nearestHookup => 'Collegamento più vicino';

  @override
  String get nearestNoLocation =>
      'Aggiungi la tua posizione per vedere le fermate vicino a te';

  @override
  String get nearestNoStops =>
      'Nessuna fermata memorizzata nella cache per quest\'areaancora';

  @override
  String nearestBest(String name, int minutes) {
    return '$name · $minutes min deviazione';
  }

  @override
  String get listEmptyNoLocationTitle => 'Ancora nessuna posizione';

  @override
  String get listEmptyNoLocationBody =>
      'Le fermate sono classificate in base alla distanza che ti portano fuori dal percorso, quindi è necessario sapere dove ti trovi.';

  @override
  String get listEmptyNoTilesTitle => 'Nessuna mappa in questa build';

  @override
  String get listEmptyNoTilesBody =>
      'Questa build non ha alcuna origine di riquadri configurata, quindi le fermate possono essere elencate ma non disegnate.La classifica funziona ancora.';

  @override
  String get listEmptyNoDataTitle => 'Non è stato scaricato nulla qui';

  @override
  String get listEmptyNoDataBody => 'No stops saved for this area yet.';

  @override
  String listSemanticDetour(int minutes) {
    return '$minutes deviazione al minuto';
  }

  @override
  String get listSemanticEstimated => 'estimated';

  @override
  String listSemanticKilometres(int km) {
    return '$km chilometri di distanza';
  }

  @override
  String listSemanticDistance(String distance) {
    return '$distance di distanza';
  }

  @override
  String get listSemanticBlocked => 'segnalato bloccato';

  @override
  String minutesShort(int minutes) {
    return '${minutes}min';
  }

  @override
  String kilometresShort(int km) {
    return 'PH_0__ km';
  }

  @override
  String kilometresApprox(int km) {
    return '~$km km';
  }

  @override
  String freshnessBlocked(String ago) {
    return 'Segnalato bloccato $ago';
  }

  @override
  String freshnessVans(int count, String ago) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Confermato da ${count}furgoni · ultimo $ago',
      one: 'Confermato da 1 furgone · $ago',
    );
    return '$_temp0';
  }

  @override
  String freshnessConfirmed(String ago) {
    return 'Ultimo confermato $ago';
  }

  @override
  String agoMonths(int count) {
    return '$count mesi fa';
  }

  @override
  String agoWeeks(int count) {
    return '$count settimane fa';
  }

  @override
  String agoDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count giorni fa',
      one: '1 giorno fa',
    );
    return '$_temp0';
  }

  @override
  String agoHours(int count) {
    return '$count h fa';
  }

  @override
  String get agoJustNow => 'proprio adesso';

  @override
  String cardDetour(int minutes) {
    return '$minutes deviazione minima';
  }

  @override
  String cardDetourEstimated(int minutes) {
    return '~$minutes deviazione minima, stimata';
  }

  @override
  String get chipPotableWater => 'Acqua potabile';

  @override
  String get chipBlack => 'Nero';

  @override
  String get chipLpg => 'GPL';

  @override
  String get chipShorePower => 'Shorepotenza';

  @override
  String chipHeightLimit(String height) {
    return 'PH_0__ limite';
  }

  @override
  String get chipHeightUnknown => 'Altezza sconosciuta';

  @override
  String get back => 'Indietro';

  @override
  String get forecastTitle => 'Prossimi 7 giorni';

  @override
  String get forecastPlanEyebrow => 'IL PIANO';

  @override
  String get forecastEmpty =>
      'Non è ancora possibile elaborare alcun piano: registra un livello o due e torna indietro.';

  @override
  String get forecastRefreshFailed =>
      'Couldn\'t refresh the forecast. Showing the last saved plan.';

  @override
  String get forecastLive => 'Liveprevisione.';

  @override
  String forecastLiveKnown(String age) {
    return 'Aggiornata $age.';
  }

  @override
  String get forecastCached => 'Previsione memorizzata nella cache.';

  @override
  String forecastCachedKnown(String age) {
    return 'Ultimo aggiornamento $age — nessuna connessione da.';
  }

  @override
  String get forecastClimatology =>
      'Nessuna previsione per parte di questa settimana.';

  @override
  String get forecastClimatologyKnown =>
      'Utilizzo della media stagionale per la zona in cui ti trovi.';

  @override
  String get today => 'Oggi';

  @override
  String get tomorrow => 'Domani';

  @override
  String forecastDaySemantic(
    String when,
    String limitedBy,
    String remaining,
    String weather,
  ) {
    return '$when, limitato da $limitedBy, $remaining a sinistra, $weather';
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
  String get weatherTypicalSun => 'tipicamentesole';

  @override
  String weatherSunHours(String value) {
    return 'PH_0__ sole-h';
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
  String get rungSeasonal => 'stagionale';

  @override
  String get rungNoData => 'no dati';

  @override
  String get spokenFreshWater => 'acqua dolce';

  @override
  String get spokenGreyWater => 'grigiowater';

  @override
  String get spokenPower => 'power';

  @override
  String get spokenPropane => 'propano';

  @override
  String get spokenBattery => 'la batteria';

  @override
  String whyRunsOutFirst(String resource) {
    return '$resource si esaurisce per prima in questo giorno.';
  }

  @override
  String whyRange(String low, String high, String basis) {
    return 'Tra $low e $high a questo ritmo — $basis.';
  }

  @override
  String get whyBasisToday => 'il tempo di oggi è il più noto';

  @override
  String whyBasisDay(int day) {
    return 'giorno $day della previsione';
  }

  @override
  String caveatAssumingFull(String resources) {
    return 'Presupponendo i serbatoi pieni: ancora nulla registrato per $resources.Registra un livello e questo piano diventa una misurazione anziché un\'ipotesi.';
  }

  @override
  String caveatList(String items, String last) {
    return '$items e $last';
  }

  @override
  String get diagnosticsTitle => 'Diagnostica';

  @override
  String get clockSkewWhat => 'L\'orologio del tuo telefono si è spostato.';

  @override
  String clockSkewKnown(String duration) {
    return 'Alcuni dei tuoi registri sono datati $duration in futuro, quindi gli orari nell\'app potrebbero essere sbagliati finché non vengono aggiornati.I livelli e i totali non subiscono modifiche.';
  }

  @override
  String durationDays(int count) {
    return '$count giorni';
  }

  @override
  String durationHours(int count) {
    return '$count ore';
  }

  @override
  String get diagnosticsRecentErrors => 'ERRORI RECENTI';

  @override
  String get diagnosticsNoErrors =>
      'Non è andato storto nulla in questa sessione.';

  @override
  String get diagnosticsBreadcrumbs => 'BREADCRUMBS';

  @override
  String get diagnosticsNoBreadcrumbs => 'Ancora niente registrato.';

  @override
  String get diagnosticsExport => 'Esportasupport bundle';

  @override
  String get diagnosticsExportHint =>
      'Apre il foglio di condivisione con un file di report.Non contiene dati sulla posizione.';

  @override
  String get diagnosticsExportNoDb =>
      'Niente da esportare: impossibile aprire il database a questo avvio.';

  @override
  String get diagnosticsExportFailed =>
      'Impossibile creare il pacchetto.Riprova.';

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
      'Il pacchetto elenca conteggi, versioni e messaggi di errore.Non contiene mai le tue posizioni, i contenuti del tuo registro o la tua email.';

  @override
  String get recent => 'RECENT';

  @override
  String get last14Days => 'ULTIMI 14 GIORNI';

  @override
  String get yourLog => 'Il tuo registro';

  @override
  String get worksOffline => 'funziona offline · sincronizza più tardi';

  @override
  String get opensAmountEntry => 'Apre la voce importo';

  @override
  String get filterAll => 'Tutti';

  @override
  String get filterFresh => 'Fresh';

  @override
  String get logEmptyFilteredTitle => 'Ancora niente qui';

  @override
  String get logEmptyTitle => 'Ancora nessuna voce';

  @override
  String get logEmptyFilteredBody =>
      'Non è stato registrato nulla per questa risorsa.Altre risorse potrebbero avere voci.';

  @override
  String get logEmptyBody =>
      'Il tuo numero è una stima dalla tua configurazione fino a quando non registri un riempimento o uno scarico.Il primo è quello che insegna di più al modello.';

  @override
  String get logLoadFailedWhat => 'Impossibile caricare il registro.';

  @override
  String get logLoadFailedKnown =>
      'Le tue voci sono ancora salvate su questo telefono: riavvia l\'app per riprovare.';

  @override
  String logReads(String amount) {
    return 'legge $amount';
  }

  @override
  String get logWaitingToSync => 'in attesa di sincronizzazione';

  @override
  String get logRowFresh => 'Acqua dolce';

  @override
  String get logRowGrey => 'Grigiowater';

  @override
  String get logRowPropane => 'Propane';

  @override
  String get logRowPower => 'Power';

  @override
  String get undoFailed => 'Impossibile ripristinare la voce.';

  @override
  String get recentUnavailable =>
      'Impossibile caricare le voci recenti.Sono ancora salvati su questo telefono.';

  @override
  String get resourceNoEntries => 'Ancora nessuna voce per questa risorsa.';

  @override
  String get resourceMissingTitle => 'Non adattato';

  @override
  String resourceMissingBody(Object resource) {
    return 'Nessun sistema $resource è impostato per questo furgone, quindi non c\'è niente qui da misurare.';
  }

  @override
  String percentAccurate(int percent) {
    return '$percent% accurato';
  }

  @override
  String modelAccurateSemantic(int percent) {
    return 'modello $percent accurato percentuale';
  }

  @override
  String vsEstimate(String delta) {
    return '$delta% rispetto a stimato.';
  }

  @override
  String get chartCaptionMeasured =>
      'Le barre sono quelle che hai usato.La linea tratteggiata è ciò che abbiamo stimato.';

  @override
  String get chartCaptionEstimated =>
      'Non è stato ancora registrato nulla in questa finestra: la linea tratteggiata è la nostra stima per la tua configurazione.';

  @override
  String get confidenceEstimated => 'stimata dalla tua configurazione';

  @override
  String get confidenceLearning => 'imparata dai tuoi registri';

  @override
  String get confidenceMeasured => 'misurata dai tuoitronchi';

  @override
  String get unitSpokenLitres => 'litri';

  @override
  String get unitSpokenGallons => 'galloni';

  @override
  String get unitSpokenKilograms => 'chilogrammi';

  @override
  String get unitSpokenPounds => 'libbre';

  @override
  String get unitSpokenWattHours => 'wattora';

  @override
  String get breakdownShowers => 'docce';

  @override
  String get breakdownDishes => 'piatti';

  @override
  String get breakdownDrinkingCooking => 'bere +cucina';

  @override
  String get breakdownHygiene => 'igiene';

  @override
  String get breakdownDog => 'cane';

  @override
  String get breakdownShowerDishesHygiene => 'doccia + stoviglie + igiene';

  @override
  String get breakdownCaptured => 'catturato';

  @override
  String get breakdownGenerated => 'generato';

  @override
  String get breakdownLoad => 'carico';

  @override
  String get breakdownSolar => 'solare';

  @override
  String get breakdownAlternator => 'alternatore';

  @override
  String get breakdownFridge => 'frigorifero';

  @override
  String get breakdownDevices => 'dispositivi';

  @override
  String get breakdownWaterPump => 'pompa acqua';

  @override
  String get breakdownHeaterFan => 'ventola riscaldatore';

  @override
  String get breakdownInverterIdle => 'inverteridle';

  @override
  String get breakdownParasitic => 'parasitic';

  @override
  String get breakdownCooking => 'cooking';

  @override
  String get breakdownHeating => 'heating';

  @override
  String get downloadsLoadFailedWhat =>
      'I tuoi download non possono essere elencati.';

  @override
  String get downloadsLoadFailedKnown =>
      'Le mappe stesse sono ancora su questo telefono.';

  @override
  String get deleteRegionFailed =>
      'Impossibile eliminare il download.È ancora su questo telefono.';

  @override
  String get nearestUnavailable => 'Impossibile controllare le fermate vicine';

  @override
  String get stopsLoadFailed =>
      'Impossibile caricare le fermate.I tuoi download sono ancora su questo telefono.';

  @override
  String get reportSheetFailed =>
      'Impossibile inviare il rapporto.La nota e la foto sono ancora qui: riprova.';

  @override
  String get reportSheetPhotoFailed => 'Impossibile allegare la foto.';

  @override
  String get verdictOther => 'una modifica';

  @override
  String get photoConsent =>
      'Le foto vengono archiviate solo su questo telefono.Le informazioni sulla posizione e sulla fotocamera vengono rimosse prima che la foto venga salvata e nulla viene caricato o mostrato a nessun altro.';

  @override
  String get dwellPromptArrived =>
      'Sistemati. Un rapido controllo del serbatoio ora rende i prossimi giorni più accurati.';

  @override
  String get dwellPromptDeparted =>
      'Di nuovo in movimento.Ciò che hai utilizzato mentre eri parcheggiato è la cosa più utile che puoi dirci.';

  @override
  String get dwellPromptLogLevels => 'Livelli di registro';

  @override
  String get dwellPromptLogFillDump => 'Registra un riempimento o uno scarico';

  @override
  String get dwellPromptNotNow => 'Non ora';

  @override
  String get dwellPromptStopAsking => 'Smetti di chiedere';

  @override
  String get dwellStopTitle => 'Interrompere questi check-in?';

  @override
  String get dwellStopBody =>
      'L\'app smetterà di notare quando hai parcheggiato e non suggerirà di accederedi nuovo.Puoi riattivarla in qualsiasi momento dalle impostazioni di notifica della scheda Crea.';

  @override
  String get dwellStopCancel => 'Conservali';

  @override
  String get dwellStopDone =>
      'I check-in sono disattivati.Riattivali in qualsiasi momento dalla scheda Crea.';

  @override
  String get dwellStopFailed =>
      'Impossibile salvarlo.I check-in sono ancora attivi.';

  @override
  String verdictCloseCall(String list) {
    return '$list finiscono insieme.';
  }

  @override
  String get verdictCloseCallDetail =>
      'Rientrano nel margine di questa stima: registra alcuni riempimenti e possiamo distinguerli.';

  @override
  String get verdictGrey => 'L\'acqua grigia finisce prima.';

  @override
  String get verdictWater => 'L\'acqua dolce finisce prima.';

  @override
  String get verdictPower => 'La corrente si esaurisceprima.';

  @override
  String get verdictPropane => 'Il propano si esaurisce per primo.';

  @override
  String get verdictNotPower =>
      'Non l\'energia.La maggior parte delle persone sbaglia.';

  @override
  String verdictPowerHeadroom(int days) {
    return 'Il tuo serbatoio grigio ha $days giorni di spazio libero che non utilizzi.';
  }

  @override
  String get verdictPowerNoHeadroom => 'Nient\'altro ti trattiene.';

  @override
  String get verdictPropaneDetail =>
      'Non acqua: i tuoi serbatoi durano più delle tue bottiglie.';

  @override
  String get stripNow => 'Ora';

  @override
  String stripDaySemantic(String when, String resource) {
    return '$when, limitato da $resource';
  }

  @override
  String stripFlipTail(String resource) {
    return '.$resource diventa invece il tuo limite.';
  }

  @override
  String stripFlipTailBecause(String because, String resource) {
    return '— $because.$resource diventa invece il tuo limite.';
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
      'Nessuna fermata corrisponde al tuofiltri';

  @override
  String listEmptyFilteredBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count fermate vengono scaricate da queste parti, ma i tuoi filtri le nascondono tutte.',
      one:
          '1 fermata viene scaricata da queste parti, ma i tuoi filtri la nascondono.',
    );
    return '$_temp0';
  }

  @override
  String get listClearFilters => 'Cancella filtri';

  @override
  String get mapRecentre => 'Centro sul mio furgone';

  @override
  String get gateDiagnostics => 'Diagnostica esupporto';

  @override
  String resourceLogCta(String resource) {
    return 'Log $resource';
  }

  @override
  String get logActionDumpBlack => 'Scaricato nero';

  @override
  String get logConfirmDumpBlack => 'Discarica nera registrata.';

  @override
  String get logFullHintBlack => 'svuotato completamente';

  @override
  String get logRowBlack => 'Acqua nera';

  @override
  String get logWhenEyebrow => 'WHEN';

  @override
  String get logWhenNow => 'Proprio adesso';

  @override
  String get logWhenHint => 'Cambia quando è successo';

  @override
  String get logWhenFuture =>
      'Scegli un momento nel passato: una voce non può essere avvenuta più tardi di adesso.';

  @override
  String logWhenSemantic(String when) {
    return 'Accaduto$when';
  }

  @override
  String get recoveryVaultTitle => 'Riavvio';

  @override
  String get recoveryVaultBody =>
      'Questo dispositivo non è riuscito a sbloccare il database precedente, quindi ne è stato avviato uno nuovo.Non è stato eliminato nulla: il vecchio file è stato conservato nella memoria dell\'app come vantera.sqlite.orphaned e il supporto può consigliarti come recuperarlo.';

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
