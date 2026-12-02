// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class LEs extends L {
  LEs([String locale = 'es']) : super(locale);

  @override
  String get appTitle => 'Vantera';

  @override
  String get autonomyEyebrow => 'FUERA DE LA RED PARA';

  @override
  String lastUpdated(String date) {
    return 'pausado · última actualización $date';
  }

  @override
  String get notUpdating => 'pausado';

  @override
  String get logCtaEmpty =>
      'No se ha registrado nada todavía.Estimaciones hasta que registre un llenado.';

  @override
  String logCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entradas registradas · mejora de la precisión del modelo',
      one: '1 entrada registrada · mejora de la precisión del modelo',
    );
    return '$_temp0';
  }

  @override
  String get logAFillOrDump => 'Registra un llenado o volcado';

  @override
  String get sevenDayPlan => 'Plan de siete días';

  @override
  String get sevenDayPlanHint => 'Abre el plan completo';

  @override
  String get solarUnavailable => 'Pronóstico solarno disponible.';

  @override
  String get solarUnavailableKnown =>
      'Usando el rendimiento típico de su configuración.';

  @override
  String get syncedNoForecast =>
      'Sincronizado.El pronóstico solar aún no está disponible.';

  @override
  String failureOffline(String feature) {
    return '$feature no disponible sin conexión.';
  }

  @override
  String failureStorageFull(String feature) {
    return 'Su teléfono no tiene espacio, por lo que $feature no se puede guardar.';
  }

  @override
  String failureClockSkew(String feature) {
    return 'El reloj de su teléfono cambió, por lo que $feature se ha recalculado.';
  }

  @override
  String failurePermissionRevoked(String feature) {
    return '$feature necesita un permiso que estaba desactivado.';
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
    return '${feature}no disponible.';
  }

  @override
  String get retry => 'Reintentar';

  @override
  String get online => 'En línea';

  @override
  String offlineWith(String detail) {
    return 'Sin conexión.$detail';
  }

  @override
  String get allSynced => 'TODO SINCRONIZADO';

  @override
  String toSync(int count) {
    return '$count PARA SINCRONIZAR';
  }

  @override
  String paywallSetUp(String rig) {
    return '$rig — configurar';
  }

  @override
  String paywallWelcomeBack(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Bienvenido de nuevo: sus registros $count y su modelo están exactamente donde los dejóellos.',
      one:
          'Bienvenido de nuevo: su registro 1 y su modelo están exactamente donde los dejó.',
    );
    return '$_temp0';
  }

  @override
  String paywallHeadline(String duration) {
    return 'Estás en $duration - hoy.';
  }

  @override
  String get paywallPromise =>
      'Eso se mueve con el clima y con cada llenado que registras.Vantera lo mantiene bien y menciona la parada que debe hacer antes de que se agote.';

  @override
  String get gateEyebrow => 'SOLO SUSCRIPTORES';

  @override
  String get gateUnlock => 'See plans →';

  @override
  String get gateKeepsYourData =>
      'Prueba gratuita para nuevos suscriptores.Cancele en cualquier momento: sus registros permanecen en este teléfono de cualquier manera.';

  @override
  String get gateLogTitle => 'Aquí es donde el número se convierte en suyo.';

  @override
  String get gateLogBody =>
      'Cada vez que llena y descarga su registro, le enseña el modelo de esta camioneta: sus duchas, su refrigerador.Sin ellos, estamos usando el promedio de otra persona.';

  @override
  String get gateMapTitle =>
      'Agua, vertederos y propano, en el camino en el que ya estás.';

  @override
  String get gateMapBody =>
      'Paradas filtradas según lo que tu camioneta realmente toma y clasificadas por desvío, guardadas en el teléfono, para que el mapa aún funcione en el valle sin señal.';

  @override
  String get gateBuildTitle => 'Cambia la camioneta antes de gastar en ella.';

  @override
  String get gateBuildBody =>
      'Mueve el tanque, la batería o el conjunto y observalos días responden: la misma aritmética que tu número en vivo.Más barato encontrarlo aquí que en un taller.';

  @override
  String get gateForecastTitle => 'Conoce el día que se te acaba.De antemano.';

  @override
  String get gateForecastBody =>
      'Siete días de sol, clima y uso propio, simulados hora a hora.Nombra el día, lo que se acaba y la parada a hacer primero.';

  @override
  String get gateHomeTitle => 'Tu número, en vivo.';

  @override
  String get gateHomeBody =>
      'Esa es tu camioneta detrás de la mancha: tus tanques, tu batería, el clima donde estás, recalculado todos los días.Es real;simplemente no está funcionando todavía.';

  @override
  String get gateResourceTitle => 'La historia completa en un solo tanque.';

  @override
  String get gateResourceBody =>
      'Qué contiene, qué usa realmente, qué tan seguros estamos y la tendencia en cada llenado que ha registrado.';

  @override
  String get gateServiceTitle => 'Todo lo que se sabe sobre esta parada.';

  @override
  String get gateServiceBody =>
      'Lo que se necesita, cuánto cuesta, cuándo alguien descubrió que funciona por última vez y qué tan lejos de su ruta está realmente.';

  @override
  String get gateRegionsTitle => 'Tome el mapa donde no está la señal.';

  @override
  String get gateRegionsBody =>
      'Descargue una región (mosaicos, paradas y pronóstico) y todas las pantallas seguirán funcionando.en el ferry y al final de la pista.Tu eliges lo que se almacena, y ves lo que cuesta.';

  @override
  String get gateMyData => 'Exportar o borrar mis datos';

  @override
  String get accountTitle => 'Tus datos';

  @override
  String get paywallClose => 'Cerrar';

  @override
  String get paywallCloseHint =>
      'Desestima la oferta.La aplicación deja de funcionar por ti;no se elimina nada y aún puedes exportarlo todo.';

  @override
  String guessGapTitle(String delta) {
    return 'Estabas $delta fuera.';
  }

  @override
  String guessGap(String guess, String actual) {
    return 'Adivinaste $guess.Estás en $actual.Esa brecha se cierra cada vez que registras un llenado.';
  }

  @override
  String get tuneDiscoveryTitle => 'Lo resolviste tú mismo.';

  @override
  String tuneDiscovery(String control, String value, String duration) {
    return '$control en $value te lleva a $duration.';
  }

  @override
  String get variantPersonal =>
      'Ese es el número de tu camioneta, no una regla general.';

  @override
  String get variantLoss =>
      'Sin una suscripción, es una captura de pantalla, congelada el día que paras.Sus registros siguen siendo suyos de cualquier manera.';

  @override
  String get variantSocial =>
      'Se vuelve más nítido cada vez que registra un relleno.Nuestro promedio nunca lo hará.';

  @override
  String calibrationFills(int count, String resource) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count MÁS LLENADOS Y SU $resource TARIFA SE PUEDE MEDIR, NO ESTIMAR',
      one: 'UN LLENADO MÁS Y SU $resource TARIFA SE PUEDE MEDIR, NO ESTIMAR',
    );
    return '$_temp0';
  }

  @override
  String get paywallSeePlans => 'Vea el precio →';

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
  String get trialTimelineEyebrow => 'CÓMO ES GRATISOBRAS DE PRUEBA';

  @override
  String get trialTodayWhen => 'Hoy';

  @override
  String trialTodayWhat(String offer) {
    return '$offer comienza ahora.Todo se desbloquea y no se le cobra.';
  }

  @override
  String get trialEndsWhen => 'Luego';

  @override
  String get trialEndsWhat =>
      'Se renueva al precio anterior a menos que cancele: dos toques en Configuración.';

  @override
  String get benefitsEyebrow => 'LO QUE OBTIENE';

  @override
  String get benefitLearnsTitle =>
      'Se convierte en su camioneta, no en una promedio';

  @override
  String get benefitLearnsBody =>
      'su primera entrada mueve el número más que cualquier otra;cada llenado después de que cambia nuestra estimación para sus duchas, su refrigerador, su invierno';

  @override
  String get benefitLiveTitle => 'Un número que se mantiene actualizado';

  @override
  String get benefitLiveBody =>
      'recalculado todos los días en función del clima donde realmente se encuentra, no de dónde partió';

  @override
  String get benefitPlanTitle => 'La semana, antes de que suceda';

  @override
  String get benefitPlanBody =>
      'siete días simulados hora por hora: qué día se seca y qué se agota primero';

  @override
  String get benefitWaterTitle => 'Agua, vertederos y propano en suruta';

  @override
  String get benefitWaterBody =>
      'paradas filtradas según lo que toma su camioneta, clasificadas por desvío, guardadas en el teléfono';

  @override
  String get benefitOfflineTitle => 'Funciona sin señal';

  @override
  String get benefitOfflineBody =>
      'descargue una región y cada pantalla aún se calcula, sin conexión, en este teléfono';

  @override
  String get planAnnual => 'ANUAL';

  @override
  String get planMonthly => 'MENSUAL';

  @override
  String get bestValue => 'MEJORVALOR';

  @override
  String get periodYear => 'año';

  @override
  String get periodMonth => 'mes';

  @override
  String planPerYear(String price) {
    return '$price / año';
  }

  @override
  String planPerMonth(String price) {
    return '$price/mes';
  }

  @override
  String planIntroThen(String offer, String price) {
    return '$offer, luego $price';
  }

  @override
  String planPerMonthBilledYearly(String perMonth) {
    return '$perMonth/mes, facturado anualmente';
  }

  @override
  String planPerMonthSaving(String perMonth, int percent) {
    return '$perMonth/mes, facturado anualmente: $percent% menos que mensual';
  }

  @override
  String autoRenewIntro(String offer, String price) {
    return '$offer, luego $price.Se renueva automáticamente hasta que se cancela.Cancele en cualquier momento en Configuración, al menos 24 horas antes de la renovación.';
  }

  @override
  String autoRenew(String price) {
    return '$price.Se renueva automáticamente hasta que se cancela.Cancele en cualquier momento en Configuración, al menos 24 horas antes de la renovación.';
  }

  @override
  String get checkingPrices => 'Verificando precios con la tienda…';

  @override
  String get priceUnreachable =>
      'No se puede acceder a la tienda, por lo que no podemos mostrarle el precio que se le cobraría.Vuelve a intentarlo cuando tengas señal.';

  @override
  String get buying => 'Un momento…';

  @override
  String get checkingPrice => 'Comprobando precio…';

  @override
  String get priceUnavailable => 'Precio no disponible';

  @override
  String get priceUnavailableHint =>
      'No disponible hasta que la tienda confirme el precio';

  @override
  String startFree(String offer) {
    return 'Inicio $offer';
  }

  @override
  String subscribeFor(String price) {
    return 'Suscríbete — $price';
  }

  @override
  String get noChargeToday =>
      'Sin cargo hoy.Cancele en cualquier momento en Configuración.';

  @override
  String get restorePurchases => 'Restaurar compras';

  @override
  String get restoring => 'Consultando con la tienda…';

  @override
  String get terms => 'Términos';

  @override
  String get privacy => 'Privacidad';

  @override
  String couldNotOpen(String url) {
    return 'No se pudo abrir $url';
  }

  @override
  String get storeNoConnectionPurchase =>
      'Sin conexión con la tienda.No se cobró nada.';

  @override
  String get storeFailedPurchase =>
      'La tienda no pudo completar eso.No se cobró nada.';

  @override
  String get storePurchasePending =>
      'Su compra está esperando aprobación.Todo se desbloquea automáticamente una vez que se aprueba.';

  @override
  String get restored => 'Restaurado.Ya está todo listo.';

  @override
  String get nothingToRestore =>
      'No hay nada que restaurar en esta cuenta de la tienda.';

  @override
  String get storeNoConnectionRestore =>
      'No hay conexión a la tienda.Vuelve a intentarlo cuando tengas señal.';

  @override
  String get storeFailedRestore =>
      'La tienda no pudo verificar eso.Vuelva a intentarlo en breve.';

  @override
  String trialEndsOn(String date) {
    return 'Su prueba finaliza el $date.';
  }

  @override
  String get sinceYouStarted => 'DESDE QUE COMENZÓ';

  @override
  String fillsLogged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'rellenos y volcados registrados',
      one: 'rellenar o volcar registrado',
    );
    return '$_temp0';
  }

  @override
  String yourRealUse(String resource, String confidence) {
    return '$resource: su uso real.$confidence';
  }

  @override
  String perDay(String amount) {
    return '$amount/día';
  }

  @override
  String get modelAccuracy =>
      'precisión del modelo, medida con respecto a sus propios registros';

  @override
  String get nothingToDo => 'Nada que hacer si desea continuar.';

  @override
  String planStartsOn(String date) {
    return 'El $date comienza su plan.No hay nada que hacer si desea continuar.';
  }

  @override
  String get soundsGood => 'Suena bien';

  @override
  String get managePlan => 'Administrar plan';

  @override
  String get recoveryEyebrow => 'ALGO ESTÁ MAL';

  @override
  String recoveryTitle(String app) {
    return '$app no se pudo iniciar.';
  }

  @override
  String get recoveryBody =>
      'Sus registros todavía están en este teléfono; la aplicación simplemente no se puede abrir en este momento.Enviar el informe a continuación es la forma más rápida de recuperarlos y no contiene datos de ubicación ni nada sobre dónde ha estacionado.';

  @override
  String get recoverySend => 'Enviar un informe';

  @override
  String get recoverySendFailed =>
      'Couldn\'t open the share sheet. Try again, or contact support.';

  @override
  String get recoveryStartOver => 'Comenzar de nuevo';

  @override
  String get recoveryStartOverWarning =>
      'Al comenzar de nuevo se eliminan todos los registros, todas las regiones descargadas y la configuración de su camioneta.No se puede deshacer y su suscripción no se ve afectada; restáurela desde el muro de pago después.';

  @override
  String get recoveryDeleting => 'Eliminando…';

  @override
  String get recoveryConfirmDelete => 'Sí, elimine todo y reinicie';

  @override
  String get cancel => 'Cancelar';

  @override
  String get recoveryDoneTitle => 'Listo';

  @override
  String recoveryDoneBody(String app) {
    return 'Cierre $app completamente y ábralo nuevamente para terminar de configurar.';
  }

  @override
  String get ok => 'OK';

  @override
  String gaugeOpensDetail(String resource) {
    return 'Abre$resource en detalle';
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
    return '$weekday $date: no se registró nada';
  }

  @override
  String chartEstimatePerDay(String amount, String unit) {
    return 'Estimado $amount $unit por día';
  }

  @override
  String chartEmpty(int days) {
    return 'Tabla de uso diario.No se registró nada en los últimos $days días.';
  }

  @override
  String chartSummary(int days, int measured) {
    return 'Tabla de uso diario, $days días, $measured de ellos medidos.';
  }

  @override
  String get quickLog => 'Registro rápido';

  @override
  String get backToActions => 'Volver a la lista de acciones';

  @override
  String get undo => 'Deshacer';

  @override
  String get logNotSaved =>
      'Eso no se guardó.No se registró nada; inténtelo de nuevo.';

  @override
  String get entryDeleted => 'Entrada eliminada.';

  @override
  String get deleteFailed =>
      'No se pudo eliminar eso.Todavía está en su registro.';

  @override
  String get delete => 'Eliminar';

  @override
  String get keep => 'Conservar';

  @override
  String get keepIt => 'Conservarlo';

  @override
  String get close => 'Cerrar';

  @override
  String get done => 'Listo';

  @override
  String get dismiss => 'Descartar';

  @override
  String get deleted => 'Eliminado.';

  @override
  String get routeNotFoundTitle => 'Ese enlace no funcionó';

  @override
  String get routeNotFoundBody =>
      'Apunta a algún lugar que esta versión de la aplicación no tiene.No hay ningún problema con tus datos.';

  @override
  String get routeNotFoundAction => 'Ve a mi camioneta';

  @override
  String get genericErrorTitle => 'Algo salió mal';

  @override
  String get genericErrorBody =>
      'Esta parte de la aplicación dejó de funcionar.Reiniciar la aplicación generalmente lo soluciona.';

  @override
  String get storeManageUnavailable =>
      'No se pudo abrir la tienda.Administre su suscripción desde la configuración de la cuenta de su dispositivo.';

  @override
  String get mapLayersFailed => 'El mapa se cargó, pero sus paradas no.';

  @override
  String get stopsNearYou => 'Paradas cerca de usted';

  @override
  String get rankedByDetour => 'Clasificadas por desvío, no por distancia.';

  @override
  String get showMap => 'Mostrar mapa';

  @override
  String get showList => 'Mostrar lista';

  @override
  String get downloadThisArea => 'Descargar esta área';

  @override
  String get water => 'Agua';

  @override
  String get grey => 'Gris';

  @override
  String get propane => 'Propano';

  @override
  String get power => 'Energía';

  @override
  String get filterOnRoute => 'En ruta';

  @override
  String get filterFree => 'Gratis';

  @override
  String get filterHideBlocked => 'Ocultar bloqueado';

  @override
  String get downloadAreaTitle => 'Descargar esta área';

  @override
  String get downloadEstimating => 'Calculando lo que le costará.';

  @override
  String downloadSize(String size) {
    return 'Acerca de $size, incluidas las paradas de esta área y elpronóstico.';
  }

  @override
  String get downloadNoPointSource =>
      'Esta compilación no tiene una fuente de parada configurada; solo se guardarán los mosaicos del mapa y el pronóstico.';

  @override
  String get downloadKeepOpen =>
      'Mantenga esta pantalla abierta.Al cancelar se elimina lo que ha bajado hasta el momento.';

  @override
  String get downloadStart => 'Descargar';

  @override
  String get downloadCancel => 'Cancelar descarga';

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
  String get downloadStageTiles => 'Mosaicos del mapa…';

  @override
  String get downloadStagePoints => 'Paradas…';

  @override
  String get downloadStageForecast => 'Pronóstico…';

  @override
  String get downloadStageDone => 'Finalizando…';

  @override
  String downloadDone(String size, int stops) {
    return 'Descargado.$size para $stops paradas: esta área funciona sin señal ahora.';
  }

  @override
  String get downloadFailed =>
      'Esa descarga no terminó.Lo que sea que haya bajado está en la pantalla de almacenamiento y se puede eliminar.';

  @override
  String get downloadsTitle => 'Descargas';

  @override
  String get downloadsEmpty =>
      'Aún no se ha descargado nada.Descargue una región del mapa y funcionará sin señal: mosaicos, paradas y el pronóstico juntos.';

  @override
  String get onThisPhone => 'En este teléfono';

  @override
  String get interrupted => 'Interrupted';

  @override
  String regionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count regiones',
      one: '1 región',
    );
    return '$_temp0';
  }

  @override
  String stopCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count paradas',
      one: '1 parada',
    );
    return '$_temp0';
  }

  @override
  String estimatedSize(String size) {
    return '$size est.';
  }

  @override
  String deleteRegion(String name) {
    return 'Eliminar $name';
  }

  @override
  String deleteRegionTitle(String name) {
    return 'Eliminar $name?';
  }

  @override
  String deleteRegionBody(String size) {
    return 'Libera $size.El mapa y sus paradas dejan de funcionar sin conexión en esta área.';
  }

  @override
  String calibrationWithin(String percent) {
    return 'Las estimaciones de tamaño han estado dentro del $percent% del real.';
  }

  @override
  String calibrationUnder(String percent) {
    return 'Las estimaciones de tamaño han estado desviadas en un $percent% (subestimación).';
  }

  @override
  String calibrationOver(String percent) {
    return 'Las estimaciones de tamaño han estado desviadas en un $percent% (sobreestimación).';
  }

  @override
  String get accountHeading => 'ACCOUNT';

  @override
  String get accountChecking => 'Comprobando tucuenta…';

  @override
  String get accountSignedIn =>
      'Iniciado sesión. Sus registros se sincronizan con sus otros dispositivos.';

  @override
  String get accountNone =>
      'Sin cuenta.Todo funciona y todo permanece en este teléfono.Agregue uno solo si desea un segundo dispositivo o un camino de regreso después de perder este.';

  @override
  String get accountCreate => 'Crear una cuenta';

  @override
  String get accountCreateDetail =>
      'Clave de acceso, Apple, Google o un enlace de correo electrónico.Sin contraseñas.';

  @override
  String get accountCreateUnavailable =>
      'Aún no disponible en esta versión.Todo funciona sin uno: sus datos residen en este teléfono.';

  @override
  String get accountSignOut => 'Cerrar sesión';

  @override
  String get accountSignOutDetail =>
      'Mantiene todos los registros en este teléfono.';

  @override
  String get accountExport => 'Exportar mis datos';

  @override
  String get accountExportDetail =>
      'Cada fila que contiene esta aplicación, como JSON.';

  @override
  String get accountManage => 'Administrar suscripción';

  @override
  String get accountManageDetail =>
      'Abre la tienda.La cancelación se realiza allí, no aquí.';

  @override
  String get accountDelete => 'Eliminar todo';

  @override
  String get accountDeleteDetail =>
      'Cuenta y todos los datos locales.Exportar primero: esto es definitivo.';

  @override
  String get accountSignedInToast => 'Iniciado sesión. No se movió nada.';

  @override
  String get accountOffline =>
      'Sin conexión.Mientras tanto, sus datos están seguros aquí y no se cambió nada.';

  @override
  String get accountFailed => 'Eso no se completó.No se cambió nada.';

  @override
  String get deleteAllTitle => '¿Eliminar todo?';

  @override
  String get deleteAllBody =>
      'Cada registro, el perfil de su camioneta y su cuenta.Esto no se puede deshacer y se necesitan hasta 30 días para terminar de nuestro lado.';

  @override
  String get coldTitle => '¿Cuántos días faltan para que tengas que mudarte?';

  @override
  String get coldBody =>
      'La mayoría de los habitantes de furgonetas lo adivinan.Estás a punto de saberlo.';

  @override
  String get coldCta => 'Configura mi camioneta';

  @override
  String get coldCtaHint => 'Tres preguntas, luego tu número';

  @override
  String get coldFootnote =>
      'Aproximadamente un minuto · sin cuenta, sin tarjeta';

  @override
  String get onboardingContinue => 'Continuar';

  @override
  String get onboardingBack => 'Atrás';

  @override
  String get onboardingReviewEyebrow => 'REVISIÓN';

  @override
  String onboardingStepEyebrow(int step, int total) {
    return 'PASO $step / $total';
  }

  @override
  String get onboardingReviewSpoken => 'Revise sus respuestas';

  @override
  String onboardingStepSpoken(int step, int total) {
    return 'Paso $step de $total';
  }

  @override
  String onboardingAnnouncement(String step, String title) {
    return '$step.$title';
  }

  @override
  String get rigTitle => '¿Qué camioneta?';

  @override
  String get rigSubtitle =>
      'Elija su vehículo base; ya conocemos sus especificaciones.';

  @override
  String get rigSearchLabel => 'Buscar camionetas por marca o modelo';

  @override
  String get rigSearchHint => 'Buscar camionetas';

  @override
  String get rigNoMatches =>
      'No hay camionetas con ese nombre.Ingrese sus especificaciones a mano a continuación: cuatro números de la placa de la puerta y los tratamos como datos de fábrica.';

  @override
  String rigRowSemantic(String name, String sub, int position, int total) {
    return '$name, $sub.$position de $total';
  }

  @override
  String get rigManualFigures => 'tus cifras: compruébalas con tu V5C o título';

  @override
  String get rigFactoryData => 'confirmado a partir de datos de fábrica';

  @override
  String rigPayloadLine(String payload, String gvwr) {
    return '$payload de carga útil · GVWR $gvwr';
  }

  @override
  String get rigContinueHintDisabled => 'Elige una camioneta primero';

  @override
  String get rigContinueHint => 'Va a tus sistemas';

  @override
  String get rigFieldWheelbase => 'distancia entre ejes(mm)';

  @override
  String get rigFieldRoof => 'altura del techo (mm)';

  @override
  String get rigFieldKerb => 'peso en vacío (kg)';

  @override
  String get rigFieldGvwr => 'GVWR (kg)';

  @override
  String get rigManualName => 'Mi camioneta';

  @override
  String get rigManualSub => 'ingresado manualmente';

  @override
  String get rigUseTheseSpecs => 'Utilice estas especificaciones';

  @override
  String get rigSpecsSaved =>
      'Especificaciones guardadas; tratadas como datos de fábrica a partir de ahora.';

  @override
  String rigErrorMissing(String field) {
    return 'Ingrese un $field.';
  }

  @override
  String rigErrorRange(String field, int min, int max, String unit) {
    return '$field debe estar entre $min y $max$unit.';
  }

  @override
  String get rigErrorPayload =>
      'GVWR debe ser mayor que el peso en vacío; de lo contrario, la carga útil es cero o negativa.';

  @override
  String get rigFieldNameWheelbase => 'distancia entre ejes';

  @override
  String get rigFieldNameRoof => 'altura del techo';

  @override
  String get rigFieldNameKerb => 'peso en vacío';

  @override
  String get rigFieldNameGvwr => 'GVWR';

  @override
  String get systemsTitle => 'Sus sistemas';

  @override
  String systemsSubtitle(String rig) {
    return 'Los valores predeterminados son típicos para una construcción $rig.Ajusta al tuyo.';
  }

  @override
  String get systemsContinueHint => 'Va a quién está a bordo';

  @override
  String systemsUnitsLabel(String units) {
    return '$units unidades';
  }

  @override
  String get systemsWeightTitle => 'Peso, todo lleno';

  @override
  String systemsWeightValue(String total, String limit) {
    return '$total de $limit';
  }

  @override
  String get systemsWeightNote =>
      'Estimado a partir de tus cifras más una conversión típica.Aquí nada te impide construirlo.';

  @override
  String get systemsFreshWater => 'Agua dulce';

  @override
  String get systemsFreshWaterSemantic => 'Capacidad de agua dulce';

  @override
  String get systemsGreyTank => 'Tanque gris';

  @override
  String get systemsGreyTankSemantic => 'Capacidad del tanque gris';

  @override
  String get systemsGreyCassette => 'Cassette';

  @override
  String get systemsGreyBlack => 'Tanque negro';

  @override
  String get systemsGreyNone => 'Ninguno';

  @override
  String get systemsBattery => 'Batería de ocio';

  @override
  String get systemsBatterySemantic => 'Capacidad de la batería de ocio';

  @override
  String systemsBatteryAh(String ah) {
    return '$ah Ah';
  }

  @override
  String systemsBatteryAmpHours(String ah) {
    return '$ah amperioshoras';
  }

  @override
  String get systemsChemLifepo4 => 'LiFePO₄';

  @override
  String get systemsChemAgm => 'AGM';

  @override
  String get systemsChemLead => 'Plomo-ácido';

  @override
  String systemsChemNoteLifepo4(String usable) {
    return 'LiFePO₄ te da ~90% de eso - $usable Ah utilizable.';
  }

  @override
  String systemsChemNoteAgm(String usable) {
    return 'AGM te da ~50% de eso - $usable Ah utilizable.';
  }

  @override
  String get systemsChemNoteLead =>
      'Lead-acid te da~50% y odia los ciclos profundos.';

  @override
  String get systemsSolar => 'Panel solar';

  @override
  String get systemsSolarSemantic => 'Tamaño del panel solar';

  @override
  String systemsSolarW(String watts) {
    return '$watts W';
  }

  @override
  String systemsSolarWatts(String watts) {
    return '$watts vatios';
  }

  @override
  String systemsBottleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count botellas',
      one: '1 botella',
    );
    return '$_temp0';
  }

  @override
  String get systemsHeaterLabel => 'Combustible para calentador';

  @override
  String get systemsHeaterDiesel => 'Diesel';

  @override
  String get systemsHeaterPropane => 'Propano';

  @override
  String get systemsHeaterNote =>
      'Un calentador diesel todavía consume energía para su ventilador, pero nunca toca sus botellas.';

  @override
  String get widgetPromptEyebrow => 'SU NÚMERO, FUERA DELAPLICACIÓN';

  @override
  String get widgetPromptTitle => 'Ponlo en tu pantalla de inicio.';

  @override
  String get widgetPromptIos =>
      'Mantén presionada tu pantalla de inicio, toca Editar, luego Agregar widget y busca Vantera.';

  @override
  String get widgetPromptAndroid =>
      'Mantén presionada tu pantalla de inicio, toca Widgets, luego busca Vantera.';

  @override
  String get widgetPromptDismiss => 'Entendido';

  @override
  String get payoffEyebrow => 'TUS NIVELES REALES';

  @override
  String payoffChange(String from, String to) {
    return '$from →$to';
  }

  @override
  String get payoffBody =>
      'Ese es el plan de hoy en los niveles que acaba de iniciar sesión, en lugar de con los tanques llenos.El resto todavía se supone completo hasta que los registres.';

  @override
  String get heroDeltaYesterday => 'DESDE AYER';

  @override
  String heroDeltaDaysAgo(int days) {
    return 'DESDE $days DÍAS HACE';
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
    return '$resource es lo que lo decide hoy.';
  }

  @override
  String get heroDeltaHint => 'Abre tu siete díasplan';

  @override
  String get crewTitle => '¿Quién está a bordo?';

  @override
  String get crewSubtitle => 'Escala de agua y energía con personas.';

  @override
  String get crewSolo => 'Solo yo';

  @override
  String get crewDuo => 'Dos de nosotros';

  @override
  String get crewKids => 'Dos + niños';

  @override
  String get crewDog => '+ perro';

  @override
  String get crewDogLabel => 'Viajar con un perro';

  @override
  String get crewContinueHint => 'Vaya a sus respuestas, para verificar';

  @override
  String get summaryTitle => 'Compruebe esto.';

  @override
  String get summarySubtitle =>
      'Toque cualquier cosa para cambiarlo.El número es tan bueno como este.';

  @override
  String get summaryVan => 'Van';

  @override
  String get summaryNotChosen => 'No elegido';

  @override
  String summaryGreyValue(String size, String type) {
    return '$size · $type';
  }

  @override
  String get summaryBattery => 'Batería';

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
  String get summaryCrew => 'Equipo';

  @override
  String get summaryWeightNote =>
      'El peso no cambia tus días fuera de la red, cambia si eres legal.';

  @override
  String summaryRowSemantic(String label, String value) {
    return '$label: $value';
  }

  @override
  String summaryRowSemanticDetail(String label, String value, String detail) {
    return '$label: $value, $detail';
  }

  @override
  String get summaryEdit => 'Editar';

  @override
  String get summaryGuessEyebrow => 'ANTES DE DECIRTE';

  @override
  String get summaryGuessQuestion => '¿Cuántos días crees que durarías?';

  @override
  String get summaryGuessNote =>
      'No hay respuesta incorrecta; solo queremos tu instinto primero.';

  @override
  String get summaryGuessTwoDays => '2 días';

  @override
  String get summaryGuessFourDays => '4 días';

  @override
  String get summaryGuessWeek => 'una semana';

  @override
  String get summaryGuessWeekOrMore => 'una semana o más';

  @override
  String get summaryGuessWeekLabel => 'Asemana';

  @override
  String get summaryGuessLongerLabel => 'Más larga';

  @override
  String get summaryCtaDisabled => 'Elija una suposición arriba';

  @override
  String get summaryCta => 'Muéstreme el número';

  @override
  String get summaryCompleteFailed => 'Eso no se guardó.Inténtalo de nuevo.';

  @override
  String get locationBackTooltip => 'Volver a tu número';

  @override
  String get locationPrivacy =>
      'No se ha subido nada.Tu posición nunca sale del teléfono.';

  @override
  String get locationOpenDeviceSettings =>
      'Abrir configuración del dispositivo';

  @override
  String get locationOpenAppSettings => 'Abrir configuración de la aplicación';

  @override
  String get locationFinding => 'Encontrarte…';

  @override
  String get locationAllow => 'Permitir ubicación';

  @override
  String get locationTryAgain => 'Inténtalo de nuevo';

  @override
  String get locationNotNow => 'Ahora no';

  @override
  String get locationContinueWithout => 'Continuar sin él';

  @override
  String get locationAskTitle =>
      'Necesitamos su ubicación para una cosa: la luz solar.';

  @override
  String get locationAskBody =>
      'El rendimiento solar cambia enormemente según la latitud y la estación.Sin él, estaríamos adivinando tu potencia.';

  @override
  String get locationGrantedTitle => 'Entendido.';

  @override
  String get locationGrantedBody =>
      'Tus cifras solares ahora usan el sol donde realmente estás.';

  @override
  String get locationApproximateDetail =>
      'Tu teléfono nos dio una posición aproximada, que es todo lo que necesita un modelo solar: la latitud a los pocos kilómetros más cercanos es mucho mejor que el pronóstico en sí.';

  @override
  String get locationDeniedTitle => 'No hay problema, todo sigue funcionando.';

  @override
  String get locationDeniedBody =>
      'La energía solar vuelve a un valor típicodía de temporada media, que es más o menos correcto la mayor parte del año y conservador en invierno.';

  @override
  String get locationDeniedDetail =>
      'Puedes activar la ubicación más tarde desde la configuración, y el número se agudizará en el momento en que lo hagas.';

  @override
  String get locationBlockedTitle =>
      'La ubicación está bloqueada para esta aplicación.';

  @override
  String get locationBlockedBody =>
      'Tu teléfono no volverá a mostrar el cuadro de diálogo de permiso; debe cambiarse en Configuración.';

  @override
  String get locationBlockedDetail =>
      'Continúa sin él si lo prefieres.La energía solar vuelve a ser un día típico de temporada media y todo lo demás no se ve afectado.';

  @override
  String get locationServiceOffTitle =>
      'Los servicios de ubicación están desactivados.';

  @override
  String get locationServiceOffBody =>
      'Ese es un cambio en todo el dispositivo, no un permiso de la aplicación; ninguna aplicación puede ver dónde estás hasta que vuelva a estar activada.';

  @override
  String get locationServiceOffDetail =>
      'Continúa sin él si lo prefieres.La energía solar vuelve a caer a un día típico de temporada media.';

  @override
  String get locationNoFixTitle => 'No se pudo obtener una solución.';

  @override
  String get locationNoFixBody =>
      'El permiso está concedido, pero su teléfono no tiene posición en este momento, generalmente en interiores, bajo tierra o con un arranque en frío.';

  @override
  String get locationNoFixDetail =>
      'Inténtelo de nuevo o continúe: lo recogeremos la próxima vez que abra la aplicación en algún lugar con vista al cielo.';

  @override
  String get keepMyNumberLive => 'Iniciar mi prueba gratuita';

  @override
  String get explainTitle => 'La aritmética';

  @override
  String get explainSubtitle =>
      'Mostramos nuestro trabajo.Lo comprobarías de todos modos.';

  @override
  String get explainEstimates =>
      'Estas son estimaciones de tu configuración.Registre sus llenados y esto se volverá específico para usted: seis de cada diez camionetas están dentro del 8 % al quinto llenado y cinco de cada seis después de seis semanas.';

  @override
  String get explainWhyThisOne => 'POR QUÉ ESTA';

  @override
  String explainBinding(String binding) {
    return 'Cada una de ellas divide una capacidad por una tarifa.$binding da la respuesta más pequeña, por lo que es su límite.';
  }

  @override
  String explainCloseCall(String names) {
    return 'Cada uno de estos divide una capacidad por una tasa.$names aterrizan dentro del margen uno del otro, por lo que no pretendemos saber cuál golpea primero.El registro de algunos rellenos los separa.';
  }

  @override
  String explainHeadroom(String resource, String duration, String days) {
    return 'El siguiente es $resource en $duration - $days días de espacio libre que no estás utilizando.';
  }

  @override
  String explainListAnd(String items, String last) {
    return '$items y $last';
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
    return 'entre $low y $high';
  }

  @override
  String get revealYourAutonomy => 'PUEDES QUEDARTE FUERA';

  @override
  String revealYouSaid(String guess) {
    return 'DIJISTE $guess';
  }

  @override
  String revealHeroSemantic(String duration) {
    return 'Puedes quedarte afuera $duration';
  }

  @override
  String revealGapMore(String delta) {
    return 'Eso es $delta más de lo que pensabas.';
  }

  @override
  String revealGapLess(String delta) {
    return 'Eso es$delta menos de lo que pensabas.';
  }

  @override
  String revealGapAtLeastMore(String delta) {
    return 'Eso es al menos $delta más de lo que pensabas.';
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
    return 'Eso es al menos $delta menos de lo que pensabas.';
  }

  @override
  String horizonUntil(String weekday) {
    return 'Estás bien hasta el $weekday.';
  }

  @override
  String get horizonTodayMorning => 'Te quedas seco esta mañana.';

  @override
  String get horizonTodayAfternoon => 'Te quedas seco esta tarde.';

  @override
  String get horizonTodayEvening => 'Te quedarás seco esta noche.';

  @override
  String get horizonTodayNight => 'Te quedarás seco esta noche.';

  @override
  String get horizonTomorrowMorning => 'Te quedarás seco mañana por la mañana.';

  @override
  String get horizonTomorrowAfternoon =>
      'Te quedarás seco mañana por la tarde.';

  @override
  String get horizonTomorrowEvening => 'Te quedarás seco mañana por la noche.';

  @override
  String get horizonTomorrowNight => 'Te quedarás seco mañana por la noche.';

  @override
  String get horizonBeyond =>
      'Más de una semana de descanso.Lo reduciremos a medida que llegue el pronóstico.';

  @override
  String get revealSharpenSolar => 'Afila mi solar';

  @override
  String get revealSkip => 'Pasar al resultado';

  @override
  String get revealWhatWouldFixIt => '¿Qué me daría más tiempo?';

  @override
  String get revealWhatWouldFixItHint =>
      'Mueve tu construcción y observa cómo sigue el número';

  @override
  String get tuneTitle => '¿Qué te daría más tiempo?';

  @override
  String get tuneSubtitle => 'Mueve cualquier cosa.El número sigue.';

  @override
  String get tuneDisclaimer =>
      'Nada aquí cambia tu estructura: es la misma operación aritmética que podrías tener contra una camioneta.';

  @override
  String get tuneHowWeGotThis => 'Cómo conseguimos esto';

  @override
  String get tuneFreshWater => 'Agua dulce';

  @override
  String get tuneGreyWater => 'Aguas grises';

  @override
  String get tuneGreyTank => 'Tanque gris';

  @override
  String get tunePropaneBottles => 'Botellas de propano';

  @override
  String get tuneSolar => 'Solar';

  @override
  String get tuneBattery => 'Batería';

  @override
  String tuneWatts(String value) {
    return '$value W';
  }

  @override
  String tuneAmpHours(String value) {
    return '$value Ah';
  }

  @override
  String get confirmedTitle => 'Estás dentro. La prueba ha comenzado.';

  @override
  String get confirmedTrialEndsPrefix => 'Tu prueba finaliza el';

  @override
  String get confirmedRemindSuffix =>
      '.Cancele en cualquier momento en la configuración de suscripción de su tienda.';

  @override
  String get confirmedLogFirstPrefix =>
      'Primero debe hacer una cosa: registre su nivel de agua actual.Eso es lo que convierte nuestra estimación en';

  @override
  String get confirmedYour => 'tu';

  @override
  String get confirmedNumberSuffix => 'número.';

  @override
  String get confirmedLogMyLevels => 'Registra mis niveles';

  @override
  String get confirmedLater => 'Lo haré más tarde';

  @override
  String get logActionFillWater => 'Agua dulce llena';

  @override
  String get logActionDumpGrey => 'Gris vertido';

  @override
  String get logActionFillPropane => 'Propano recargado';

  @override
  String get logActionShorePower => 'Energía en tierra';

  @override
  String get logConfirmFillWater => 'Agua dulceregistrado.';

  @override
  String get logConfirmDumpGrey => 'Volcado gris registrado.';

  @override
  String get logConfirmFillPropane => 'Propano registrado.';

  @override
  String get logConfirmShorePower => 'Energía costera registrada.';

  @override
  String get logFullHintWater => 'lleno hasta el tope';

  @override
  String get logFullHintGrey => 'vaciado completamente';

  @override
  String get logFullHintPropane => 'botellas llenas';

  @override
  String get logFullHintPower => 'batería nuevamente llena';

  @override
  String get logModeFilledUp => 'Lleno';

  @override
  String get logModeEmptied => 'Vaciado';

  @override
  String get logModeAdded => 'Agregado';

  @override
  String get logModeDumped => 'Desechado';

  @override
  String get logModeTankReads => 'Lecturas del tanque';

  @override
  String get logIt => 'Registroit';

  @override
  String get logStepLess => 'Menos';

  @override
  String get logStepMore => 'Más';

  @override
  String get logExactTitle => 'Cantidad exacta';

  @override
  String get logExactHint => 'Ingrese una cantidad exacta';

  @override
  String logExactRange(String min, String max) {
    return 'Ingrese un número entre $min y $max';
  }

  @override
  String logLevelSemantic(String action) {
    return '$action nivel';
  }

  @override
  String logPercentSemantic(int percent) {
    return '$percent por ciento';
  }

  @override
  String logAmountSemantic(String action, String amount) {
    return '$action,$amount';
  }

  @override
  String get modelShiftEyebrow => 'MODELO MADURADO';

  @override
  String modelShiftLead(String noun) {
    return 'Su $noun real es';
  }

  @override
  String modelShiftRate(String rate) {
    return '$rate/día';
  }

  @override
  String modelShiftMiddle(String prior) {
    return ', no el $prior que asumimos.Su número';
  }

  @override
  String modelShiftGain(String days, String direction) {
    return 'acaba de recibir $days días $direction';
  }

  @override
  String get modelShiftLonger => 'más largos';

  @override
  String get modelShiftShorter => 'más cortos';

  @override
  String get modelShiftBody =>
      'Tenemos suficientes datos.Cambiando de estimaciones a su consumo real.';

  @override
  String get modelShiftNounWater => 'uso de agua';

  @override
  String get modelShiftNounGrey => 'producción de aguas grises';

  @override
  String get modelShiftNounPower => 'consumo de energía';

  @override
  String get modelShiftNounPropane => 'uso de propano';

  @override
  String get analyticsTitle => 'Ayuda a mejorar la aplicación';

  @override
  String get analyticsBody =>
      'Desactivado de forma predeterminada.Al encenderlo, se envían las pantallas a las que llegó y aproximadamente hasta dónde lo lleva su configuración, en bandas en lugar de cifras exactas.Nunca tu posición, nunca tus registros, nunca nada que te identifique a ti o a tu furgoneta.Puedes volver a desactivarlo en cualquier momento.';

  @override
  String get buildTitle => 'Tu compilación';

  @override
  String get buildSubtitle => 'Mueve cualquier cosa.El número siguiente.';

  @override
  String get buildFreshWater => 'Agua dulce';

  @override
  String get buildGreyWater => 'Aguas grises';

  @override
  String get buildBattery => 'Batería';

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
  String get buildCrew => 'Equipo';

  @override
  String get buildCrewSolo => 'Solo';

  @override
  String get buildCrewTwo => 'Dos';

  @override
  String get buildCrewTwoKids => 'Dos + niños';

  @override
  String get buildSave => 'Guardar en mi compilación';

  @override
  String get buildSaved => 'Build saved.';

  @override
  String get buildSaveFailed =>
      'Couldn\'t save your build. Your changes are still here.';

  @override
  String get buildDiscard => 'Descartar';

  @override
  String get buildDiscardTitle => 'Discard changes?';

  @override
  String get buildDiscardBody =>
      'Your edited setup hasn\'t been saved. Discard it and go back to your saved build?';

  @override
  String get buildShare => 'Compartir mi configuración';

  @override
  String get shareEmpty =>
      'Calculando cuánto dura mi camioneta fuera de la red.';

  @override
  String shareFresh(String amount) {
    return '$amount fresco';
  }

  @override
  String shareGrey(String amount) {
    return '${amount}gris';
  }

  @override
  String shareSolar(String watts) {
    return '$watts W solar';
  }

  @override
  String get buildOfflineMaps => 'Mapas y almacenamiento fuera de línea';

  @override
  String get buildSubscription => 'Suscripción';

  @override
  String get buildDiagnostics => 'Diagnóstico';

  @override
  String get notifyHeading => 'NOTIFICACIONES';

  @override
  String get notifyVanLabel => 'Tu camioneta';

  @override
  String get notifyVanDetail =>
      'Tanques, energía y pronóstico: solo cuando algo está a punto de cambiar, lo que puedes hacer.Funcionó en este teléfono, por lo que llegan sin señal.';

  @override
  String get notifySilent => 'Apagado.No le notificaremos nada.';

  @override
  String notifyQuietHours(String from, String until, int cap) {
    return 'Nunca se envía nada entre $from:00 y $until:00, y nunca más de $cap en una semana.Apaga ambos y no diremos nada en absoluto.';
  }

  @override
  String get notifyOngoingLabel => 'Mantén el número en la sombra';

  @override
  String get notifyOngoingDetail =>
      'Una notificación silenciosa y permanente que muestra cuánto tiempo te queda.Nunca emite ningún sonido y nunca cuenta para el límite semanal.';

  @override
  String get notifyObserveLabel => 'Deje que la aplicación sepa dónde estoy';

  @override
  String get notifyObserveDetail =>
      'Una posición fija cada vez que abre la aplicación, que se utiliza para calcular qué días condujo.No se envía nada a ninguna parte.';

  @override
  String get notifyOffWhat =>
      'Las notificaciones están desactivadas para Vantera.';

  @override
  String get notifyOffKnown =>
      'No llegará nada hasta que las vuelvas a activar; todo lo demás en la aplicación no se ve afectado.';

  @override
  String get notifyOpenSettings => 'Abrir configuración de notificaciones';

  @override
  String get whatIfWouldBe => 'SERÍA';

  @override
  String whatIfNoChange(String resource) {
    return 'No lo mueve; $resource todavía se agota primero.';
  }

  @override
  String whatIfLimit(String resource, String days) {
    return '${resource}es el límite · $days';
  }

  @override
  String get factCost => 'Costo';

  @override
  String get factAccess => 'Acceso';

  @override
  String get factFitting => 'Montaje';

  @override
  String get factWaterPressure => 'Presión de agua';

  @override
  String get factOperator => 'Operador';

  @override
  String get factHeightBarrier => 'Barrera de altura';

  @override
  String get factNotKnown => 'No conocido';

  @override
  String get disagreementTitle => 'Informes en desacuerdo';

  @override
  String disagreementCount(int count, String verdict) {
    return '$count ×$verdict';
  }

  @override
  String disagreementBodyNoConsensus(String counts) {
    return '$counts.Aquí no hay nada resuelto.';
  }

  @override
  String disagreementBody(String counts, String verdict) {
    return '$counts.Aquí no hay nada resuelto: el informe más reciente decía $verdict.';
  }

  @override
  String get verdictWorking => 'working';

  @override
  String get verdictBlocked => 'bloqueado';

  @override
  String get verdictClosed => 'cerrado definitivamente';

  @override
  String get verdictPriceChanged => 'precio cambiado';

  @override
  String get verdictBarrierWrong => 'altura de barrera incorrecta';

  @override
  String get verdictMoved => 'movido';

  @override
  String get verdictBroken => 'roto';

  @override
  String get reportSheetTitle => '¿Qué pasa?';

  @override
  String get reportSheetNoteHint => '¿Algo más?(opcional)';

  @override
  String get reportSheetTakePhoto => 'Tomar una foto';

  @override
  String get reportSheetChoosePhoto => 'Elegir de la biblioteca';

  @override
  String get photoDeniedTitle => 'El acceso está desactivado';

  @override
  String get photoDeniedBody =>
      'Vantera necesita acceso para adjuntar una foto a su informe.Puedes activarlo en la configuración de tu teléfono para esta aplicación; las fotos aún permanecen en este teléfono.';

  @override
  String get reportSheetPhotoAttached => 'Foto adjunta · eliminar';

  @override
  String get reportSheetSubmit => 'Enviar informe';

  @override
  String reportSheetPhotoRejected(String reason) {
    return 'Foto no utilizable: $reason';
  }

  @override
  String get reportSheetThanks => 'Reportado: gracias';

  @override
  String get reportSheetRateLimited =>
      'Son muchos informes.Vuelve a intentarlo en breve.';

  @override
  String get detailOwnPhotoNote =>
      'Tu foto.Almacenado en este teléfono, no compartido.';

  @override
  String get detailPhotoMissing =>
      'Your photo for this stop is no longer on this phone. Take a new one below to attach it again.';

  @override
  String get directions => 'Direcciones';

  @override
  String get details => 'Detalles';

  @override
  String get detailConfirm => 'Confirmar';

  @override
  String get detailConfirmed => 'Confirmado';

  @override
  String get detailReportProblem => 'Reportar un problema';

  @override
  String get detailConfirmThanks => 'Confirmado - gracias';

  @override
  String get detailConfirmFailed => 'Eso no se guardó.Inténtelo de nuevo.';

  @override
  String get detailLoadFailedTitle => 'No se pudo cargar esta parada';

  @override
  String get detailLoadFailedBody =>
      'La lectura falló; es posible que la parada aún esté en este teléfono.Vuelve e inténtalo de nuevo.';

  @override
  String get detailConfirmRateLimited =>
      'Son muchas confirmaciones.Inténtelo de nuevo en breve.';

  @override
  String noMapsApp(String coordinate) {
    return 'No hay aplicación de mapas — $coordinate';
  }

  @override
  String noMapsAppCopied(String coordinate) {
    return 'No hay aplicación de mapas — $coordinate copiado';
  }

  @override
  String get detailAttribution =>
      'Datos © Colaboradores de OpenStreetMap, ODbL.Los informes de la comunidad provienen de personas que estuvieron aquí.';

  @override
  String get detailMissingTitle => 'Parada no descargada';

  @override
  String get detailMissingBody =>
      'Esta parada no se encuentra en ninguna región en este teléfono.Descargue la región en la que se encuentra y estará aquí, sin señal.';

  @override
  String get nearestWater => 'Agua dulce más cercana';

  @override
  String get nearestGrey => 'Vertedero gris más cercano';

  @override
  String get nearestPropane => 'Propano más cercano';

  @override
  String get nearestHookup => 'Conexión más cercana';

  @override
  String get nearestNoLocation =>
      'Agregue su ubicación para ver paradas cerca de usted';

  @override
  String get nearestNoStops =>
      'Aún no hay paradas almacenadas en caché para esta área';

  @override
  String nearestBest(String name, int minutes) {
    return '$name ·$minutes min desvío';
  }

  @override
  String get listEmptyNoLocationTitle => 'Aún no hay ubicación';

  @override
  String get listEmptyNoLocationBody =>
      'Las paradas se clasifican según lo lejos que lo alejan de su ruta, por lo que es necesario saber dónde se encuentra.';

  @override
  String get listEmptyNoTilesTitle => 'No hay mapa en esta compilación';

  @override
  String get listEmptyNoTilesBody =>
      'Esta compilación no tiene una fuente de mosaico configurada, por lo que las paradas se pueden enumerar pero no dibujar.El ranking sigue funcionando.';

  @override
  String get listEmptyNoDataTitle => 'No se ha descargado nada aquí';

  @override
  String get listEmptyNoDataBody => 'No stops saved for this area yet.';

  @override
  String listSemanticDetour(int minutes) {
    return '$minutes desvío de minutos';
  }

  @override
  String get listSemanticEstimated => 'estimado';

  @override
  String listSemanticKilometres(int km) {
    return '$km kilómetros de distancia';
  }

  @override
  String listSemanticDistance(String distance) {
    return '$distance de distancia';
  }

  @override
  String get listSemanticBlocked => 'reportado bloqueado';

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
    return 'Reportado bloqueado $ago';
  }

  @override
  String freshnessVans(int count, String ago) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Confirmado por $count furgonetas · último $ago',
      one: 'Confirmado por 1 furgoneta · $ago',
    );
    return '$_temp0';
  }

  @override
  String freshnessConfirmed(String ago) {
    return 'Último confirmado$ago';
  }

  @override
  String agoMonths(int count) {
    return '$count hace meses';
  }

  @override
  String agoWeeks(int count) {
    return '$count hace semanas';
  }

  @override
  String agoDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count días',
      one: '1 día hace',
    );
    return '$_temp0';
  }

  @override
  String agoHours(int count) {
    return '$count hace h';
  }

  @override
  String get agoJustNow => 'justo ahora';

  @override
  String cardDetour(int minutes) {
    return '$minutes desvío mínimo';
  }

  @override
  String cardDetourEstimated(int minutes) {
    return '~$minutes desvío mínimo, estimado';
  }

  @override
  String get chipPotableWater => 'Agua potable';

  @override
  String get chipBlack => 'Negro';

  @override
  String get chipLpg => 'GLP';

  @override
  String get chipShorePower => 'Toma de tierra';

  @override
  String chipHeightLimit(String height) {
    return '${height}límite';
  }

  @override
  String get chipHeightUnknown => 'Altura desconocida';

  @override
  String get back => 'Volver';

  @override
  String get forecastTitle => 'Próximos 7 días';

  @override
  String get forecastPlanEyebrow => 'EL PLAN';

  @override
  String get forecastEmpty =>
      'Aún no se puede trazar ningún plan; registre uno o dos niveles y regrese.';

  @override
  String get forecastRefreshFailed =>
      'Couldn\'t refresh the forecast. Showing the last saved plan.';

  @override
  String get forecastLive => 'Pronóstico en vivo.';

  @override
  String forecastLiveKnown(String age) {
    return 'Actualizado $age.';
  }

  @override
  String get forecastCached => 'En cachépronóstico.';

  @override
  String forecastCachedKnown(String age) {
    return 'Última actualización $age — sin conexión desde.';
  }

  @override
  String get forecastClimatology => 'Sin pronóstico para parte de esta semana.';

  @override
  String get forecastClimatologyKnown =>
      'Usando el promedio estacional del lugar donde se encuentra.';

  @override
  String get today => 'Hoy';

  @override
  String get tomorrow => 'Mañana';

  @override
  String forecastDaySemantic(
    String when,
    String limitedBy,
    String remaining,
    String weather,
  ) {
    return '$when, limitado por $limitedBy, $remaining izquierda, $weather';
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
  String get weatherTypicalSun => 'sol típico';

  @override
  String weatherSunHours(String value) {
    return '${value}sol-h';
  }

  @override
  String weatherCelsius(String value) {
    return '$value °C';
  }

  @override
  String get rungForecast => 'pronóstico';

  @override
  String get rungCached => 'en caché';

  @override
  String get rungSeasonal => 'estacional';

  @override
  String get rungNoData => 'sin datos';

  @override
  String get spokenFreshWater => 'agua dulce';

  @override
  String get spokenGreyWater => 'aguas grises';

  @override
  String get spokenPower => 'potencia';

  @override
  String get spokenPropane => 'propano';

  @override
  String get spokenBattery => 'ella batería';

  @override
  String whyRunsOutFirst(String resource) {
    return '$resource se agota primero en este día.';
  }

  @override
  String whyRange(String low, String high, String basis) {
    return 'Entre $low y $high a este ritmo — $basis.';
  }

  @override
  String get whyBasisToday => 'el clima de hoy es el más conocido';

  @override
  String whyBasisDay(int day) {
    return 'día $day del pronóstico';
  }

  @override
  String caveatAssumingFull(String resources) {
    return 'Suponiendo que los tanques estén llenos; no se ha registrado nada para $resources todavía.Registre un nivel y este plan se convertirá en una medición en lugar de una suposición.';
  }

  @override
  String caveatList(String items, String last) {
    return '$items y $last';
  }

  @override
  String get diagnosticsTitle => 'Diagnóstico';

  @override
  String get clockSkewWhat => 'El reloj de su teléfono se ha movido.';

  @override
  String clockSkewKnown(String duration) {
    return 'Algunos de sus registros tienen fecha $duration en el futuro, por lo que las horas en la aplicación pueden estar incorrectas hasta que se ponga al día.Sus niveles y totales no se ven afectados.';
  }

  @override
  String durationDays(int count) {
    return '$count días';
  }

  @override
  String durationHours(int count) {
    return '$count horas';
  }

  @override
  String get diagnosticsRecentErrors => 'ERRORES RECIENTES';

  @override
  String get diagnosticsNoErrors => 'No ha salido nada mal en esta sesión.';

  @override
  String get diagnosticsBreadcrumbs => 'BREADCRUMBS';

  @override
  String get diagnosticsNoBreadcrumbs => 'No se ha registrado nada todavía.';

  @override
  String get diagnosticsExport => 'Soporte de exportaciónpaquete';

  @override
  String get diagnosticsExportHint =>
      'Abre la hoja compartida con un archivo de informe.No contiene datos de ubicación.';

  @override
  String get diagnosticsExportNoDb =>
      'No hay nada que exportar: la base de datos no se pudo abrir en este lanzamiento.';

  @override
  String get diagnosticsExportFailed =>
      'No se pudo crear el paquete.Inténtelo de nuevo.';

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
      'El paquete enumera recuentos, versiones y mensajes de error.Nunca contiene sus posiciones, el contenido de su registro o su correo electrónico.';

  @override
  String get recent => 'RECENT';

  @override
  String get last14Days => 'ÚLTIMOS 14 DÍAS';

  @override
  String get yourLog => 'Su registro';

  @override
  String get worksOffline => 'funciona sin conexión · se sincroniza más tarde';

  @override
  String get opensAmountEntry => 'Abre la entrada de cantidad';

  @override
  String get filterAll => 'Todos';

  @override
  String get filterFresh => 'Fresco';

  @override
  String get logEmptyFilteredTitle => 'No hay nada aquí todavía';

  @override
  String get logEmptyTitle => 'Sin entradas todavía';

  @override
  String get logEmptyFilteredBody =>
      'No se ha registrado nada para este recurso.Otros recursos pueden tener entradas.';

  @override
  String get logEmptyBody =>
      'Su número es una estimación desde su configuración hasta que registra un llenado o un volcado.El primero es el que más enseña el modelo.';

  @override
  String get logLoadFailedWhat => 'No se pudo cargar su registro.';

  @override
  String get logLoadFailedKnown =>
      'Sus entradas aún están guardadas en este teléfono; reinicie la aplicación para intentarlo nuevamente.';

  @override
  String logReads(String amount) {
    return 'lee $amount';
  }

  @override
  String get logWaitingToSync => 'esperando sincronización';

  @override
  String get logRowFresh => 'Agua dulce';

  @override
  String get logRowGrey => 'Grisagua';

  @override
  String get logRowPropane => 'Propano';

  @override
  String get logRowPower => 'Energía';

  @override
  String get undoFailed => 'No se pudo restaurar esa entrada.';

  @override
  String get recentUnavailable =>
      'No se pudieron cargar las entradas recientes.Todavía están guardados en este teléfono.';

  @override
  String get resourceNoEntries => 'Aún no hay entradas para este recurso.';

  @override
  String get resourceMissingTitle => 'No instalado';

  @override
  String resourceMissingBody(Object resource) {
    return 'No hay ningún sistema $resource configurado para esta camioneta, por lo que no hay nada aquí para medir.';
  }

  @override
  String percentAccurate(int percent) {
    return '$percent% de precisión';
  }

  @override
  String modelAccurateSemantic(int percent) {
    return 'modelo $percent por ciento de precisión';
  }

  @override
  String vsEstimate(String delta) {
    return '$delta% vs. est.';
  }

  @override
  String get chartCaptionMeasured =>
      'Las barras son lo que usaste.La línea discontinua es lo que estimamos.';

  @override
  String get chartCaptionEstimated =>
      'No hay nada registrado en esta ventana todavía; la línea discontinua es nuestra estimación para su configuración.';

  @override
  String get confidenceEstimated => 'estimado a partir de su configuración';

  @override
  String get confidenceLearning => 'aprendiendo de sus registros';

  @override
  String get confidenceMeasured => 'medido a partir de suregistros';

  @override
  String get unitSpokenLitres => 'litros';

  @override
  String get unitSpokenGallons => 'galones';

  @override
  String get unitSpokenKilograms => 'kilogramos';

  @override
  String get unitSpokenPounds => 'libras';

  @override
  String get unitSpokenWattHours => 'vatios-hora';

  @override
  String get breakdownShowers => 'duchas';

  @override
  String get breakdownDishes => 'platos';

  @override
  String get breakdownDrinkingCooking => 'beber +cocina';

  @override
  String get breakdownHygiene => 'higiene';

  @override
  String get breakdownDog => 'perro';

  @override
  String get breakdownShowerDishesHygiene => 'ducha + vajilla + higiene';

  @override
  String get breakdownCaptured => 'capturado';

  @override
  String get breakdownGenerated => 'generado';

  @override
  String get breakdownLoad => 'carga';

  @override
  String get breakdownSolar => 'solar';

  @override
  String get breakdownAlternator => 'alternador';

  @override
  String get breakdownFridge => 'refrigerador';

  @override
  String get breakdownDevices => 'dispositivos';

  @override
  String get breakdownWaterPump => 'bomba de agua';

  @override
  String get breakdownHeaterFan => 'ventilador de calefacción';

  @override
  String get breakdownInverterIdle => 'inversoridle';

  @override
  String get breakdownParasitic => 'parasitic';

  @override
  String get breakdownCooking => 'cooking';

  @override
  String get breakdownHeating => 'heating';

  @override
  String get downloadsLoadFailedWhat =>
      'Sus descargas no pudieron aparecer en la lista.';

  @override
  String get downloadsLoadFailedKnown =>
      'Los mapas en sí todavía están en este teléfono.';

  @override
  String get deleteRegionFailed =>
      'No se pudo eliminar esa descarga.Todavía está en este teléfono.';

  @override
  String get nearestUnavailable =>
      'No se pudieron verificar las paradas cercanas';

  @override
  String get stopsLoadFailed =>
      'No se pudieron cargar las paradas.Sus descargas aún están en este teléfono.';

  @override
  String get reportSheetFailed =>
      'No se pudo enviar el informe.Tu nota y tu foto todavía están aquí. Inténtalo de nuevo.';

  @override
  String get reportSheetPhotoFailed => 'No se pudo adjuntar la foto.';

  @override
  String get verdictOther => 'un cambio';

  @override
  String get photoConsent =>
      'Las fotos se almacenan en este teléfono únicamente.La información de ubicación y cámara se elimina antes de guardar la foto y no se carga ni se muestra nada a nadie más.';

  @override
  String get dwellPromptArrived =>
      'Instalado. Una revisión rápida del tanque ahora hace que los próximos días sean más precisos.';

  @override
  String get dwellPromptDeparted =>
      'En movimiento nuevamente.Lo que usó mientras estaba estacionado es lo más útil que puede decirnos.';

  @override
  String get dwellPromptLogLevels => 'Niveles de registro';

  @override
  String get dwellPromptLogFillDump => 'Registrar un llenado o volcado';

  @override
  String get dwellPromptNotNow => 'Ahora no';

  @override
  String get dwellPromptStopAsking => 'Dejar de preguntar';

  @override
  String get dwellStopTitle => '¿Detener estos registros?';

  @override
  String get dwellStopBody =>
      'La aplicación dejará de notar cuando haya estacionado y no le sugerirá que inicie sesión nuevamente.Puede volver a activarlo en cualquier momento desde la configuración de notificaciones de la pestaña Generar.';

  @override
  String get dwellStopCancel => 'Mantenerlos';

  @override
  String get dwellStopDone =>
      'Los registros están desactivados.Vuelva a activarlos en cualquier momento desde la pestaña Generar.';

  @override
  String get dwellStopFailed =>
      'No se pudo guardar eso.Los registros todavía están activos.';

  @override
  String verdictCloseCall(String list) {
    return '$list se agotan juntos.';
  }

  @override
  String get verdictCloseCallDetail =>
      'Están dentro del margen de esta estimación; registre algunos llenados y podremos distinguirlos.';

  @override
  String get verdictGrey => 'Las aguas grises se agotan primero.';

  @override
  String get verdictWater => 'El agua dulce se agota primero.';

  @override
  String get verdictPower => 'La energía se agota primero.';

  @override
  String get verdictPropane => 'El propano se agotaprimero.';

  @override
  String get verdictNotPower =>
      'No hay energía.La mayoría de la gente se equivoca.';

  @override
  String verdictPowerHeadroom(int days) {
    return 'Su tanque gris tiene $days días de espacio libre que no está usando.';
  }

  @override
  String get verdictPowerNoHeadroom => 'Nada más lo detiene.';

  @override
  String get verdictPropaneDetail =>
      'No es agua: sus tanques duran más que sus botellas.';

  @override
  String get stripNow => 'Ahora';

  @override
  String stripDaySemantic(String when, String resource) {
    return '$when, limitado por $resource';
  }

  @override
  String stripFlipTail(String resource) {
    return '.$resource se convierte en tu límite.';
  }

  @override
  String stripFlipTailBecause(String because, String resource) {
    return '— $because.$resource se convierte en tu límite.';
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
      'Ninguna parada coincide con tus filtros';

  @override
  String listEmptyFilteredBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count paradas se descargan por aquí, pero tus filtros las ocultan todas.',
      one: '1 parada se descarga aquí, pero tus filtrosocultarlo.',
    );
    return '$_temp0';
  }

  @override
  String get listClearFilters => 'Borrar filtros';

  @override
  String get mapRecentre => 'Centrar en mi camioneta';

  @override
  String get gateDiagnostics => 'Diagnóstico y soporte';

  @override
  String resourceLogCta(String resource) {
    return 'Registro $resource';
  }

  @override
  String get logActionDumpBlack => 'Dumped black';

  @override
  String get logConfirmDumpBlack => 'Volcado negro registrado.';

  @override
  String get logFullHintBlack => 'vaciado completamente';

  @override
  String get logRowBlack => 'Agua negra';

  @override
  String get logWhenEyebrow => 'CUANDO';

  @override
  String get logWhenNow => 'Justo ahora';

  @override
  String get logWhenHint => 'Cambiar cuándo sucedió esto';

  @override
  String get logWhenFuture =>
      'Elija un momento en el pasado; una entrada no puede haber ocurrido más tarde que ahora.';

  @override
  String logWhenSemantic(String when) {
    return 'Sucedió $when';
  }

  @override
  String get recoveryVaultTitle => 'Iniciandofresco';

  @override
  String get recoveryVaultBody =>
      'Este dispositivo no pudo desbloquear la base de datos anterior, por lo que se inició una nueva.No se eliminó nada: el archivo antiguo se mantuvo dentro del almacenamiento de la aplicación como vantera.sqlite.orphaned, y el soporte técnico puede ayudarle a recuperarlo.';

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
