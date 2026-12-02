// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class LFr extends L {
  LFr([String locale = 'fr']) : super(locale);

  @override
  String get appTitle => 'Vantera';

  @override
  String get autonomyEyebrow => 'HORS RÉSEAU POUR';

  @override
  String lastUpdated(String date) {
    return 'en pause · dernière mise à jour $date';
  }

  @override
  String get notUpdating => 'en pause';

  @override
  String get logCtaEmpty =>
      'Rien n\'est encore enregistré.Estimations jusqu\'à ce que vous enregistriez un remplissage.';

  @override
  String logCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count entrées enregistrées · amélioration de la précision du modèle',
      one: '1 entrée enregistrée · amélioration de la précision du modèle',
    );
    return '$_temp0';
  }

  @override
  String get logAFillOrDump => 'Enregistrer un remplissage ou un vidage';

  @override
  String get sevenDayPlan => 'Plan sur sept jours';

  @override
  String get sevenDayPlanHint => 'Ouvre le plan complet';

  @override
  String get solarUnavailable => 'Prévisions solairesindisponible.';

  @override
  String get solarUnavailableKnown =>
      'Utilisation du rendement typique de votre configuration.';

  @override
  String get syncedNoForecast =>
      'Synchronisé.Les prévisions solaires sont toujours indisponibles.';

  @override
  String failureOffline(String feature) {
    return '$feature indisponible hors ligne.';
  }

  @override
  String failureStorageFull(String feature) {
    return 'Votre téléphone manque d\'espace, donc $feature ne peut pas être enregistré.';
  }

  @override
  String failureClockSkew(String feature) {
    return 'L\'horloge de votre téléphone a changé, donc $feature a été recalculé.';
  }

  @override
  String failurePermissionRevoked(String feature) {
    return '$feature a besoin d\'une autorisation qui a été désactivée.';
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
    return '${feature}indisponible.';
  }

  @override
  String get retry => 'Réessayer';

  @override
  String get online => 'En ligne';

  @override
  String offlineWith(String detail) {
    return 'Hors ligne.$detail';
  }

  @override
  String get allSynced => 'TOUS SYNCHRONISÉS';

  @override
  String toSync(int count) {
    return '$count AVEC SYNCHRONISATION';
  }

  @override
  String paywallSetUp(String rig) {
    return '$rig — configurez';
  }

  @override
  String paywallWelcomeBack(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Bienvenue — vos journaux $count et votre modèle sont exactement là où vous les avez laissés.eux.',
      one:
          'Bienvenue — votre 1 journal et votre modèle sont exactement là où vous les avez laissés.',
    );
    return '$_temp0';
  }

  @override
  String paywallHeadline(String duration) {
    return 'Vous êtes à $duration — aujourd\'hui.';
  }

  @override
  String get paywallPromise =>
      'Cela évolue avec la météo et à chaque remplissage que vous enregistrez.Vantera le garde bien et nomme l\'arrêt à faire avant de vous tarir.';

  @override
  String get gateEyebrow => 'ABONNES UNIQUEMENT';

  @override
  String get gateUnlock => 'See plans →';

  @override
  String get gateKeepsYourData =>
      'Essai gratuit pour les nouveaux abonnés.Annulez à tout moment : vos journaux restent sur ce téléphone de toute façon.';

  @override
  String get gateLogTitle => 'C\'est ici que le numéro devient le vôtre.';

  @override
  String get gateLogBody =>
      'Chaque remplissage et vidage que vous enregistrez enseigne au modèle de cette camionnette : vos douches, votre réfrigérateur.Sans eux, nous utilisons la moyenne de quelqu\'un d\'autre.';

  @override
  String get gateMapTitle =>
      'Eau, décharges et propane, sur la route sur laquelle vous êtes déjà.';

  @override
  String get gateMapBody =>
      'Arrêts filtrés en fonction de ce que votre fourgon prend réellement et classés par détour, enregistrés sur le téléphone - de sorte que la carte fonctionne toujours dans la vallée sans signal.';

  @override
  String get gateBuildTitle => 'Changez de fourgon avant de dépenser dessus.';

  @override
  String get gateBuildBody =>
      'Déplacez le réservoir, la batterie ou le réseau et observez lejours de réponse - la même arithmétique que votre numéro en direct.Moins cher à découvrir ici que dans un atelier.';

  @override
  String get gateForecastTitle =>
      'Sachez le jour où vous en manquerez.À l\'avance.';

  @override
  String get gateForecastBody =>
      'Sept jours de soleil, de météo et de votre propre usage, simulés heure par heure.Il nomme le jour, la chose qui s\'épuise et l\'arrêt à faire en premier.';

  @override
  String get gateHomeTitle => 'Votre numéro, en direct.';

  @override
  String get gateHomeBody =>
      'C\'est votre camionnette derrière le flou - vos réservoirs, votre batterie, la météo là où vous êtes, recalculée chaque jour.C\'est réel;il ne fonctionne tout simplement pas encore.';

  @override
  String get gateResourceTitle => 'Toute l\'histoire sur un seul char.';

  @override
  String get gateResourceBody =>
      'Ce qu\'il contient, ce que vous utilisez réellement, notre degré de certitude et la tendance de chaque remplissage que vous avez enregistré.';

  @override
  String get gateServiceTitle => 'Tout ce que vous savez sur cet arrêt.';

  @override
  String get gateServiceBody =>
      'Ce qu\'il faut, ce que cela coûte, quand quelqu\'un l\'a trouvé fonctionnel pour la dernière fois et à quelle distance de votre itinéraire il se trouve réellement.';

  @override
  String get gateRegionsTitle => 'Prenez la carte là où le signal n\'est pas.';

  @override
  String get gateRegionsBody =>
      'Téléchargez une région - vignettes, arrêts et prévisions - et chaque écran continue de fonctionner.sur le ferry et à l\'extrémité de la voie ferrée.Vous choisissez ce qui est stocké et voyez ce que cela coûte.';

  @override
  String get gateMyData => 'Exporter ou supprimer mes données';

  @override
  String get accountTitle => 'Vos données';

  @override
  String get paywallClose => 'Fermer';

  @override
  String get paywallCloseHint =>
      'Rejete l\'offre.L\'application cesse de régler les problèmes à votre place ;rien n\'est supprimé et vous pouvez toujours tout exporter.';

  @override
  String guessGapTitle(String delta) {
    return 'Vous étiez $delta absent.';
  }

  @override
  String guessGap(String guess, String actual) {
    return 'Vous avez deviné $guess.Vous êtes à $actual.Cet écart se comble à chaque fois que vous enregistrez un remplissage.';
  }

  @override
  String get tuneDiscoveryTitle => 'Vous avez résolu cela vous-même.';

  @override
  String tuneDiscovery(String control, String value, String duration) {
    return '$control à $value vous amène à $duration.';
  }

  @override
  String get variantPersonal =>
      'C\'est le numéro de votre camionnette, pas une règle empirique.';

  @override
  String get variantLoss =>
      'Sans abonnement, c\'est une capture d\'écran - figée le jour de votre arrêt.Vos journaux restent les vôtres dans tous les cas.';

  @override
  String get variantSocial =>
      'Il devient plus net à chaque fois que vous enregistrez un remplissage.Notre moyenne ne le fera jamais.';

  @override
  String calibrationFills(int count, String resource) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count PLUS DE REMPLISSAGES ET VOTRE TAUX $resource PEUT ÊTRE MESURÉ, NON ESTIMÉ',
      one:
          'UN REMPLISSAGE DE PLUS ET VOTRE TAUX $resource PEUT ÊTRE MESURÉ, NON ESTIMÉ',
    );
    return '$_temp0';
  }

  @override
  String get paywallSeePlans => 'Voir le prix→';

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
  String get trialTimelineEyebrow => 'COMMENT FONCTIONNE L\'ESSAI GRATUIT';

  @override
  String get trialTodayWhen => 'Aujourd\'hui';

  @override
  String trialTodayWhat(String offer) {
    return '$offer commence maintenant.Tout se déverrouille et vous n\'êtes pas facturé.';
  }

  @override
  String get trialEndsWhen => 'Puis';

  @override
  String get trialEndsWhat =>
      'Il se renouvelle au prix ci-dessus à moins que vous n\'annuliez - deux clics dans Paramètres.';

  @override
  String get benefitsEyebrow => 'CE QUE VOUS OBTENEZ';

  @override
  String get benefitLearnsTitle =>
      'Il devient votre fourgonnette, pas une camionnette moyenne';

  @override
  String get benefitLearnsBody =>
      'votre première entrée déplace le numéro plus que toute autre ;chaque remplissage après, il échange notre estimation contre vos douches, votre réfrigérateur, votre hiver';

  @override
  String get benefitLiveTitle => 'Un chiffre qui suit';

  @override
  String get benefitLiveBody =>
      'recalculé chaque jour en fonction de la météo là où vous vous trouvez réellement, et non de l\'endroit où vous partez';

  @override
  String get benefitPlanTitle => 'La semaine, avant que cela n\'arrive';

  @override
  String get benefitPlanBody =>
      'sept jours simulés heure par heure : quel jour vous êtes à sec et ce qui s\'épuise en premier';

  @override
  String get benefitWaterTitle =>
      'Eau, décharges et propane sur votreitinéraire';

  @override
  String get benefitWaterBody =>
      'arrêts filtrés en fonction de ce que votre fourgon prend, classés par détour, enregistrés sur le téléphone';

  @override
  String get benefitOfflineTitle => 'Fonctionne sans signal';

  @override
  String get benefitOfflineBody =>
      'téléchargez une région et chaque écran calcule toujours, hors ligne, sur ce téléphone';

  @override
  String get planAnnual => 'ANNUEL';

  @override
  String get planMonthly => 'MENSUEL';

  @override
  String get bestValue => 'MEILLEURVALEUR';

  @override
  String get periodYear => 'année';

  @override
  String get periodMonth => 'mois';

  @override
  String planPerYear(String price) {
    return '$price / an';
  }

  @override
  String planPerMonth(String price) {
    return '$price / mois';
  }

  @override
  String planIntroThen(String offer, String price) {
    return '$offer, puis $price';
  }

  @override
  String planPerMonthBilledYearly(String perMonth) {
    return '$perMonth/mois, facturé annuellement';
  }

  @override
  String planPerMonthSaving(String perMonth, int percent) {
    return '$perMonth/mois, facturé annuellement — $percent % de moins que mensuellement';
  }

  @override
  String autoRenewIntro(String offer, String price) {
    return '$offer, puis $price.Se renouvelle automatiquement jusqu\'à annulation.Annulez à tout moment dans Paramètres, au moins 24 heures avant le renouvellement.';
  }

  @override
  String autoRenew(String price) {
    return '$price.Se renouvelle automatiquement jusqu\'à annulation.Annulez à tout moment dans Paramètres, au moins 24 heures avant le renouvellement.';
  }

  @override
  String get checkingPrices => 'Vérification des prix auprès du magasin…';

  @override
  String get priceUnreachable =>
      'Le magasin n\'est pas joignable, nous ne pouvons donc pas vous indiquer le prix qui vous serait facturé.Réessayez lorsque vous recevez le signal.';

  @override
  String get buying => 'Un instant…';

  @override
  String get checkingPrice => 'Vérification du prix…';

  @override
  String get priceUnavailable => 'Prix indisponible';

  @override
  String get priceUnavailableHint =>
      'Indisponible jusqu\'à ce que le magasin confirme le prix';

  @override
  String startFree(String offer) {
    return 'Démarrer $offer';
  }

  @override
  String subscribeFor(String price) {
    return 'Abonnez-vous — $price';
  }

  @override
  String get noChargeToday =>
      'Sans frais aujourd\'hui.Annulez à tout moment dans Paramètres.';

  @override
  String get restorePurchases => 'Restaurer les achats';

  @override
  String get restoring => 'Vérification auprès du magasin…';

  @override
  String get terms => 'Conditions';

  @override
  String get privacy => 'Confidentialité';

  @override
  String couldNotOpen(String url) {
    return 'Impossible d\'ouvrir $url';
  }

  @override
  String get storeNoConnectionPurchase =>
      'Aucune connexion avec le magasin.Rien n\'a été facturé.';

  @override
  String get storeFailedPurchase =>
      'Le magasin n\'a pas pu finaliser cette opération.Rien n\'a été facturé.';

  @override
  String get storePurchasePending =>
      'Votre achat est en attente d\'approbation.Tout se déverrouille automatiquement une fois approuvé.';

  @override
  String get restored => 'Restauré.Vous êtes prêt.';

  @override
  String get nothingToRestore => 'Rien à restaurer sur ce compte de magasin.';

  @override
  String get storeNoConnectionRestore =>
      'Aucune connexion au magasin.Réessayez lorsque vous recevez le signal.';

  @override
  String get storeFailedRestore =>
      'Le magasin n\'a pas pu vérifier cela.Réessayez sous peu.';

  @override
  String trialEndsOn(String date) {
    return 'Votre essai se termine $date.';
  }

  @override
  String get sinceYouStarted => 'DEPUIS VOUS AVEZ COMMENCÉ';

  @override
  String fillsLogged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'remplissages et vidages enregistrés',
      one: 'remplissage ou vidage enregistré',
    );
    return '$_temp0';
  }

  @override
  String yourRealUse(String resource, String confidence) {
    return '$resource — votre utilisation réelle,$confidence';
  }

  @override
  String perDay(String amount) {
    return '$amount/jour';
  }

  @override
  String get modelAccuracy =>
      'précision du modèle, mesurée par rapport à vos propres journaux';

  @override
  String get nothingToDo => 'Rien à faire si vous souhaitez continuer.';

  @override
  String planStartsOn(String date) {
    return 'Le $date, votre plan démarre.Rien à faire si vous souhaitez continuer.';
  }

  @override
  String get soundsGood => 'Ça a l\'air bien';

  @override
  String get managePlan => 'Gérer le plan';

  @override
  String get recoveryEyebrow => 'Quelque chose ne va pas';

  @override
  String recoveryTitle(String app) {
    return '$app n\'a pas pu démarrer.';
  }

  @override
  String get recoveryBody =>
      'Vos journaux sont toujours sur ce téléphone – l\'application ne peut tout simplement pas s\'ouvrir pour le moment.L\'envoi du rapport ci-dessous est le moyen le plus rapide de les récupérer, et il ne contient aucune donnée de localisation ni rien sur l\'endroit où vous vous êtes garé.';

  @override
  String get recoverySend => 'Envoyer un rapport';

  @override
  String get recoverySendFailed =>
      'Couldn\'t open the share sheet. Try again, or contact support.';

  @override
  String get recoveryStartOver => 'Recommencer';

  @override
  String get recoveryStartOverWarning =>
      'Recommencer supprime chaque journal, chaque région téléchargée et la configuration de votre fourgon.Il ne peut pas être annulé et votre abonnement n\'est pas affecté - restaurez-le à partir du paywall par la suite.';

  @override
  String get recoveryDeleting => 'Suppression…';

  @override
  String get recoveryConfirmDelete => 'Oui, supprimez tout et redémarrez';

  @override
  String get cancel => 'Annuler';

  @override
  String get recoveryDoneTitle => 'Terminé';

  @override
  String recoveryDoneBody(String app) {
    return 'Fermez complètement $app et rouvrez-le pour terminer la configuration.';
  }

  @override
  String get ok => 'OK';

  @override
  String gaugeOpensDetail(String resource) {
    return 'Ouvre$resource en détail';
  }

  @override
  String chartDayValue(
    String weekday,
    String date,
    String amount,
    String unit,
  ) {
    return '$weekday $date : $amount $unit';
  }

  @override
  String chartDayEmpty(String weekday, String date) {
    return '$weekday $date : rien enregistré';
  }

  @override
  String chartEstimatePerDay(String amount, String unit) {
    return 'Estimation $amount $unit par jour';
  }

  @override
  String chartEmpty(int days) {
    return 'Tableau d\'utilisation quotidienne.Rien n\'a été enregistré au cours des $days derniers jours.';
  }

  @override
  String chartSummary(int days, int measured) {
    return 'Tableau d\'utilisation quotidienne, $days jours, $measured d\'entre eux mesurés.';
  }

  @override
  String get quickLog => 'Journal rapide';

  @override
  String get backToActions => 'Retour à la liste d\'actions';

  @override
  String get undo => 'Annuler';

  @override
  String get logNotSaved =>
      'Cela n\'a pas été enregistré.Rien n\'a été enregistré – réessayez.';

  @override
  String get entryDeleted => 'Entrée supprimée.';

  @override
  String get deleteFailed =>
      'Impossible de supprimer cela.Il est toujours dans votre journal.';

  @override
  String get delete => 'Supprimer';

  @override
  String get keep => 'Conserver';

  @override
  String get keepIt => 'Conserver';

  @override
  String get close => 'Fermer';

  @override
  String get done => 'Terminé';

  @override
  String get dismiss => 'Rejeter';

  @override
  String get deleted => 'Supprimé.';

  @override
  String get routeNotFoundTitle => 'Ce lien n\'a pas fonctionné';

  @override
  String get routeNotFoundBody =>
      'Il pointe quelque part que cette version de l\'application n\'a pas.Il n\'y a aucun problème avec vos données.';

  @override
  String get routeNotFoundAction => 'Aller à mon van';

  @override
  String get genericErrorTitle => 'Quelque chose s\'est mal passé';

  @override
  String get genericErrorBody =>
      'Cette partie de l\'application a cessé de fonctionner.Le redémarrage de l\'application corrige généralement le problème.';

  @override
  String get storeManageUnavailable =>
      'Impossible d\'ouvrir le magasin.Gérez votre abonnement à partir des paramètres de compte de votre appareil.';

  @override
  String get mapLayersFailed =>
      'La carte s\'est chargée, mais ses arrêts ne l\'ont pas été.';

  @override
  String get stopsNearYou => 'Arrêts près de chez vous';

  @override
  String get rankedByDetour => 'Classés par détour et non par distance.';

  @override
  String get showMap => 'Afficher la carte';

  @override
  String get showList => 'Afficher la liste';

  @override
  String get downloadThisArea => 'Télécharger cette zone';

  @override
  String get water => 'Eau';

  @override
  String get grey => 'Gris';

  @override
  String get propane => 'Propane';

  @override
  String get power => 'Électricité';

  @override
  String get filterOnRoute => 'Sur l\'itinéraire';

  @override
  String get filterFree => 'Gratuit';

  @override
  String get filterHideBlocked => 'Masquer les blocages';

  @override
  String get downloadAreaTitle => 'Télécharger cette zone';

  @override
  String get downloadEstimating => 'Déterminer ce que cela vous coûtera.';

  @override
  String downloadSize(String size) {
    return 'Environ $size, y compris les arrêts de cette zone et leprévisions.';
  }

  @override
  String get downloadNoPointSource =>
      'Cette version n\'a pas de source d\'arrêt configurée - seules les tuiles de carte et les prévisions seront enregistrées.';

  @override
  String get downloadKeepOpen =>
      'Gardez cet écran ouvert.L\'annulation supprime ce qui s\'est produit jusqu\'à présent.';

  @override
  String get downloadStart => 'Télécharger';

  @override
  String get downloadCancel => 'Annuler le téléchargement';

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
  String get downloadStageTiles => 'Tuiles de carte…';

  @override
  String get downloadStagePoints => 'Arrêts…';

  @override
  String get downloadStageForecast => 'Prévisions…';

  @override
  String get downloadStageDone => 'Finition…';

  @override
  String downloadDone(String size, int stops) {
    return 'Téléchargé.$size pour $stops arrêts : cette zone fonctionne désormais sans signal.';
  }

  @override
  String get downloadFailed =>
      'Ce téléchargement n\'est pas terminé.Tout ce qui est affiché se trouve sur l\'écran de stockage et peut être supprimé.';

  @override
  String get downloadsTitle => 'Téléchargements';

  @override
  String get downloadsEmpty =>
      'Rien n\'est encore téléchargé.Téléchargez une région à partir de la carte et cela fonctionne sans signal : tuiles, arrêts et prévisions ensemble.';

  @override
  String get onThisPhone => 'Sur ce téléphone';

  @override
  String get interrupted => 'Interrompu';

  @override
  String regionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count régions',
      one: '1 région',
    );
    return '$_temp0';
  }

  @override
  String stopCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count arrêts',
      one: '1 arrêt',
    );
    return '$_temp0';
  }

  @override
  String estimatedSize(String size) {
    return '$size est.';
  }

  @override
  String deleteRegion(String name) {
    return 'Supprimer $name';
  }

  @override
  String deleteRegionTitle(String name) {
    return 'Supprimer $name?';
  }

  @override
  String deleteRegionBody(String size) {
    return 'Libère $size.La carte et ses arrêts ne fonctionnent plus hors ligne dans cette zone.';
  }

  @override
  String calibrationWithin(String percent) {
    return 'Les estimations de taille ont été inférieures à $percent % de la valeur réelle.';
  }

  @override
  String calibrationUnder(String percent) {
    return 'Les estimations de taille ont été erronées de $percent% (sous-estimation).';
  }

  @override
  String calibrationOver(String percent) {
    return 'Les estimations de taille ont été erronées de $percent% (surestimation).';
  }

  @override
  String get accountHeading => 'ACCOUNT';

  @override
  String get accountChecking => 'Vérification de votrecompte…';

  @override
  String get accountSignedIn =>
      'Connecté. Vos journaux sont synchronisés avec vos autres appareils.';

  @override
  String get accountNone =>
      'Aucun compte.Tout fonctionne et tout reste sur ce téléphone.Ajoutez-en un uniquement si vous souhaitez un deuxième appareil ou un moyen de revenir en arrière après avoir perdu celui-ci.';

  @override
  String get accountCreate => 'Créez un compte';

  @override
  String get accountCreateDetail =>
      'Passkey, Apple, Google ou un lien de courrier électronique.Aucun mot de passe.';

  @override
  String get accountCreateUnavailable =>
      'Pas encore disponible dans cette version.Tout fonctionne sans un : vos données résident sur ce téléphone.';

  @override
  String get accountSignOut => 'Déconnexion';

  @override
  String get accountSignOutDetail =>
      'Conserve chaque journal sur ce téléphone.';

  @override
  String get accountExport => 'Exporter mes données';

  @override
  String get accountExportDetail =>
      'Chaque ligne que cette application contient, au format JSON.';

  @override
  String get accountManage => 'Gérer l\'abonnement';

  @override
  String get accountManageDetail =>
      'Ouvre la boutique.L\'annulation se fait ici, pas ici.';

  @override
  String get accountDelete => 'Tout supprimer';

  @override
  String get accountDeleteDetail =>
      'Compte et toutes les données locales.Exporter d\'abord – c\'est final.';

  @override
  String get accountSignedInToast => 'Connecté. Rien n\'a été déplacé.';

  @override
  String get accountOffline =>
      'Aucune connexion.Entre-temps, vos données sont en sécurité ici et rien n\'a été modifié.';

  @override
  String get accountFailed =>
      'Cela n\'a pas été terminé.Rien n\'a été modifié.';

  @override
  String get deleteAllTitle => 'Tout supprimer ?';

  @override
  String get deleteAllBody =>
      'Chaque journal, votre profil de fourgon et votre compte.Cela est irréversible et cela prend jusqu\'à 30 jours pour terminer de notre côté.';

  @override
  String get coldTitle => 'Combien de jours avant de devoir déménager ?';

  @override
  String get coldBody =>
      'La plupart des habitants des fourgons le pensent.Vous êtes sur le point de le savoir.';

  @override
  String get coldCta => 'Configurer mon van';

  @override
  String get coldCtaHint => 'Trois questions, puis votre numéro';

  @override
  String get coldFootnote => 'Environ une minute · pas de compte, pas de carte';

  @override
  String get onboardingContinue => 'Continuer';

  @override
  String get onboardingBack => 'Retour';

  @override
  String get onboardingReviewEyebrow => 'REVIEW';

  @override
  String onboardingStepEyebrow(int step, int total) {
    return 'ÉTAPE $step / $total';
  }

  @override
  String get onboardingReviewSpoken => 'Révisez vos réponses';

  @override
  String onboardingStepSpoken(int step, int total) {
    return 'Étape $step de $total';
  }

  @override
  String onboardingAnnouncement(String step, String title) {
    return '$step.$title';
  }

  @override
  String get rigTitle => 'Quel fourgon ?';

  @override
  String get rigSubtitle =>
      'Choisissez votre véhicule de base — nous connaissons déjà ses spécifications.';

  @override
  String get rigSearchLabel => 'Recherchez des fourgons par marque ou modèle';

  @override
  String get rigSearchHint => 'Recherchez des fourgons';

  @override
  String get rigNoMatches =>
      'Aucun fourgon portant ce nom.Entrez ses spécifications à la main ci-dessous – quatre chiffres sur la plaque de porte et nous les traitons comme des données d\'usine.';

  @override
  String rigRowSemantic(String name, String sub, int position, int total) {
    return '$name, $sub.$position de $total';
  }

  @override
  String get rigManualFigures =>
      'vos chiffres — vérifiez-les par rapport à votre V5C ou à votre titre';

  @override
  String get rigFactoryData => 'confirmé à partir des données d\'usine';

  @override
  String rigPayloadLine(String payload, String gvwr) {
    return '$payload de charge utile · PNBV $gvwr';
  }

  @override
  String get rigContinueHintDisabled => 'Choisissez d\'abord une camionnette';

  @override
  String get rigContinueHint => 'Vient à vos systèmes';

  @override
  String get rigFieldWheelbase => 'empattement(mm)';

  @override
  String get rigFieldRoof => 'hauteur du toit (mm)';

  @override
  String get rigFieldKerb => 'poids du trottoir (kg)';

  @override
  String get rigFieldGvwr => 'PNBV (kg)';

  @override
  String get rigManualName => 'Mon fourgon';

  @override
  String get rigManualSub => 'saisi manuellement';

  @override
  String get rigUseTheseSpecs => 'Utilisez ces spécifications';

  @override
  String get rigSpecsSaved =>
      'Spécifications enregistrées - traitées comme des données d\'usine à partir de maintenant.';

  @override
  String rigErrorMissing(String field) {
    return 'Entrez un $field.';
  }

  @override
  String rigErrorRange(String field, int min, int max, String unit) {
    return '$field devrait être compris entre $min et $max$unit.';
  }

  @override
  String get rigErrorPayload =>
      'PNBV doit être supérieur au poids à vide, sinon la charge utile est nulle ou négative.';

  @override
  String get rigFieldNameWheelbase => 'empattement';

  @override
  String get rigFieldNameRoof => 'hauteur du toit';

  @override
  String get rigFieldNameKerb => 'poids à vide';

  @override
  String get rigFieldNameGvwr => 'PNBV';

  @override
  String get systemsTitle => 'Vos systèmes';

  @override
  String systemsSubtitle(String rig) {
    return 'Les valeurs par défaut sont typiques pour une construction $rig.Ajustez-vous au vôtre.';
  }

  @override
  String get systemsContinueHint => 'Va à qui est à bord';

  @override
  String systemsUnitsLabel(String units) {
    return '$units unités';
  }

  @override
  String get systemsWeightTitle => 'Poids, tout est plein';

  @override
  String systemsWeightValue(String total, String limit) {
    return '$total de $limit';
  }

  @override
  String get systemsWeightNote =>
      'Estimé à partir de vos chiffres plus une conversion typique.Rien ici ne vous empêche de le construire.';

  @override
  String get systemsFreshWater => 'Eau douce';

  @override
  String get systemsFreshWaterSemantic => 'Capacité d\'eau douce';

  @override
  String get systemsGreyTank => 'Réservoir gris';

  @override
  String get systemsGreyTankSemantic => 'Capacité du réservoir gris';

  @override
  String get systemsGreyCassette => 'Cassette';

  @override
  String get systemsGreyBlack => 'Réservoir noir';

  @override
  String get systemsGreyNone => 'Aucun';

  @override
  String get systemsBattery => 'Batterie de loisirs';

  @override
  String get systemsBatterySemantic => 'Capacité de la batterie de loisirs';

  @override
  String systemsBatteryAh(String ah) {
    return '$ah Ah';
  }

  @override
  String systemsBatteryAmpHours(String ah) {
    return '$ah ampèresheures';
  }

  @override
  String get systemsChemLifepo4 => 'LiFePO₄';

  @override
  String get systemsChemAgm => 'AGM';

  @override
  String get systemsChemLead => 'Plomb-acide';

  @override
  String systemsChemNoteLifepo4(String usable) {
    return 'LiFePO₄ vous donne ~ 90 % de cela — $usable Ah utilisable.';
  }

  @override
  String systemsChemNoteAgm(String usable) {
    return 'AGM vous donne ~ 50 % de cela — $usable Ah utilisable.';
  }

  @override
  String get systemsChemNoteLead =>
      'Le plomb-acide vous donne~ 50 % et déteste les cycles profonds.';

  @override
  String get systemsSolar => 'Panneau solaire';

  @override
  String get systemsSolarSemantic => 'Taille du panneau solaire';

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
      other: '$count bouteilles',
      one: '1 bouteille',
    );
    return '$_temp0';
  }

  @override
  String get systemsHeaterLabel => 'Carburant de chauffage';

  @override
  String get systemsHeaterDiesel => 'Diesel';

  @override
  String get systemsHeaterPropane => 'Propane';

  @override
  String get systemsHeaterNote =>
      'Un chauffage diesel consomme toujours de l\'énergie pour son ventilateur - il ne touche jamais vos bouteilles.';

  @override
  String get widgetPromptEyebrow => 'VOTRE NUMÉRO, À L\'EXTÉRIEUR DUAPP';

  @override
  String get widgetPromptTitle => 'Placez-le sur votre écran d\'accueil.';

  @override
  String get widgetPromptIos =>
      'Touchez et maintenez votre écran d\'accueil, appuyez sur Modifier, puis Ajouter un widget - et recherchez Vantera.';

  @override
  String get widgetPromptAndroid =>
      'Touchez et maintenez votre écran d\'accueil, appuyez sur Widgets, puis recherchez Vantera.';

  @override
  String get widgetPromptDismiss => 'Compris';

  @override
  String get payoffEyebrow => 'VOS NIVEAUX RÉELS';

  @override
  String payoffChange(String from, String to) {
    return '$from →$to';
  }

  @override
  String get payoffBody =>
      'Il s\'agit du plan d\'aujourd\'hui sur les niveaux que vous venez d\'enregistrer, plutôt que sur des réservoirs pleins.Les autres sont toujours supposés pleins jusqu\'à ce que vous les enregistriez.';

  @override
  String get heroDeltaYesterday => 'DEPUIS HIER';

  @override
  String heroDeltaDaysAgo(int days) {
    return 'DEPUIS $days JOURS';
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
    return '$resource est ce qui en décide aujourd\'hui.';
  }

  @override
  String get heroDeltaHint => 'Ouvre votre semaine de sept jours.plan';

  @override
  String get crewTitle => 'Qui est à bord ?';

  @override
  String get crewSubtitle => 'Échelle d\'eau et d\'électricité avec les gens.';

  @override
  String get crewSolo => 'Juste moi';

  @override
  String get crewDuo => 'Deux d\'entre nous';

  @override
  String get crewKids => 'Deux + enfants';

  @override
  String get crewDog => '+ chien';

  @override
  String get crewDogLabel => 'Voyager avec un chien';

  @override
  String get crewContinueHint => 'Va à vos réponses, pour vérifier';

  @override
  String get summaryTitle => 'Vérifiez ceci.';

  @override
  String get summarySubtitle =>
      'Appuyez sur n\'importe quoi pour le modifier.Le nombre n\'est aussi bon que celui-ci.';

  @override
  String get summaryVan => 'Van';

  @override
  String get summaryNotChosen => 'Non choisi';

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
      'Le poids ne change pas vos journées hors réseau - cela change si vous êtes légal.';

  @override
  String summaryRowSemantic(String label, String value) {
    return '$label : $value';
  }

  @override
  String summaryRowSemanticDetail(String label, String value, String detail) {
    return '$label : $value, $detail';
  }

  @override
  String get summaryEdit => 'Edit';

  @override
  String get summaryGuessEyebrow => 'AVANT DE VOUS LE DIRE';

  @override
  String get summaryGuessQuestion =>
      'Combien de jours pensez-vous que vous tiendriez ?';

  @override
  String get summaryGuessNote =>
      'Pas de mauvaise réponse – nous voulons juste votre instinct d\'abord.';

  @override
  String get summaryGuessTwoDays => '2 jours';

  @override
  String get summaryGuessFourDays => '4 jours';

  @override
  String get summaryGuessWeek => 'une semaine';

  @override
  String get summaryGuessWeekOrMore => 'une semaine ou plus';

  @override
  String get summaryGuessWeekLabel => 'Asemaine';

  @override
  String get summaryGuessLongerLabel => 'Plus longue';

  @override
  String get summaryCtaDisabled => 'Choisissez une supposition ci-dessus';

  @override
  String get summaryCta => 'Montrez-moi le numéro';

  @override
  String get summaryCompleteFailed => 'Cela n\'a pas été enregistré.Réessayez.';

  @override
  String get locationBackTooltip => 'Retour à votre numéro';

  @override
  String get locationPrivacy =>
      'Rien n\'est téléchargé.Votre position ne quitte jamais le téléphone.';

  @override
  String get locationOpenDeviceSettings =>
      'Ouvrir les paramètres de l\'appareil';

  @override
  String get locationOpenAppSettings =>
      'Ouvrir les paramètres de l\'application';

  @override
  String get locationFinding => 'Vous trouver…';

  @override
  String get locationAllow => 'Autoriser la localisation';

  @override
  String get locationTryAgain => 'Réessayer';

  @override
  String get locationNotNow => 'Pas maintenant';

  @override
  String get locationContinueWithout => 'Continuer sans cela';

  @override
  String get locationAskTitle =>
      'Nous avons besoin de votre emplacement pour une chose : la lumière du soleil.';

  @override
  String get locationAskBody =>
      'Le rendement solaire change énormément selon la latitude et la saison.Sans cela, nous devinerions votre puissance.';

  @override
  String get locationGrantedTitle => 'Compris.';

  @override
  String get locationGrantedBody =>
      'Vos chiffres solaires utilisent désormais le soleil là où vous vous trouvez réellement.';

  @override
  String get locationApproximateDetail =>
      'Votre téléphone nous a donné une position approximative, ce qui est tout ce dont un modèle solaire a besoin - la latitude aux quelques kilomètres les plus proches est bien plus fine que la prévision elle-même.';

  @override
  String get locationDeniedTitle =>
      'Pas de problème - tout fonctionne toujours.';

  @override
  String get locationDeniedBody =>
      'Le système solaire revient à un niveau typique.jour de saison intermédiaire, qui est à peu près correct la majeure partie de l\'année et conservateur en hiver.';

  @override
  String get locationDeniedDetail =>
      'Vous pouvez activer la localisation plus tard à partir des paramètres, et le numéro s\'accentuera au moment où vous le ferez.';

  @override
  String get locationBlockedTitle =>
      'La localisation est bloquée pour cette application.';

  @override
  String get locationBlockedBody =>
      'Votre téléphone n\'affichera plus la boîte de dialogue d\'autorisation - elle doit être modifiée dans les paramètres.';

  @override
  String get locationBlockedDetail =>
      'Continuez sans elle si vous préférez.Solar revient à une journée typique de saison intermédiaire et tout le reste n\'est pas affecté.';

  @override
  String get locationServiceOffTitle =>
      'Les services de localisation sont désactivés.';

  @override
  String get locationServiceOffBody =>
      'Il s\'agit d\'un commutateur à l\'échelle de l\'appareil, pas d\'une autorisation d\'application - aucune application ne peut voir où vous êtes jusqu\'à ce qu\'elle soit réactivée.';

  @override
  String get locationServiceOffDetail =>
      'Continuez sans cela si vous préférez.Solar revient à une journée typique de mi-saison.';

  @override
  String get locationNoFixTitle => 'Impossible de trouver une solution.';

  @override
  String get locationNoFixBody =>
      'L\'autorisation est accordée, mais votre téléphone n\'a aucune position pour le moment - généralement à l\'intérieur, sous terre ou lors d\'un démarrage à froid.';

  @override
  String get locationNoFixDetail =>
      'Réessayez ou continuez : nous le récupérerons la prochaine fois que vous ouvrirez l\'application quelque part avec une vue sur le ciel.';

  @override
  String get keepMyNumberLive => 'Démarrer mon essai gratuit';

  @override
  String get explainTitle => 'L\'arithmétique';

  @override
  String get explainSubtitle =>
      'Nous montrons notre travail.Vous le vérifieriez de toute façon.';

  @override
  String get explainEstimates =>
      'Ce sont des estimations de votre configuration.Enregistrez vos remplissages et cela devient spécifique à vous : six fourgons sur dix sont à moins de 8 % au cinquième remplissage, et cinq sur six après six semaines.';

  @override
  String get explainWhyThisOne => 'POURQUOI CELUI-CI';

  @override
  String explainBinding(String binding) {
    return 'Chacun d\'entre eux divise une capacité par un taux.$binding donne la plus petite réponse, c\'est donc votre limite.';
  }

  @override
  String explainCloseCall(String names) {
    return 'Chacun de ces éléments divise une capacité par un taux.$names atterrissent dans la marge les uns des autres, nous ne prétendrons donc pas savoir lequel vous frappez en premier.L\'enregistrement de quelques remplissages les sépare.';
  }

  @override
  String explainHeadroom(String resource, String duration, String days) {
    return 'Vient ensuite $resource à $duration — $days jours de marge que vous n\'utilisez pas.';
  }

  @override
  String explainListAnd(String items, String last) {
    return '$items et $last';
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
    return 'entre $low et $high';
  }

  @override
  String get revealYourAutonomy => 'VOUS POUVEZ RESTER OUT';

  @override
  String revealYouSaid(String guess) {
    return 'VOUS AVEZ DIT $guess';
  }

  @override
  String revealHeroSemantic(String duration) {
    return 'Vous pouvez rester dehors $duration';
  }

  @override
  String revealGapMore(String delta) {
    return 'C\'est $delta plus que vous ne le pensiez.';
  }

  @override
  String revealGapLess(String delta) {
    return 'C\'est$delta de moins que vous ne le pensiez.';
  }

  @override
  String revealGapAtLeastMore(String delta) {
    return 'C\'est au moins $delta de plus que vous ne le pensiez.';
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
    return 'C\'est au moins $delta de moins que vous ne le pensiez.';
  }

  @override
  String horizonUntil(String weekday) {
    return 'Vous êtes bon jusqu\'à $weekday.';
  }

  @override
  String get horizonTodayMorning => 'Vous êtes à sec ce matin.';

  @override
  String get horizonTodayAfternoon => 'Vous êtes à sec cet après-midi.';

  @override
  String get horizonTodayEvening => 'Vous êtes à sec ce soir.';

  @override
  String get horizonTodayNight => 'Vous êtes à sec ce soir.';

  @override
  String get horizonTomorrowMorning => 'Vous êtes à sec demain matin.';

  @override
  String get horizonTomorrowAfternoon => 'Vous êtes à sec demain après-midi.';

  @override
  String get horizonTomorrowEvening => 'Vous êtes à sec demain soir.';

  @override
  String get horizonTomorrowNight => 'Vous êtes à sec demain soir.';

  @override
  String get horizonBeyond =>
      'Pendant une semaine.Nous l\'affinerons au fur et à mesure que les prévisions arrivent.';

  @override
  String get revealSharpenSolar => 'Aiguiser mon énergie solaire';

  @override
  String get revealSkip => 'Passer au résultat';

  @override
  String get revealWhatWouldFixIt =>
      'Qu\'est-ce qui me donnerait plus de temps ?';

  @override
  String get revealWhatWouldFixItHint =>
      'Déplacez votre construction et regardez le numéro suivre';

  @override
  String get tuneTitle => 'Qu\'est-ce qui vous donnerait plus de temps ?';

  @override
  String get tuneSubtitle => 'Déplacez n\'importe quoi.Le numéro suit.';

  @override
  String get tuneDisclaimer =>
      'Rien ici ne change votre construction - c\'est le même exercice arithmétique contre une camionnette que vous pourriez avoir.';

  @override
  String get tuneHowWeGotThis => 'Comment nous avons obtenu cela';

  @override
  String get tuneFreshWater => 'Eau douce';

  @override
  String get tuneGreyWater => 'Eau grise';

  @override
  String get tuneGreyTank => 'Réservoir gris';

  @override
  String get tunePropaneBottles => 'Bouteilles de propane';

  @override
  String get tuneSolar => 'Solaire';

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
  String get confirmedTitle => 'Vous y êtes. L\'essai a commencé.';

  @override
  String get confirmedTrialEndsPrefix => 'Votre essai se termine le';

  @override
  String get confirmedRemindSuffix =>
      '.Annulez à tout moment dans les paramètres d\'abonnement de votre magasin.';

  @override
  String get confirmedLogFirstPrefix =>
      'Une chose à faire en premier : enregistrez votre niveau d\'eau actuel.C\'est ce qui transforme notre estimation en';

  @override
  String get confirmedYour => 'votre';

  @override
  String get confirmedNumberSuffix => 'numéro.';

  @override
  String get confirmedLogMyLevels => 'Enregistrer mes niveaux';

  @override
  String get confirmedLater => 'Je le ferai plus tard';

  @override
  String get logActionFillWater => 'Rempli d\'eau douce';

  @override
  String get logActionDumpGrey => 'Versé en gris';

  @override
  String get logActionFillPropane => 'Rempli de propane';

  @override
  String get logActionShorePower => 'À quai';

  @override
  String get logConfirmFillWater => 'Eau douceenregistré.';

  @override
  String get logConfirmDumpGrey => 'Dump gris enregistré.';

  @override
  String get logConfirmFillPropane => 'Propane enregistré.';

  @override
  String get logConfirmShorePower => 'Alimentation à quai enregistrée.';

  @override
  String get logFullHintWater => 'rempli jusqu\'en haut';

  @override
  String get logFullHintGrey => 'complètement vidé';

  @override
  String get logFullHintPropane => 'bouteilles pleines';

  @override
  String get logFullHintPower => 'batterie pleine';

  @override
  String get logModeFilledUp => 'Remplie';

  @override
  String get logModeEmptied => 'Vidé';

  @override
  String get logModeAdded => 'Ajouté';

  @override
  String get logModeDumped => 'Vangé';

  @override
  String get logModeTankReads => 'Le réservoir lit';

  @override
  String get logIt => 'Logit';

  @override
  String get logStepLess => 'Moins';

  @override
  String get logStepMore => 'Plus';

  @override
  String get logExactTitle => 'Montant exact';

  @override
  String get logExactHint => 'Entrez un montant exact';

  @override
  String logExactRange(String min, String max) {
    return 'Entrez un nombre compris entre $min et $max';
  }

  @override
  String logLevelSemantic(String action) {
    return '$action niveau';
  }

  @override
  String logPercentSemantic(int percent) {
    return '$percent pour cent';
  }

  @override
  String logAmountSemantic(String action, String amount) {
    return '$action,$amount';
  }

  @override
  String get modelShiftEyebrow => 'MODÈLE MATURED';

  @override
  String modelShiftLead(String noun) {
    return 'Votre $noun réel est de';
  }

  @override
  String modelShiftRate(String rate) {
    return '$rate/jour';
  }

  @override
  String modelShiftMiddle(String prior) {
    return ', pas le $prior que nous avons supposé.Votre numéro';
  }

  @override
  String modelShiftGain(String days, String direction) {
    return 'vient d\'avoir $days jours $direction';
  }

  @override
  String get modelShiftLonger => 'plus long';

  @override
  String get modelShiftShorter => 'plus court';

  @override
  String get modelShiftBody =>
      'Nous avons suffisamment de données.Passer des estimations à votre consommation réelle.';

  @override
  String get modelShiftNounWater => 'consommation d\'eau';

  @override
  String get modelShiftNounGrey => 'production d\'eau grise';

  @override
  String get modelShiftNounPower => 'consommation d\'énergie';

  @override
  String get modelShiftNounPropane => 'consommation de propane';

  @override
  String get analyticsTitle => 'Aidez à améliorer l\'application';

  @override
  String get analyticsBody =>
      'Désactivé par défaut.L\'activer envoie les écrans que vous avez atteint et approximativement jusqu\'où votre configuration vous mène, en bandes plutôt qu\'en chiffres exacts.Jamais votre position, jamais vos journaux, jamais rien qui puisse vous identifier ou identifier votre camionnette.Vous pouvez le désactiver à tout moment.';

  @override
  String get buildTitle => 'Votre build';

  @override
  String get buildSubtitle => 'Déplacez n\'importe quoi.Le numéro suit.';

  @override
  String get buildFreshWater => 'Eau douce';

  @override
  String get buildGreyWater => 'Eau grise';

  @override
  String get buildBattery => 'Batterie';

  @override
  String get buildSolar => 'Solaire';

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
  String get buildCrewTwo => 'Deux';

  @override
  String get buildCrewTwoKids => 'Deux + enfants';

  @override
  String get buildSave => 'Enregistrer dans ma version';

  @override
  String get buildSaved => 'Build saved.';

  @override
  String get buildSaveFailed =>
      'Couldn\'t save your build. Your changes are still here.';

  @override
  String get buildDiscard => 'Rejeter';

  @override
  String get buildDiscardTitle => 'Discard changes?';

  @override
  String get buildDiscardBody =>
      'Your edited setup hasn\'t been saved. Discard it and go back to your saved build?';

  @override
  String get buildShare => 'Partager ma configuration';

  @override
  String get shareEmpty =>
      'Déterminer la durée de vie de ma camionnette hors réseau.';

  @override
  String shareFresh(String amount) {
    return '$amount frais';
  }

  @override
  String shareGrey(String amount) {
    return '${amount}gris';
  }

  @override
  String shareSolar(String watts) {
    return '$watts W solaire';
  }

  @override
  String get buildOfflineMaps => 'Cartes et stockage hors ligne';

  @override
  String get buildSubscription => 'Abonnement';

  @override
  String get buildDiagnostics => 'Diagnostics';

  @override
  String get notifyHeading => 'NOTIFICATIONS';

  @override
  String get notifyVanLabel => 'Votre fourgon';

  @override
  String get notifyVanDetail =>
      'Réservoirs, électricité et prévisions — seulement lorsque quelque chose est sur le point de changer ce que vous pouvez faire.Cela a fonctionné sur ce téléphone, ils arrivent donc sans signal.';

  @override
  String get notifySilent => 'Off.Nous ne vous informerons de rien.';

  @override
  String notifyQuietHours(String from, String until, int cap) {
    return 'Rien n\'est jamais envoyé entre $from :00 et $until :00, et jamais plus de $cap par semaine.Éteignez les deux et nous ne disons rien du tout.';
  }

  @override
  String get notifyOngoingLabel => 'Gardez le numéro à l\'ombre';

  @override
  String get notifyOngoingDetail =>
      'Une notification silencieuse et permanente indiquant combien de temps il vous reste.Cela ne fait jamais de bruit et ne compte jamais dans le plafond hebdomadaire.';

  @override
  String get notifyObserveLabel =>
      'Laissez l\'application remarquer où je me trouve';

  @override
  String get notifyObserveDetail =>
      'Une position corrigée à chaque fois que vous ouvrez l\'application, utilisée pour déterminer les jours où vous avez conduit.Rien n\'est envoyé nulle part.';

  @override
  String get notifyOffWhat =>
      'Les notifications sont désactivées pour Vantera.';

  @override
  String get notifyOffKnown =>
      'Rien n\'arrivera jusqu\'à ce que vous les réactiviez - tout le reste dans l\'application n\'est pas affecté.';

  @override
  String get notifyOpenSettings => 'Ouvrir les paramètres de notification';

  @override
  String get whatIfWouldBe => 'SERAIT';

  @override
  String whatIfNoChange(String resource) {
    return 'Ne le déplace pas - $resource s\'épuise toujours en premier.';
  }

  @override
  String whatIfLimit(String resource, String days) {
    return '$resource estla limite · $days';
  }

  @override
  String get factCost => 'Coût';

  @override
  String get factAccess => 'Accès';

  @override
  String get factFitting => 'Raccord';

  @override
  String get factWaterPressure => 'Pression de l\'eau';

  @override
  String get factOperator => 'Opérateur';

  @override
  String get factHeightBarrier => 'Hauteur de la barrière';

  @override
  String get factNotKnown => 'Inconnu';

  @override
  String get disagreementTitle => 'Rapports en désaccord';

  @override
  String disagreementCount(int count, String verdict) {
    return '$count ×$verdict';
  }

  @override
  String disagreementBodyNoConsensus(String counts) {
    return '$counts.Rien ici n’est réglé.';
  }

  @override
  String disagreementBody(String counts, String verdict) {
    return '$counts.Rien ici n\'est réglé - le rapport le plus récent disait $verdict.';
  }

  @override
  String get verdictWorking => 'working';

  @override
  String get verdictBlocked => 'bloqué';

  @override
  String get verdictClosed => 'fermé définitivement';

  @override
  String get verdictPriceChanged => 'prix modifié';

  @override
  String get verdictBarrierWrong => 'hauteur de la barrière incorrecte';

  @override
  String get verdictMoved => 'déplacé';

  @override
  String get verdictBroken => 'cassé';

  @override
  String get reportSheetTitle => 'Qu\'est-ce qui ne va pas ?';

  @override
  String get reportSheetNoteHint => 'Autre chose ?(facultatif)';

  @override
  String get reportSheetTakePhoto => 'Prendre une photo';

  @override
  String get reportSheetChoosePhoto => 'Choisir dans la bibliothèque';

  @override
  String get photoDeniedTitle => 'L\'accès est désactivé';

  @override
  String get photoDeniedBody =>
      'Vantera a besoin d\'un accès pour joindre une photo à votre rapport.Vous pouvez l\'activer dans les paramètres de votre téléphone pour cette application — les photos restent sur ce téléphone.';

  @override
  String get reportSheetPhotoAttached => 'Photo ci-jointe · supprimer';

  @override
  String get reportSheetSubmit => 'Envoyer le rapport';

  @override
  String reportSheetPhotoRejected(String reason) {
    return 'Photo non utilisable : $reason';
  }

  @override
  String get reportSheetThanks => 'Rapporté — merci';

  @override
  String get reportSheetRateLimited =>
      'Cela fait beaucoup de rapports.Réessayez sous peu.';

  @override
  String get detailOwnPhotoNote =>
      'Votre photo.Stocké sur ce téléphone, non partagé.';

  @override
  String get detailPhotoMissing =>
      'Your photo for this stop is no longer on this phone. Take a new one below to attach it again.';

  @override
  String get directions => 'Directions';

  @override
  String get details => 'Détails';

  @override
  String get detailConfirm => 'Confirmer';

  @override
  String get detailConfirmed => 'Confirmé';

  @override
  String get detailReportProblem => 'Signaler un problème';

  @override
  String get detailConfirmThanks => 'Confirmé — merci';

  @override
  String get detailConfirmFailed => 'Cela n\'a pas été enregistré.Réessayez.';

  @override
  String get detailLoadFailedTitle => 'Impossible de charger cet arrêt';

  @override
  String get detailLoadFailedBody =>
      'La lecture a échoué : l\'arrêt est peut-être toujours sur ce téléphone.Revenez en arrière et réessayez.';

  @override
  String get detailConfirmRateLimited =>
      'Cela fait beaucoup de confirmations.Réessayez sous peu.';

  @override
  String noMapsApp(String coordinate) {
    return 'Aucune application de cartes — $coordinate';
  }

  @override
  String noMapsAppCopied(String coordinate) {
    return 'Aucune application de cartes — $coordinate copié';
  }

  @override
  String get detailAttribution =>
      'Données © Contributeurs OpenStreetMap, ODbL.Les rapports de la communauté proviennent de personnes qui se sont tenues ici.';

  @override
  String get detailMissingTitle => 'Arrêt non téléchargé';

  @override
  String get detailMissingBody =>
      'Cet arrêt ne se trouve dans aucune région sur ce téléphone.Téléchargez la région dans laquelle il se trouve et il sera ici, sans signal.';

  @override
  String get nearestWater => 'Eau douce la plus proche';

  @override
  String get nearestGrey => 'Dépotoir gris le plus proche';

  @override
  String get nearestPropane => 'Propane le plus proche';

  @override
  String get nearestHookup => 'Raccordement le plus proche';

  @override
  String get nearestNoLocation =>
      'Ajoutez votre emplacement pour voir les arrêts près de chez vous';

  @override
  String get nearestNoStops =>
      'Aucun arrêt mis en cache pour cette zone pour l\'instant';

  @override
  String nearestBest(String name, int minutes) {
    return '$name ·$minutes min de détour';
  }

  @override
  String get listEmptyNoLocationTitle => 'Aucun emplacement pour l\'instant';

  @override
  String get listEmptyNoLocationBody =>
      'Les arrêts sont classés en fonction de la distance à laquelle ils vous éloignent de votre itinéraire, vous devez donc savoir où vous vous trouvez.';

  @override
  String get listEmptyNoTilesTitle => 'Aucune carte dans cette version';

  @override
  String get listEmptyNoTilesBody =>
      'Cette version n\'a pas de source de tuile configurée, les arrêts peuvent donc être répertoriés mais pas dessinés.Le classement fonctionne toujours.';

  @override
  String get listEmptyNoDataTitle => 'Rien téléchargé ici';

  @override
  String get listEmptyNoDataBody => 'No stops saved for this area yet.';

  @override
  String listSemanticDetour(int minutes) {
    return '$minutes détour d\'une minute';
  }

  @override
  String get listSemanticEstimated => 'estimé';

  @override
  String listSemanticKilometres(int km) {
    return '$km kilomètres';
  }

  @override
  String listSemanticDistance(String distance) {
    return '$distance loin';
  }

  @override
  String get listSemanticBlocked => 'rapporté bloqué';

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
    return 'Rapporté bloqué $ago';
  }

  @override
  String freshnessVans(int count, String ago) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Confirmé par $count fourgons · dernier $ago',
      one: 'Confirmé par 1 fourgon · $ago',
    );
    return '$_temp0';
  }

  @override
  String freshnessConfirmed(String ago) {
    return 'Dernier confirmé$ago';
  }

  @override
  String agoMonths(int count) {
    return '$count mois il y a';
  }

  @override
  String agoWeeks(int count) {
    return '$count semaines il y a';
  }

  @override
  String agoDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '__PH_il y a 2__ jours',
      one: 'il y a 1 jour',
    );
    return '$_temp0';
  }

  @override
  String agoHours(int count) {
    return '__PH_il y a 0__ h';
  }

  @override
  String get agoJustNow => 'à l\'instant';

  @override
  String cardDetour(int minutes) {
    return '$minutes min de détour';
  }

  @override
  String cardDetourEstimated(int minutes) {
    return '~$minutes min de détour, estimé';
  }

  @override
  String get chipPotableWater => 'Eau potable';

  @override
  String get chipBlack => 'Noir';

  @override
  String get chipLpg => 'GPL';

  @override
  String get chipShorePower => 'Prise de quai';

  @override
  String chipHeightLimit(String height) {
    return '${height}limite';
  }

  @override
  String get chipHeightUnknown => 'Hauteur inconnue';

  @override
  String get back => 'Retour';

  @override
  String get forecastTitle => '7 prochains jours';

  @override
  String get forecastPlanEyebrow => 'LE PLAN';

  @override
  String get forecastEmpty =>
      'Aucun plan ne peut encore être dessiné - enregistrez un niveau ou deux et revenez.';

  @override
  String get forecastRefreshFailed =>
      'Couldn\'t refresh the forecast. Showing the last saved plan.';

  @override
  String get forecastLive => 'Prévisions en direct.';

  @override
  String forecastLiveKnown(String age) {
    return 'Mise à jour $age.';
  }

  @override
  String get forecastCached => 'En cacheprévisions.';

  @override
  String forecastCachedKnown(String age) {
    return 'Dernière mise à jour $age — aucune connexion depuis.';
  }

  @override
  String get forecastClimatology =>
      'Aucune prévision pour une partie de cette semaine.';

  @override
  String get forecastClimatologyKnown =>
      'Utilisation de la moyenne saisonnière de l\'endroit où vous vous trouvez.';

  @override
  String get today => 'Aujourd\'hui';

  @override
  String get tomorrow => 'Demain';

  @override
  String forecastDaySemantic(
    String when,
    String limitedBy,
    String remaining,
    String weather,
  ) {
    return '$when, limité par $limitedBy, $remaining gauche, $weather';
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
  String get weatherTypicalSun => 'soleil typique';

  @override
  String weatherSunHours(String value) {
    return '${value}soleil-h';
  }

  @override
  String weatherCelsius(String value) {
    return '$value °C';
  }

  @override
  String get rungForecast => 'prévisions';

  @override
  String get rungCached => 'mis en cache';

  @override
  String get rungSeasonal => 'saisonnier';

  @override
  String get rungNoData => 'aucune donnée';

  @override
  String get spokenFreshWater => 'eau douce';

  @override
  String get spokenGreyWater => 'eau grise';

  @override
  String get spokenPower => 'électricité';

  @override
  String get spokenPropane => 'propane';

  @override
  String get spokenBattery => 'lela batterie';

  @override
  String whyRunsOutFirst(String resource) {
    return '$resource s\'épuise en premier ce jour-là.';
  }

  @override
  String whyRange(String low, String high, String basis) {
    return 'Entre $low et $high à ce rythme — $basis.';
  }

  @override
  String get whyBasisToday => 'la météo d\'aujourd\'hui est la plus connue';

  @override
  String whyBasisDay(int day) {
    return 'jour $day de la prévision';
  }

  @override
  String caveatAssumingFull(String resources) {
    return 'En supposant que les réservoirs sont pleins – rien n\'a encore été enregistré pour $resources.Enregistrez un niveau et ce plan devient une mesure au lieu d\'une hypothèse.';
  }

  @override
  String caveatList(String items, String last) {
    return '$items et $last';
  }

  @override
  String get diagnosticsTitle => 'Diagnostics';

  @override
  String get clockSkewWhat => 'L\'horloge de votre téléphone a changé.';

  @override
  String clockSkewKnown(String duration) {
    return 'Certains de vos journaux sont datés du $duration dans le futur, donc les heures dans l\'application peuvent être erronées jusqu\'à ce qu\'elle rattrape son retard.Vos niveaux et totaux ne sont pas affectés.';
  }

  @override
  String durationDays(int count) {
    return '$count jours';
  }

  @override
  String durationHours(int count) {
    return '$count heures';
  }

  @override
  String get diagnosticsRecentErrors => 'ERREURS RÉCENTES';

  @override
  String get diagnosticsNoErrors => 'Rien ne s\'est mal passé cette session.';

  @override
  String get diagnosticsBreadcrumbs => 'BREADCRUMBS';

  @override
  String get diagnosticsNoBreadcrumbs => 'Rien enregistré pour l\'instant.';

  @override
  String get diagnosticsExport => 'Exporter l\'offre groupée de support';

  @override
  String get diagnosticsExportHint =>
      'Ouvre le partagefeuille avec un fichier de rapport.Il ne contient aucune donnée de localisation.';

  @override
  String get diagnosticsExportNoDb =>
      'Rien à exporter : la base de données n\'a pas pu être ouverte lors de ce lancement.';

  @override
  String get diagnosticsExportFailed =>
      'Impossible de créer le bundle.Réessayez.';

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
      'Le bundle répertorie les décomptes, les versions et les messages d\'erreur.Il ne contient jamais vos positions, le contenu de votre journal ou votre e-mail.';

  @override
  String get recent => 'RECENT';

  @override
  String get last14Days => '14 DERNIERS JOURS';

  @override
  String get yourLog => 'Votre journal';

  @override
  String get worksOffline => 'fonctionne hors ligne · se synchronise plus tard';

  @override
  String get opensAmountEntry => 'Ouvre l\'entrée du montant';

  @override
  String get filterAll => 'Tout';

  @override
  String get filterFresh => 'Fresh';

  @override
  String get logEmptyFilteredTitle => 'Rien ici pour l\'instant';

  @override
  String get logEmptyTitle => 'Aucune entrée pour l\'instant';

  @override
  String get logEmptyFilteredBody =>
      'Rien n\'est enregistré pour cette ressource.D\'autres ressources peuvent avoir des entrées.';

  @override
  String get logEmptyBody =>
      'Votre numéro est une estimation de votre configuration jusqu\'à ce que vous enregistriez un remplissage ou un vidage.Le premier est celui qui apprend le plus au modèle.';

  @override
  String get logLoadFailedWhat => 'Votre journal n\'a pas pu être chargé.';

  @override
  String get logLoadFailedKnown =>
      'Vos entrées sont toujours enregistrées sur ce téléphone — redémarrez l\'application pour réessayer.';

  @override
  String logReads(String amount) {
    return 'lit $amount';
  }

  @override
  String get logWaitingToSync => 'en attente de synchronisation';

  @override
  String get logRowFresh => 'Eau fraîche';

  @override
  String get logRowGrey => 'Griseau';

  @override
  String get logRowPropane => 'Propane';

  @override
  String get logRowPower => 'Power';

  @override
  String get undoFailed => 'Impossible de restaurer cette entrée.';

  @override
  String get recentUnavailable =>
      'Impossible de charger les entrées récentes.Ils sont toujours enregistrés sur ce téléphone.';

  @override
  String get resourceNoEntries =>
      'Aucune entrée pour cette ressource pour l\'instant.';

  @override
  String get resourceMissingTitle => 'Non installé';

  @override
  String resourceMissingBody(Object resource) {
    return 'Aucun système $resource n\'est configuré pour cette camionnette, il n\'y a donc rien ici à mesurer.';
  }

  @override
  String percentAccurate(int percent) {
    return '$percent % de précision';
  }

  @override
  String modelAccurateSemantic(int percent) {
    return 'modèle $percent pour cent de précision';
  }

  @override
  String vsEstimate(String delta) {
    return '$delta % par rapport à l\'est.';
  }

  @override
  String get chartCaptionMeasured =>
      'Les barres sont ce que vous avez utilisé.La ligne pointillée est ce que nous avons estimé.';

  @override
  String get chartCaptionEstimated =>
      'Rien n\'est encore enregistré dans cette fenêtre — la ligne pointillée est notre estimation pour votre configuration.';

  @override
  String get confidenceEstimated => 'estimée à partir de votre configuration';

  @override
  String get confidenceLearning => 'apprentissage à partir de vos journaux';

  @override
  String get confidenceMeasured => 'mesuré à partir de votrebûches';

  @override
  String get unitSpokenLitres => 'litres';

  @override
  String get unitSpokenGallons => 'gallons';

  @override
  String get unitSpokenKilograms => 'kilogrammes';

  @override
  String get unitSpokenPounds => 'livres';

  @override
  String get unitSpokenWattHours => 'wattheures';

  @override
  String get breakdownShowers => 'douches';

  @override
  String get breakdownDishes => 'vaisselle';

  @override
  String get breakdownDrinkingCooking => 'boire +cuisine';

  @override
  String get breakdownHygiene => 'hygiène';

  @override
  String get breakdownDog => 'chien';

  @override
  String get breakdownShowerDishesHygiene => 'douche + vaisselle + hygiène';

  @override
  String get breakdownCaptured => 'capturé';

  @override
  String get breakdownGenerated => 'généré';

  @override
  String get breakdownLoad => 'charge';

  @override
  String get breakdownSolar => 'solaire';

  @override
  String get breakdownAlternator => 'alternateur';

  @override
  String get breakdownFridge => 'réfrigérateur';

  @override
  String get breakdownDevices => 'appareils';

  @override
  String get breakdownWaterPump => 'pompe à eau';

  @override
  String get breakdownHeaterFan => 'ventilateur de chauffage';

  @override
  String get breakdownInverterIdle => 'onduleurinactif';

  @override
  String get breakdownParasitic => 'parasite';

  @override
  String get breakdownCooking => 'cuisson';

  @override
  String get breakdownHeating => 'chauffage';

  @override
  String get downloadsLoadFailedWhat =>
      'Vos téléchargements n\'ont pas pu être répertoriés.';

  @override
  String get downloadsLoadFailedKnown =>
      'Les cartes elles-mêmes sont toujours sur ce téléphone.';

  @override
  String get deleteRegionFailed =>
      'Impossible de supprimer ce téléchargement.Il est toujours sur ce téléphone.';

  @override
  String get nearestUnavailable =>
      'Impossible de vérifier les arrêts à proximité';

  @override
  String get stopsLoadFailed =>
      'Impossible de charger les arrêts.Vos téléchargements sont toujours sur ce téléphone.';

  @override
  String get reportSheetFailed =>
      'Impossible d\'envoyer le rapport.Votre note et votre photo sont toujours là. Réessayez.';

  @override
  String get reportSheetPhotoFailed => 'Impossible de joindre la photo.';

  @override
  String get verdictOther => 'un changement';

  @override
  String get photoConsent =>
      'Les photos sont stockées sur ce téléphone uniquement.Les informations de localisation et de caméra sont supprimées avant que la photo ne soit enregistrée, et rien n\'est téléchargé ou montré à quelqu\'un d\'autre.';

  @override
  String get dwellPromptArrived =>
      'Installé. Une vérification rapide du réservoir rend désormais les prochains jours plus précis.';

  @override
  String get dwellPromptDeparted =>
      'En déplacement.Ce que vous avez utilisé pendant que vous étiez garé est la chose la plus utile que vous puissiez nous dire.';

  @override
  String get dwellPromptLogLevels => 'Niveaux de journalisation';

  @override
  String get dwellPromptLogFillDump =>
      'Enregistrer un remplissage ou un vidage';

  @override
  String get dwellPromptNotNow => 'Pas maintenant';

  @override
  String get dwellPromptStopAsking => 'Arrêtez de demander';

  @override
  String get dwellStopTitle => 'Arrêtez ces enregistrements ?';

  @override
  String get dwellStopBody =>
      'L\'application cessera de remarquer lorsque vous êtes garé et ne suggérera plus de vous connecter.Vous pouvez le réactiver à tout moment à partir des paramètres de notification de l\'onglet Créer.';

  @override
  String get dwellStopCancel => 'Conservez-les';

  @override
  String get dwellStopDone =>
      'Les enregistrements sont désactivés.Réactivez-les à tout moment à partir de l\'onglet Construire.';

  @override
  String get dwellStopFailed =>
      'Impossible de sauvegarder cela.Les enregistrements sont toujours en cours.';

  @override
  String verdictCloseCall(String list) {
    return '$list s\'épuisent ensemble.';
  }

  @override
  String get verdictCloseCallDetail =>
      'Ils se situent dans la marge de cette estimation - enregistrez quelques remplissages et nous pouvons les distinguer.';

  @override
  String get verdictGrey => 'L\'eau grise s\'écoule en premier.';

  @override
  String get verdictWater => 'L\'eau douce s\'écoule en premier.';

  @override
  String get verdictPower => 'L\'électricité s\'épuise en premier.';

  @override
  String get verdictPropane => 'Le propane s\'épuise en premier.d\'abord.';

  @override
  String get verdictNotPower =>
      'Pas d\'alimentation.La plupart des gens se trompent.';

  @override
  String verdictPowerHeadroom(int days) {
    return 'Votre réservoir gris a $days jours d\'espace libre que vous n\'utilisez pas.';
  }

  @override
  String get verdictPowerNoHeadroom => 'Rien d\'autre ne vous retient.';

  @override
  String get verdictPropaneDetail =>
      'Pas l\'eau - vos réservoirs durent plus longtemps que vos bouteilles.';

  @override
  String get stripNow => 'Maintenant';

  @override
  String stripDaySemantic(String when, String resource) {
    return '$when, limité par $resource';
  }

  @override
  String stripFlipTail(String resource) {
    return '.$resource devient votre limite à la place.';
  }

  @override
  String stripFlipTailBecause(String because, String resource) {
    return '— $because.$resource devient votre limite à la place.';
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
      'Aucun arrêt ne correspond à vos filtres';

  @override
  String listEmptyFilteredBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count arrêts sont téléchargés ici, mais vos filtres les cachent tous.',
      one: '1 arrêt est téléchargé ici, mais vos filtres se cachentit.',
    );
    return '$_temp0';
  }

  @override
  String get listClearFilters => 'Effacer les filtres';

  @override
  String get mapRecentre => 'Centrer sur ma camionnette';

  @override
  String get gateDiagnostics => 'Diagnostics et assistance';

  @override
  String resourceLogCta(String resource) {
    return 'Journal $resource';
  }

  @override
  String get logActionDumpBlack => 'Dumped black';

  @override
  String get logConfirmDumpBlack => 'Dépotoir noir enregistré.';

  @override
  String get logFullHintBlack => 'vidé complètement';

  @override
  String get logRowBlack => 'Eau noire';

  @override
  String get logWhenEyebrow => 'QUAND';

  @override
  String get logWhenNow => 'Tout à l\'heure';

  @override
  String get logWhenHint => 'Changer quand cela s\'est produit';

  @override
  String get logWhenFuture =>
      'Choisissez une heure dans le passé - une entrée ne peut pas avoir eu lieu plus tard que maintenant.';

  @override
  String logWhenSemantic(String when) {
    return 'C\'est arrivé $when';
  }

  @override
  String get recoveryVaultTitle => 'Débutfresh';

  @override
  String get recoveryVaultBody =>
      'Cet appareil n\'a pas pu déverrouiller la base de données précédente, une nouvelle a donc été démarrée.Rien n\'a été supprimé : l\'ancien fichier a été conservé dans le stockage de l\'application sous le nom vantera.sqlite.orphaned, et l\'assistance peut vous expliquer comment le récupérer.';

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
