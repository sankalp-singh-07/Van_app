// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Portuguese (`pt`).
class LPt extends L {
  LPt([String locale = 'pt']) : super(locale);

  @override
  String get appTitle => 'Vantera';

  @override
  String get autonomyEyebrow => 'FORA DA REDE POR';

  @override
  String lastUpdated(String date) {
    return 'pausado · última atualização $date';
  }

  @override
  String get notUpdating => 'pausado';

  @override
  String get logCtaEmpty =>
      'Nada registrado ainda.Estimativas até você registrar um preenchimento.';

  @override
  String logCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entradas registradas · precisão do modelo melhorando',
      one: '1 entrada registrada · precisão do modelo melhorando',
    );
    return '$_temp0';
  }

  @override
  String get logAFillOrDump => 'Registrar um preenchimento ou despejo';

  @override
  String get sevenDayPlan => 'Plano de sete dias';

  @override
  String get sevenDayPlanHint => 'Abre o plano completo';

  @override
  String get solarUnavailable => 'Previsão solarindisponível.';

  @override
  String get solarUnavailableKnown =>
      'Usando o rendimento típico de sua configuração.';

  @override
  String get syncedNoForecast =>
      'Sincronizado.Previsão solar ainda indisponível.';

  @override
  String failureOffline(String feature) {
    return '$feature indisponível off-line.';
  }

  @override
  String failureStorageFull(String feature) {
    return 'Seu telefone está sem espaço, então $feature não pode ser salvo.';
  }

  @override
  String failureClockSkew(String feature) {
    return 'O relógio do seu telefone mudou, então $feature foi recalculado.';
  }

  @override
  String failurePermissionRevoked(String feature) {
    return '$feature precisa de uma permissão que foi desativada.';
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
    return '${feature}indisponível.';
  }

  @override
  String get retry => 'Tente novamente';

  @override
  String get online => 'On-line';

  @override
  String offlineWith(String detail) {
    return 'Off-line.$detail';
  }

  @override
  String get allSynced => 'TUDO SINCRONIZADO';

  @override
  String toSync(int count) {
    return '$count TO SYNC';
  }

  @override
  String paywallSetUp(String rig) {
    return '$rig — configure';
  }

  @override
  String paywallWelcomeBack(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Bem-vindo de volta — seus $count logs e seu modelo estão exatamente onde você os deixou.eles.',
      one:
          'Bem-vindo de volta — seu 1 log e seu modelo estão exatamente onde você os deixou.',
    );
    return '$_temp0';
  }

  @override
  String paywallHeadline(String duration) {
    return 'Você está em $duration - hoje.';
  }

  @override
  String get paywallPromise =>
      'Isso muda com o clima e com cada preenchimento que você registra.Vantera mantém tudo certo e indica a parada a ser feita antes de secar.';

  @override
  String get gateEyebrow => 'SOMENTE PARA ASSINANTES';

  @override
  String get gateUnlock => 'See plans →';

  @override
  String get gateKeepsYourData =>
      'Teste gratuito para novos assinantes.Cancele a qualquer momento - seus registros permanecem neste telefone de qualquer maneira.';

  @override
  String get gateLogTitle => 'É aqui que o número se torna seu.';

  @override
  String get gateLogBody =>
      'Cada preenchimento e despejo que você registra ensina o modelo desta van - seus chuveiros, sua geladeira.Sem eles, estamos usando a média de outra pessoa.';

  @override
  String get gateMapTitle =>
      'Água, lixões e propano, na estrada em que você já está.';

  @override
  String get gateMapBody =>
      'Paradas filtradas de acordo com o que sua van realmente faz e classificadas por desvio, salvas no telefone - para que o mapa ainda funcione no vale sem sinal.';

  @override
  String get gateBuildTitle => 'Troque a van antes de gastar nela.';

  @override
  String get gateBuildBody =>
      'Mova o tanque, a bateria ou o conjuntoe observe a resposta dos dias - a mesma aritmética do seu número real.Mais barato descobrir aqui do que em uma oficina.';

  @override
  String get gateForecastTitle =>
      'Saiba o dia em que você vai acabar.Com antecedência.';

  @override
  String get gateForecastBody =>
      'Sete dias de sol, clima e uso próprio, simulados hora a hora.Ele nomeia o dia, o que acaba e a parada a ser feita primeiro.';

  @override
  String get gateHomeTitle => 'Seu número, ao vivo.';

  @override
  String get gateHomeBody =>
      'Essa é sua van atrás do borrão - seus tanques, sua bateria, o clima onde você está, recalculado todos os dias.É real;simplesmente ainda não está funcionando.';

  @override
  String get gateResourceTitle => 'A história toda em um tanque.';

  @override
  String get gateResourceBody =>
      'O que ele contém, o que você realmente usa, o quanto temos certeza e a tendência em cada preenchimento que você registrou.';

  @override
  String get gateServiceTitle => 'Tudo o que se sabe sobre esta parada.';

  @override
  String get gateServiceBody =>
      'O que é necessário, quanto custa, quando alguém o encontrou funcionando pela última vez e a que distância realmente está da sua rota.';

  @override
  String get gateRegionsTitle => 'Pegue o mapa onde o sinal não está.';

  @override
  String get gateRegionsBody =>
      'Baixe uma região - blocos, paradas e previsão - e todas as telas continuarão funcionando nobalsa e no final da pista.Você escolhe o que fica armazenado e vê quanto custa.';

  @override
  String get gateMyData => 'Exportar ou excluir meus dados';

  @override
  String get accountTitle => 'Seus dados';

  @override
  String get paywallClose => 'Fechar';

  @override
  String get paywallCloseHint =>
      'Rejeita a oferta.O aplicativo para de resolver as coisas para você;nada é excluído e você ainda pode exportar tudo.';

  @override
  String guessGapTitle(String delta) {
    return 'Você estava $delta fora.';
  }

  @override
  String guessGap(String guess, String actual) {
    return 'Você adivinhou $guess.Você está em $actual.Essa lacuna fecha toda vez que você registra um preenchimento.';
  }

  @override
  String get tuneDiscoveryTitle => 'Você mesmo descobriu isso.';

  @override
  String tuneDiscovery(String control, String value, String duration) {
    return '$control em $value leva você para $duration.';
  }

  @override
  String get variantPersonal =>
      'Esse é o número da sua van, não uma regra prática.';

  @override
  String get variantLoss =>
      'Sem uma assinatura, é uma captura de tela - congelada no dia em que você parar.Seus registros permanecem seus de qualquer maneira.';

  @override
  String get variantSocial =>
      'Ele fica mais nítido cada vez que você registra um preenchimento.Nossa média nunca será.';

  @override
  String calibrationFills(int count, String resource) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count MAIS PREENCHIMENTOS E SUA TAXA $resource PODEM SER MEDIDAS, NÃO ESTIMADAS',
      one:
          'MAIS UM PREENCHIMENTO E SUA TAXA $resource PODEM SER MEDIDAS, NÃO ESTIMADAS',
    );
    return '$_temp0';
  }

  @override
  String get paywallSeePlans => 'Veja o preço →';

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
  String get trialTimelineEyebrow => 'COMOO TESTE GRATUITO FUNCIONA';

  @override
  String get trialTodayWhen => 'Hoje';

  @override
  String trialTodayWhat(String offer) {
    return '$offer começa agora.Tudo é desbloqueado e você não é cobrado.';
  }

  @override
  String get trialEndsWhen => 'Então';

  @override
  String get trialEndsWhat =>
      'Ele é renovado pelo preço acima, a menos que você cancele - dois toques em Configurações.';

  @override
  String get benefitsEyebrow => 'O QUE VOCÊ GANHA';

  @override
  String get benefitLearnsTitle => 'Torna-se sua van, não uma média';

  @override
  String get benefitLearnsBody =>
      'sua primeira entrada move o número mais do que qualquer outra;cada abastecimento depois de negociar nossa estimativa para seus chuveiros, sua geladeira, seu inverno';

  @override
  String get benefitLiveTitle => 'Um número que acompanha';

  @override
  String get benefitLiveBody =>
      'recalculado todos os dias em relação ao clima onde você realmente está, não onde você partiu';

  @override
  String get benefitPlanTitle => 'A semana, antes de acontecer';

  @override
  String get benefitPlanBody =>
      'sete dias simulados hora a hora: qual dia você seca e o que acaba primeiro';

  @override
  String get benefitWaterTitle => 'Água, lixões e propano emsua rota';

  @override
  String get benefitWaterBody =>
      'paradas filtradas de acordo com o que sua van faz, classificada por desvio, salva no telefone';

  @override
  String get benefitOfflineTitle => 'Funciona sem sinal';

  @override
  String get benefitOfflineBody =>
      'baixe uma região e cada tela ainda computa, offline, neste telefone';

  @override
  String get planAnnual => 'ANUAL';

  @override
  String get planMonthly => 'MENSAL';

  @override
  String get bestValue => 'BESTVALOR';

  @override
  String get periodYear => 'ano';

  @override
  String get periodMonth => 'mês';

  @override
  String planPerYear(String price) {
    return '$price / ano';
  }

  @override
  String planPerMonth(String price) {
    return '$price / mês';
  }

  @override
  String planIntroThen(String offer, String price) {
    return '$offer, depois $price';
  }

  @override
  String planPerMonthBilledYearly(String perMonth) {
    return '$perMonth/mês, faturado anualmente';
  }

  @override
  String planPerMonthSaving(String perMonth, int percent) {
    return '$perMonth/mês, faturado anualmente — $percent% menos que mensalmente';
  }

  @override
  String autoRenewIntro(String offer, String price) {
    return '$offer, depois $price.Renova automaticamente até ser cancelado.Cancele a qualquer momento nas Configurações, pelo menos 24 horas antes da renovação.';
  }

  @override
  String autoRenew(String price) {
    return '$price.Renova automaticamente até ser cancelado.Cancele a qualquer momento nas Configurações, pelo menos 24 horas antes da renovação.';
  }

  @override
  String get checkingPrices => 'Verificando preços com a loja…';

  @override
  String get priceUnreachable =>
      'A loja não está acessível, por isso não podemos mostrar o preço que seria cobrado.Tente novamente quando tiver sinal.';

  @override
  String get buying => 'Um momento…';

  @override
  String get checkingPrice => 'Verificando preço…';

  @override
  String get priceUnavailable => 'Preço indisponível';

  @override
  String get priceUnavailableHint =>
      'Indisponível até que a loja confirme o preço';

  @override
  String startFree(String offer) {
    return 'Iniciar $offer';
  }

  @override
  String subscribeFor(String price) {
    return 'Assine - $price';
  }

  @override
  String get noChargeToday =>
      'Sem custos hoje.Cancele a qualquer momento em Configurações.';

  @override
  String get restorePurchases => 'Restaurar compras';

  @override
  String get restoring => 'Verificando com a loja…';

  @override
  String get terms => 'Termos';

  @override
  String get privacy => 'Privacidade';

  @override
  String couldNotOpen(String url) {
    return 'Não foi possível abrir $url';
  }

  @override
  String get storeNoConnectionPurchase =>
      'Sem conexão com a loja.Nada foi cobrado.';

  @override
  String get storeFailedPurchase =>
      'A loja não conseguiu concluir isso.Nada foi cobrado.';

  @override
  String get storePurchasePending =>
      'Sua compra aguarda aprovação.Tudo é desbloqueado automaticamente assim que for aprovado.';

  @override
  String get restored => 'Restaurado.Está tudo pronto.';

  @override
  String get nothingToRestore => 'Nada para restaurar nesta conta da loja.';

  @override
  String get storeNoConnectionRestore =>
      'Sem conexão com a loja.Tente novamente quando tiver sinal.';

  @override
  String get storeFailedRestore =>
      'A loja não conseguiu verificar isso.Tente novamente em breve.';

  @override
  String trialEndsOn(String date) {
    return 'Sua avaliação termina $date.';
  }

  @override
  String get sinceYouStarted => 'DESDE QUE VOCÊ COMEÇOU';

  @override
  String fillsLogged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'preenchimentos e despejos registrados',
      one: 'preenchimento ou despejo registrado',
    );
    return '$_temp0';
  }

  @override
  String yourRealUse(String resource, String confidence) {
    return '$resource — seu uso real,$confidence';
  }

  @override
  String perDay(String amount) {
    return '$amount/dia';
  }

  @override
  String get modelAccuracy =>
      'precisão do modelo, medida em relação aos seus próprios registros';

  @override
  String get nothingToDo => 'Nada a fazer se quiser continuar.';

  @override
  String planStartsOn(String date) {
    return 'Em $date seu plano começa.Nada a fazer se quiser continuar.';
  }

  @override
  String get soundsGood => 'Parece bom';

  @override
  String get managePlan => 'Gerenciar plano';

  @override
  String get recoveryEyebrow => 'ALGO ESTÁ ERRADO';

  @override
  String recoveryTitle(String app) {
    return '$app não foi possível iniciar.';
  }

  @override
  String get recoveryBody =>
      'Seus registros ainda estão neste telefone – o aplicativo simplesmente não pode abrir agora.Enviar o relatório abaixo é a maneira mais rápida de recuperá-los e não contém dados de localização e nada sobre onde você estacionou.';

  @override
  String get recoverySend => 'Envie um relatório';

  @override
  String get recoverySendFailed =>
      'Couldn\'t open the share sheet. Try again, or contact support.';

  @override
  String get recoveryStartOver => 'Recomeçar';

  @override
  String get recoveryStartOverWarning =>
      'Recomeçar exclui todos os registros, todas as regiões baixadas e a configuração da sua van.Isso não pode ser desfeito e sua assinatura não será afetada - restaure-a do acesso pago posteriormente.';

  @override
  String get recoveryDeleting => 'Excluindo…';

  @override
  String get recoveryConfirmDelete => 'Sim, exclua tudo e reinicie';

  @override
  String get cancel => 'Cancelar';

  @override
  String get recoveryDoneTitle => 'Concluído';

  @override
  String recoveryDoneBody(String app) {
    return 'Feche $app completamente e abra-o novamente para concluir a configuração.';
  }

  @override
  String get ok => 'OK';

  @override
  String gaugeOpensDetail(String resource) {
    return 'Abre$resource em detalhes';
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
    return '$weekday $date: nada registrado';
  }

  @override
  String chartEstimatePerDay(String amount, String unit) {
    return 'Estimado $amount $unit por dia';
  }

  @override
  String chartEmpty(int days) {
    return 'Gráfico de uso diário.Nada registrado nos últimos $days dias.';
  }

  @override
  String chartSummary(int days, int measured) {
    return 'Gráfico de uso diário, $days dias, $measured deles medidos.';
  }

  @override
  String get quickLog => 'Registro rápido';

  @override
  String get backToActions => 'Voltar à lista de ações';

  @override
  String get undo => 'Desfazer';

  @override
  String get logNotSaved =>
      'Isso não foi salvo.Nada foi registrado – tente novamente.';

  @override
  String get entryDeleted => 'Entrada excluída.';

  @override
  String get deleteFailed =>
      'Não foi possível excluir isso.Ele ainda está no seu log.';

  @override
  String get delete => 'Excluir';

  @override
  String get keep => 'Manter';

  @override
  String get keepIt => 'Manter';

  @override
  String get close => 'Fechar';

  @override
  String get done => 'Concluído';

  @override
  String get dismiss => 'Dispensar';

  @override
  String get deleted => 'Excluído.';

  @override
  String get routeNotFoundTitle => 'Esse link não funcionou';

  @override
  String get routeNotFoundBody =>
      'Ele aponta para algum lugar que esta versão do aplicativo não possui.Não há nada de errado com seus dados.';

  @override
  String get routeNotFoundAction => 'Vá para minha van';

  @override
  String get genericErrorTitle => 'Algo deu errado';

  @override
  String get genericErrorBody =>
      'Esta parte do aplicativo parou de funcionar.Reiniciar o aplicativo geralmente corrige o problema.';

  @override
  String get storeManageUnavailable =>
      'Não foi possível abrir a loja.Gerencie sua assinatura nas configurações de conta do seu dispositivo.';

  @override
  String get mapLayersFailed => 'O mapa foi carregado, mas suas paradas não.';

  @override
  String get stopsNearYou => 'Paradas perto de você';

  @override
  String get rankedByDetour => 'Classificadas por desvio, não por distância.';

  @override
  String get showMap => 'Mostrar mapa';

  @override
  String get showList => 'Mostrar lista';

  @override
  String get downloadThisArea => 'Baixar esta área';

  @override
  String get water => 'Água';

  @override
  String get grey => 'Cinza';

  @override
  String get propane => 'Propano';

  @override
  String get power => 'Power';

  @override
  String get filterOnRoute => 'Na rota';

  @override
  String get filterFree => 'Livre';

  @override
  String get filterHideBlocked => 'Ocultar bloqueado';

  @override
  String get downloadAreaTitle => 'Baixe esta área';

  @override
  String get downloadEstimating => 'Descubra quanto isso vai custar.';

  @override
  String downloadSize(String size) {
    return 'Sobre $size, incluindo as paradas desta área e oprevisão.';
  }

  @override
  String get downloadNoPointSource =>
      'Esta compilação não tem origem de parada configurada — apenas blocos de mapa e a previsão serão salvos.';

  @override
  String get downloadKeepOpen =>
      'Mantenha esta tela aberta.Cancelar exclui o que foi baixado até agora.';

  @override
  String get downloadStart => 'Download';

  @override
  String get downloadCancel => 'Cancelar download';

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
  String get downloadStageTiles => 'Mapa blocos…';

  @override
  String get downloadStagePoints => 'Paradas…';

  @override
  String get downloadStageForecast => 'Previsão…';

  @override
  String get downloadStageDone => 'Finalizando…';

  @override
  String downloadDone(String size, int stops) {
    return 'Baixado.$size para $stops paradas — esta área funciona sem sinal agora.';
  }

  @override
  String get downloadFailed =>
      'Esse download não terminou.Tudo o que caiu está na tela de armazenamento e pode ser excluído.';

  @override
  String get downloadsTitle => 'Downloads';

  @override
  String get downloadsEmpty =>
      'Nada foi baixado ainda.Baixe uma região do mapa e ela funcionará sem sinal - blocos, paradas e a previsão juntos.';

  @override
  String get onThisPhone => 'Neste telefone';

  @override
  String get interrupted => 'Interrompido';

  @override
  String regionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count regiões',
      one: '1 região',
    );
    return '$_temp0';
  }

  @override
  String stopCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count para',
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
    return 'Excluir $name';
  }

  @override
  String deleteRegionTitle(String name) {
    return 'Excluir $name?';
  }

  @override
  String deleteRegionBody(String size) {
    return 'Libera $size.O mapa e suas paradas param de funcionar off-line nesta área.';
  }

  @override
  String calibrationWithin(String percent) {
    return 'As estimativas de tamanho estão dentro de $percent% do real.';
  }

  @override
  String calibrationUnder(String percent) {
    return 'As estimativas de tamanho estão erradas em $percent% (subestimação).';
  }

  @override
  String calibrationOver(String percent) {
    return 'As estimativas de tamanho estão erradas em $percent% (superestimativa).';
  }

  @override
  String get accountHeading => 'ACCOUNT';

  @override
  String get accountChecking => 'Verificando seuconta…';

  @override
  String get accountSignedIn =>
      'Conectado. Seus registros são sincronizados com seus outros dispositivos.';

  @override
  String get accountNone =>
      'Sem conta.Tudo funciona e tudo permanece neste telefone.Adicione um apenas se quiser um segundo dispositivo ou um caminho de volta depois de perder este.';

  @override
  String get accountCreate => 'Crie uma conta';

  @override
  String get accountCreateDetail =>
      'Passkey, Apple, Google ou um link de e-mail.Sem senhas.';

  @override
  String get accountCreateUnavailable =>
      'Ainda não disponível nesta versão.Tudo funciona sem ele - seus dados ficam neste telefone.';

  @override
  String get accountSignOut => 'Sair';

  @override
  String get accountSignOutDetail =>
      'Mantém todos os registros neste telefone.';

  @override
  String get accountExport => 'Exporta meus dados';

  @override
  String get accountExportDetail =>
      'Cada linha que este aplicativo contém, como JSON.';

  @override
  String get accountManage => 'Gerenciar assinatura';

  @override
  String get accountManageDetail =>
      'Abre a loja.O cancelamento é feito lá, não aqui.';

  @override
  String get accountDelete => 'Exclua tudo';

  @override
  String get accountDeleteDetail =>
      'Conta e todos os dados locais.Exporte primeiro - isso é final.';

  @override
  String get accountSignedInToast => 'Conectado. Nada foi movido.';

  @override
  String get accountOffline =>
      'Sem conexão.Enquanto isso, seus dados estão seguros aqui e nada foi alterado.';

  @override
  String get accountFailed => 'Isso não foi concluído.Nada foi alterado.';

  @override
  String get deleteAllTitle => 'Excluir tudo?';

  @override
  String get deleteAllBody =>
      'Cada registro, seu perfil de van e sua conta.Isso não pode ser desfeito e leva até 30 dias para ser concluído do nosso lado.';

  @override
  String get coldTitle => 'Quantos dias até você ter que se mudar?';

  @override
  String get coldBody =>
      'A maioria dos moradores de vans adivinha.Você está prestes a saber.';

  @override
  String get coldCta => 'Configure minha van';

  @override
  String get coldCtaHint => 'Três perguntas, depois seu número';

  @override
  String get coldFootnote => 'Cerca de um minuto · sem conta, sem cartão';

  @override
  String get onboardingContinue => 'Continuar';

  @override
  String get onboardingBack => 'Voltar';

  @override
  String get onboardingReviewEyebrow => 'REVIEW';

  @override
  String onboardingStepEyebrow(int step, int total) {
    return 'ETAPA $step / $total';
  }

  @override
  String get onboardingReviewSpoken => 'Revise suas respostas';

  @override
  String onboardingStepSpoken(int step, int total) {
    return 'Etapa $step de $total';
  }

  @override
  String onboardingAnnouncement(String step, String title) {
    return '$step.$title';
  }

  @override
  String get rigTitle => 'Qual van?';

  @override
  String get rigSubtitle =>
      'Escolha seu veículo básico - já sabemos suas especificações.';

  @override
  String get rigSearchLabel => 'Pesquise vans por marca ou modelo';

  @override
  String get rigSearchHint => 'Pesquise vans';

  @override
  String get rigNoMatches =>
      'Nenhuma van com esse nome.Insira suas especificações manualmente abaixo - quatro números na placa da porta e nós os trataremos como dados de fábrica.';

  @override
  String rigRowSemantic(String name, String sub, int position, int total) {
    return '$name, $sub.$position de $total';
  }

  @override
  String get rigManualFigures =>
      'seus números - compare-os com seu V5C ou título';

  @override
  String get rigFactoryData => 'confirmado a partir dos dados de fábrica';

  @override
  String rigPayloadLine(String payload, String gvwr) {
    return '$payload de carga útil · GVWR $gvwr';
  }

  @override
  String get rigContinueHintDisabled => 'Escolha uma van primeiro';

  @override
  String get rigContinueHint => 'Vai para seus sistemas';

  @override
  String get rigFieldWheelbase => 'distância entre eixos(mm)';

  @override
  String get rigFieldRoof => 'altura do teto (mm)';

  @override
  String get rigFieldKerb => 'peso do meio-fio (kg)';

  @override
  String get rigFieldGvwr => 'GVWR (kg)';

  @override
  String get rigManualName => 'Minha van';

  @override
  String get rigManualSub => 'inserida manualmente';

  @override
  String get rigUseTheseSpecs => 'Use estas especificações';

  @override
  String get rigSpecsSaved =>
      'Especificações salvas - tratadas como dados de fábrica a partir de agora.';

  @override
  String rigErrorMissing(String field) {
    return 'Insira um $field.';
  }

  @override
  String rigErrorRange(String field, int min, int max, String unit) {
    return '$field deve estar entre $min e $max$unit.';
  }

  @override
  String get rigErrorPayload =>
      'GVWR deve ser maior que o peso total - caso contrário, a carga útil é zero ou negativa.';

  @override
  String get rigFieldNameWheelbase => 'distância entre eixos';

  @override
  String get rigFieldNameRoof => 'altura do teto';

  @override
  String get rigFieldNameKerb => 'peso do meio-fio';

  @override
  String get rigFieldNameGvwr => 'GVWR';

  @override
  String get systemsTitle => 'Seus sistemas';

  @override
  String systemsSubtitle(String rig) {
    return 'Os padrões são típicos para uma construção $rig.Ajuste ao seu.';
  }

  @override
  String get systemsContinueHint => 'Vai para quem está a bordo';

  @override
  String systemsUnitsLabel(String units) {
    return '$units unidades';
  }

  @override
  String get systemsWeightTitle => 'Peso, tudo cheio';

  @override
  String systemsWeightValue(String total, String limit) {
    return '$total de $limit';
  }

  @override
  String get systemsWeightNote =>
      'Estimado a partir de seus números mais uma conversão típica.Nada aqui impede você de construí-lo.';

  @override
  String get systemsFreshWater => 'Água doce';

  @override
  String get systemsFreshWaterSemantic => 'Capacidade de água doce';

  @override
  String get systemsGreyTank => 'Tanque cinza';

  @override
  String get systemsGreyTankSemantic => 'Capacidade do tanque cinza';

  @override
  String get systemsGreyCassette => 'Cassete';

  @override
  String get systemsGreyBlack => 'Tanque preto';

  @override
  String get systemsGreyNone => 'Nenhum';

  @override
  String get systemsBattery => 'Bateria de lazer';

  @override
  String get systemsBatterySemantic => 'Capacidade da bateria de lazer';

  @override
  String systemsBatteryAh(String ah) {
    return '$ah Ah';
  }

  @override
  String systemsBatteryAmpHours(String ah) {
    return '$ah amphoras';
  }

  @override
  String get systemsChemLifepo4 => 'LiFePO₄';

  @override
  String get systemsChemAgm => 'AGM';

  @override
  String get systemsChemLead => 'Lead-acid';

  @override
  String systemsChemNoteLifepo4(String usable) {
    return 'LiFePO₄ fornece ~90% disso - $usable Ah utilizável.';
  }

  @override
  String systemsChemNoteAgm(String usable) {
    return 'AGM fornece ~50% disso - $usable Ah utilizável.';
  }

  @override
  String get systemsChemNoteLead =>
      'O chumbo-ácido fornece a você~ 50% e odeia ciclos profundos.';

  @override
  String get systemsSolar => 'Matriz solar';

  @override
  String get systemsSolarSemantic => 'Tamanho da matriz solar';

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
      other: '$count garrafas',
      one: '1 garrafa',
    );
    return '$_temp0';
  }

  @override
  String get systemsHeaterLabel => 'Combustível do aquecedor';

  @override
  String get systemsHeaterDiesel => 'Diesel';

  @override
  String get systemsHeaterPropane => 'Propano';

  @override
  String get systemsHeaterNote =>
      'Um aquecedor a diesel ainda consome energia para seu ventilador - ele simplesmente nunca toca em suas garrafas.';

  @override
  String get widgetPromptEyebrow => 'SEU NÚMERO, FORA DOAPP';

  @override
  String get widgetPromptTitle => 'Coloque-o em sua tela inicial.';

  @override
  String get widgetPromptIos =>
      'Toque e segure sua tela inicial, toque em Editar e em Adicionar widget - e pesquise por Vantera.';

  @override
  String get widgetPromptAndroid =>
      'Toque e segure sua tela inicial, toque em Widgets e encontre Vantera.';

  @override
  String get widgetPromptDismiss => 'Entendi';

  @override
  String get payoffEyebrow => 'SEUS NÍVEIS REAIS';

  @override
  String payoffChange(String from, String to) {
    return '$from →$to';
  }

  @override
  String get payoffBody =>
      'Esse é o plano de hoje nos níveis que você acabou de registrar, em vez de tanques cheios.O restante ainda é considerado completo até que você os registre.';

  @override
  String get heroDeltaYesterday => 'DESDE ONTEM';

  @override
  String heroDeltaDaysAgo(int days) {
    return 'DESDE $days DIAS ATRÁS';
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
    return '$resource é o que decide hoje.';
  }

  @override
  String get heroDeltaHint => 'Abre seu sete diasplan';

  @override
  String get crewTitle => 'Quem está a bordo?';

  @override
  String get crewSubtitle => 'Escala de água e energia com as pessoas.';

  @override
  String get crewSolo => 'Só eu';

  @override
  String get crewDuo => 'Dois de nós';

  @override
  String get crewKids => 'Dois + crianças';

  @override
  String get crewDog => '+ cachorro';

  @override
  String get crewDogLabel => 'Viajando com um cachorro';

  @override
  String get crewContinueHint => 'Vai para suas respostas, para verificar';

  @override
  String get summaryTitle => 'Verifique isso.';

  @override
  String get summarySubtitle =>
      'Toque em qualquer coisa para alterá-lo.O número é tão bom quanto este.';

  @override
  String get summaryVan => 'Van';

  @override
  String get summaryNotChosen => 'Não escolhido';

  @override
  String summaryGreyValue(String size, String type) {
    return '$size · $type';
  }

  @override
  String get summaryBattery => 'Bateria';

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
      'O peso não altera seus dias fora da rede - ele muda se você é legal.';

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
  String get summaryGuessEyebrow => 'ANTES DE CONTARMOS';

  @override
  String get summaryGuessQuestion => 'Quantos dias você acha que duraria?';

  @override
  String get summaryGuessNote =>
      'Nenhuma resposta errada - só queremos seu instinto primeiro.';

  @override
  String get summaryGuessTwoDays => '2 dias';

  @override
  String get summaryGuessFourDays => '4 dias';

  @override
  String get summaryGuessWeek => 'uma semana';

  @override
  String get summaryGuessWeekOrMore => 'uma semana ou mais';

  @override
  String get summaryGuessWeekLabel => 'Asemana';

  @override
  String get summaryGuessLongerLabel => 'Mais';

  @override
  String get summaryCtaDisabled => 'Escolha um palpite acima';

  @override
  String get summaryCta => 'Mostre-me o número';

  @override
  String get summaryCompleteFailed => 'Isso não salvou.Tente novamente.';

  @override
  String get locationBackTooltip => 'Voltar ao seu número';

  @override
  String get locationPrivacy =>
      'Nada foi carregado.Sua posição nunca sai do telefone.';

  @override
  String get locationOpenDeviceSettings =>
      'Abra as configurações do dispositivo';

  @override
  String get locationOpenAppSettings => 'Abra as configurações do aplicativo';

  @override
  String get locationFinding => 'Encontrando você…';

  @override
  String get locationAllow => 'Permitir localização';

  @override
  String get locationTryAgain => 'Tente novamente';

  @override
  String get locationNotNow => 'Agora não';

  @override
  String get locationContinueWithout => 'Continue sem ele';

  @override
  String get locationAskTitle =>
      'Precisamos da sua localização para uma coisa: luz solar.';

  @override
  String get locationAskBody =>
      'O rendimento solar muda enormemente de acordo com a latitude e a estação.Sem ele, estaríamos adivinhando seu poder.';

  @override
  String get locationGrantedTitle => 'Entendi.';

  @override
  String get locationGrantedBody =>
      'Seus números solares agora usam o sol onde você realmente está.';

  @override
  String get locationApproximateDetail =>
      'Seu telefone nos deu uma posição aproximada, que é tudo que um modelo solar precisa - a latitude até os quilômetros mais próximos é muito melhor do que a própria previsão.';

  @override
  String get locationDeniedTitle => 'Sem problemas - tudo ainda funciona.';

  @override
  String get locationDeniedBody =>
      'Solar volta a um típicodia da estação baixa, que é quase certo na maior parte do ano e conservador no inverno.';

  @override
  String get locationDeniedDetail =>
      'Você pode ativar a localização mais tarde nas configurações, e o número ficará mais nítido no momento em que você fizer isso.';

  @override
  String get locationBlockedTitle =>
      'A localização está bloqueada para este aplicativo.';

  @override
  String get locationBlockedBody =>
      'Seu telefone não mostrará a caixa de diálogo de permissão novamente - ela deve ser alterada em Configurações.';

  @override
  String get locationBlockedDetail =>
      'Continue sem ela, se preferir.Solar volta para um dia típico de estação baixa e todo o resto não é afetado.';

  @override
  String get locationServiceOffTitle =>
      'Os serviços de localização estão desativados.';

  @override
  String get locationServiceOffBody =>
      'Essa é uma opção para todo o dispositivo, não uma permissão de aplicativo - nenhum aplicativo pode ver onde você está até que seja ligado novamente.';

  @override
  String get locationServiceOffDetail =>
      'Continue sem ele, se preferir.Solar volta a um dia típico de estação baixa.';

  @override
  String get locationNoFixTitle => 'Não foi possível consertar.';

  @override
  String get locationNoFixBody =>
      'A permissão foi concedida, mas seu telefone não está em posição no momento - geralmente em ambientes internos, subterrâneos ou em uma partida a frio.';

  @override
  String get locationNoFixDetail =>
      'Tente novamente ou continue: iremos buscá-lo na próxima vez que você abrir o aplicativo em algum lugar com vista para o céu.';

  @override
  String get keepMyNumberLive => 'Inicie meu teste gratuito';

  @override
  String get explainTitle => 'A aritmética';

  @override
  String get explainSubtitle =>
      'Mostramos nosso trabalho.Você verificaria de qualquer maneira.';

  @override
  String get explainEstimates =>
      'Estas são estimativas de sua configuração.Registre seus preenchimentos e isso será específico para você - seis em cada dez vans estão dentro de 8% no quinto preenchimento e cinco em seis após seis semanas.';

  @override
  String get explainWhyThisOne => 'POR QUE ESTE';

  @override
  String explainBinding(String binding) {
    return 'Cada um deles divide a capacidade por uma taxa.$binding dá a menor resposta, então é o seu limite.';
  }

  @override
  String explainCloseCall(String names) {
    return 'Cada um deles divide uma capacidade por uma taxa.$names pousam dentro da margem um do outro, então não vamos fingir que sabemos qual deles você acertou primeiro.Registrar alguns preenchimentos os separa.';
  }

  @override
  String explainHeadroom(String resource, String duration, String days) {
    return 'O próximo é $resource em $duration - $days dias de espaço livre que você não está usando.';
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
    return 'entre $low e $high';
  }

  @override
  String get revealYourAutonomy => 'VOCÊ PODE FICAR DE FORA';

  @override
  String revealYouSaid(String guess) {
    return 'VOCÊ DISSE $guess';
  }

  @override
  String revealHeroSemantic(String duration) {
    return 'Você pode ficar de fora $duration';
  }

  @override
  String revealGapMore(String delta) {
    return 'Isso é $delta mais do que você pensava.';
  }

  @override
  String revealGapLess(String delta) {
    return 'Isso é$delta menos do que você pensava.';
  }

  @override
  String revealGapAtLeastMore(String delta) {
    return 'Isso é pelo menos $delta mais do que você pensava.';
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
    return 'Isso é pelo menos $delta menos do que você pensava.';
  }

  @override
  String horizonUntil(String weekday) {
    return 'Você está bem até $weekday.';
  }

  @override
  String get horizonTodayMorning => 'Você seca esta manhã.';

  @override
  String get horizonTodayAfternoon => 'Você seca esta tarde.';

  @override
  String get horizonTodayEvening => 'Você seca esta noite.';

  @override
  String get horizonTodayNight => 'Você seca esta noite.';

  @override
  String get horizonTomorrowMorning => 'Você seca amanhã de manhã.';

  @override
  String get horizonTomorrowAfternoon => 'Você seca amanhã à tarde.';

  @override
  String get horizonTomorrowEvening => 'Você seca amanhã à noite.';

  @override
  String get horizonTomorrowNight => 'Você seca amanhã à noite.';

  @override
  String get horizonBeyond =>
      'Mais de uma semana fora.Vamos restringi-lo conforme a previsão chega.';

  @override
  String get revealSharpenSolar => 'Afie meu solar';

  @override
  String get revealSkip => 'Pule para o resultado';

  @override
  String get revealWhatWouldFixIt => 'O que me daria mais tempo?';

  @override
  String get revealWhatWouldFixItHint =>
      'Mova sua construção e observe o número seguir';

  @override
  String get tuneTitle => 'O que lhe daria mais tempo?';

  @override
  String get tuneSubtitle => 'Mova qualquer coisa.O número segue.';

  @override
  String get tuneDisclaimer =>
      'Nada aqui muda sua construção - é a mesma corrida aritmética contra uma van que você poderia ter.';

  @override
  String get tuneHowWeGotThis => 'Como conseguimos isso';

  @override
  String get tuneFreshWater => 'Água doce';

  @override
  String get tuneGreyWater => 'Água cinza';

  @override
  String get tuneGreyTank => 'Tanque cinza';

  @override
  String get tunePropaneBottles => 'Garrafas de propano';

  @override
  String get tuneSolar => 'Solar';

  @override
  String get tuneBattery => 'Bateria';

  @override
  String tuneWatts(String value) {
    return '$value W';
  }

  @override
  String tuneAmpHours(String value) {
    return '$value Ah';
  }

  @override
  String get confirmedTitle => 'Você está dentro. A avaliação começou.';

  @override
  String get confirmedTrialEndsPrefix => 'Sua avaliação termina em';

  @override
  String get confirmedRemindSuffix =>
      '.Cancele a qualquer momento nas configurações de assinatura da sua loja.';

  @override
  String get confirmedLogFirstPrefix =>
      'Uma coisa a fazer primeiro: registre seu nível de água atual.Isso é o que transforma nossa estimativa em';

  @override
  String get confirmedYour => 'seu';

  @override
  String get confirmedNumberSuffix => 'número.';

  @override
  String get confirmedLogMyLevels => 'Registre meus níveis';

  @override
  String get confirmedLater => 'Farei isso mais tarde';

  @override
  String get logActionFillWater => 'Água doce cheia';

  @override
  String get logActionDumpGrey => 'Cinza despejado';

  @override
  String get logActionFillPropane => 'Propano reabastecido';

  @override
  String get logActionShorePower => 'Energia em terra';

  @override
  String get logConfirmFillWater => 'Água doceregistrado.';

  @override
  String get logConfirmDumpGrey => 'Despejo cinza registrado.';

  @override
  String get logConfirmFillPropane => 'Propano registrado.';

  @override
  String get logConfirmShorePower => 'Energia de costa registrada.';

  @override
  String get logFullHintWater => 'preenchido até o topo';

  @override
  String get logFullHintGrey => 'esvaziado completamente';

  @override
  String get logFullHintPropane => 'garrafas cheias';

  @override
  String get logFullHintPower => 'bateria totalmente cheia';

  @override
  String get logModeFilledUp => 'Cheio';

  @override
  String get logModeEmptied => 'Esvaziado';

  @override
  String get logModeAdded => 'Adicionado';

  @override
  String get logModeDumped => 'Despejado';

  @override
  String get logModeTankReads => 'Leituras do tanque';

  @override
  String get logIt => 'Logit';

  @override
  String get logStepLess => 'Menos';

  @override
  String get logStepMore => 'Mais';

  @override
  String get logExactTitle => 'Valor exato';

  @override
  String get logExactHint => 'Insira um valor exato';

  @override
  String logExactRange(String min, String max) {
    return 'Insira um número entre $min e $max';
  }

  @override
  String logLevelSemantic(String action) {
    return '$action nível';
  }

  @override
  String logPercentSemantic(int percent) {
    return '$percent por cento';
  }

  @override
  String logAmountSemantic(String action, String amount) {
    return '$action,$amount';
  }

  @override
  String get modelShiftEyebrow => 'MODELO MATURADO';

  @override
  String modelShiftLead(String noun) {
    return 'Seu $noun real é';
  }

  @override
  String modelShiftRate(String rate) {
    return '$rate/dia';
  }

  @override
  String modelShiftMiddle(String prior) {
    return ', não o $prior que assumimos.Seu número';
  }

  @override
  String modelShiftGain(String days, String direction) {
    return 'acaba de ter $days dias $direction';
  }

  @override
  String get modelShiftLonger => 'mais';

  @override
  String get modelShiftShorter => 'mais curto';

  @override
  String get modelShiftBody =>
      'Temos dados suficientes.Mudando das estimativas para o consumo real.';

  @override
  String get modelShiftNounWater => 'uso de água';

  @override
  String get modelShiftNounGrey => 'produção de água cinza';

  @override
  String get modelShiftNounPower => 'consumo de energia';

  @override
  String get modelShiftNounPropane => 'uso de propano';

  @override
  String get analyticsTitle => 'Ajude a melhorar o aplicativo';

  @override
  String get analyticsBody =>
      'Desligado por padrão.Ativá-lo envia quais telas você alcançou e aproximadamente até onde sua configuração o leva, em bandas, em vez de números exatos.Nunca a sua posição, nunca os seus registos, nunca nada que identifique você ou a sua carrinha.Você pode desligá-lo novamente a qualquer momento.';

  @override
  String get buildTitle => 'Sua compilação';

  @override
  String get buildSubtitle => 'Mova qualquer coisa.O número segue.';

  @override
  String get buildFreshWater => 'Água doce';

  @override
  String get buildGreyWater => 'Água cinza';

  @override
  String get buildBattery => 'Bateria';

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
  String get buildCrew => 'Tripulação';

  @override
  String get buildCrewSolo => 'Solo';

  @override
  String get buildCrewTwo => 'Dois';

  @override
  String get buildCrewTwoKids => 'Dois + filhos';

  @override
  String get buildSave => 'Salvar na minha construção';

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
  String get buildShare => 'Compartilhe minha configuração';

  @override
  String get shareEmpty =>
      'Calculando quanto tempo minha van dura fora da rede.';

  @override
  String shareFresh(String amount) {
    return '$amount fresco';
  }

  @override
  String shareGrey(String amount) {
    return '${amount}cinza';
  }

  @override
  String shareSolar(String watts) {
    return '$watts W solar';
  }

  @override
  String get buildOfflineMaps => 'Mapas e armazenamento off-line';

  @override
  String get buildSubscription => 'Assinatura';

  @override
  String get buildDiagnostics => 'Diagnósticos';

  @override
  String get notifyHeading => 'NOTIFICAÇÕES';

  @override
  String get notifyVanLabel => 'Sua van';

  @override
  String get notifyVanDetail =>
      'Tanques, energia e previsão - somente quando algo está prestes a mudar o que você pode fazer.Deu certo nesse telefone, então eles chegam sem sinal.';

  @override
  String get notifySilent => 'Desligado.Não notificaremos você sobre nada.';

  @override
  String notifyQuietHours(String from, String until, int cap) {
    return 'Nada é enviado entre $from:00 e $until:00, e nunca mais do que $cap em uma semana.Desligue ambos e não diremos nada.';
  }

  @override
  String get notifyOngoingLabel => 'Mantenha o número na sombra';

  @override
  String get notifyOngoingDetail =>
      'Uma notificação silenciosa e permanente mostrando quanto tempo resta.Nunca faz barulho e nunca conta para o limite semanal.';

  @override
  String get notifyObserveLabel => 'Deixe o aplicativo avisar onde estou';

  @override
  String get notifyObserveDetail =>
      'Uma posição corrigida cada vez que você abrir o aplicativo, usada para calcular em quais dias você dirigiu.Nada é enviado para lugar nenhum.';

  @override
  String get notifyOffWhat =>
      'As notificações estão desativadas para o Vantera.';

  @override
  String get notifyOffKnown =>
      'Nada chegará até que você as ative novamente - todo o resto no aplicativo não é afetado.';

  @override
  String get notifyOpenSettings => 'Abra as configurações de notificação';

  @override
  String get whatIfWouldBe => 'SERIA';

  @override
  String whatIfNoChange(String resource) {
    return 'Não o move - $resource ainda termina primeiro.';
  }

  @override
  String whatIfLimit(String resource, String days) {
    return '$resourceé o limite · $days';
  }

  @override
  String get factCost => 'Custo';

  @override
  String get factAccess => 'Acesso';

  @override
  String get factFitting => 'Ajuste';

  @override
  String get factWaterPressure => 'Pressão da água';

  @override
  String get factOperator => 'Operador';

  @override
  String get factHeightBarrier => 'Barreira de altura';

  @override
  String get factNotKnown => 'Não conhecido';

  @override
  String get disagreementTitle => 'Relatórios discordam';

  @override
  String disagreementCount(int count, String verdict) {
    return '$count ×$verdict';
  }

  @override
  String disagreementBodyNoConsensus(String counts) {
    return '$counts.Nada aqui está resolvido.';
  }

  @override
  String disagreementBody(String counts, String verdict) {
    return '$counts.Nada aqui está resolvido – o relatório mais recente dizia $verdict.';
  }

  @override
  String get verdictWorking => 'working';

  @override
  String get verdictBlocked => 'bloqueado';

  @override
  String get verdictClosed => 'fechado definitivamente';

  @override
  String get verdictPriceChanged => 'preço alterado';

  @override
  String get verdictBarrierWrong => 'altura da barreira errada';

  @override
  String get verdictMoved => 'movido';

  @override
  String get verdictBroken => 'quebrado';

  @override
  String get reportSheetTitle => 'O que há de errado?';

  @override
  String get reportSheetNoteHint => 'Mais alguma coisa?(opcional)';

  @override
  String get reportSheetTakePhoto => 'Tire uma foto';

  @override
  String get reportSheetChoosePhoto => 'Escolher na biblioteca';

  @override
  String get photoDeniedTitle => 'O acesso está desativado';

  @override
  String get photoDeniedBody =>
      'Vantera precisa de acesso para anexar uma foto ao seu relatório.Você pode ativá-lo nas configurações do seu telefone para este aplicativo - as fotos ainda permanecem neste telefone.';

  @override
  String get reportSheetPhotoAttached => 'Foto anexada · remover';

  @override
  String get reportSheetSubmit => 'Enviar relatório';

  @override
  String reportSheetPhotoRejected(String reason) {
    return 'Foto não utilizável: $reason';
  }

  @override
  String get reportSheetThanks => 'Denunciada - obrigado';

  @override
  String get reportSheetRateLimited =>
      'São muitos relatórios.Tente novamente em breve.';

  @override
  String get detailOwnPhotoNote =>
      'Sua foto.Armazenado neste telefone, não compartilhado.';

  @override
  String get detailPhotoMissing =>
      'Your photo for this stop is no longer on this phone. Take a new one below to attach it again.';

  @override
  String get directions => 'Instruções';

  @override
  String get details => 'Detalhes';

  @override
  String get detailConfirm => 'Confirmar';

  @override
  String get detailConfirmed => 'Confirmado';

  @override
  String get detailReportProblem => 'Informar um problema';

  @override
  String get detailConfirmThanks => 'Confirmado — obrigado';

  @override
  String get detailConfirmFailed => 'Isso não foi salvo.Tente novamente.';

  @override
  String get detailLoadFailedTitle => 'Não foi possível carregar esta parada';

  @override
  String get detailLoadFailedBody =>
      'A leitura falhou – a parada ainda pode estar neste telefone.Volte e tente novamente.';

  @override
  String get detailConfirmRateLimited =>
      'São muitas confirmações.Tente novamente em breve.';

  @override
  String noMapsApp(String coordinate) {
    return 'Nenhum aplicativo de mapas — $coordinate';
  }

  @override
  String noMapsAppCopied(String coordinate) {
    return 'Nenhum aplicativo de mapas — $coordinate copiado';
  }

  @override
  String get detailAttribution =>
      'Dados © contribuidores do OpenStreetMap, ODbL.Os relatos da comunidade são de pessoas que estiveram aqui.';

  @override
  String get detailMissingTitle => 'Parada não baixada';

  @override
  String get detailMissingBody =>
      'Esta parada não está em nenhuma região deste telefone.Baixe a região em que está e estará aqui, sem sinal.';

  @override
  String get nearestWater => 'Água doce mais próxima';

  @override
  String get nearestGrey => 'Lixo cinza mais próximo';

  @override
  String get nearestPropane => 'Propano mais próximo';

  @override
  String get nearestHookup => 'Conexão mais próxima';

  @override
  String get nearestNoLocation =>
      'Adicione sua localização para ver paradas perto de você';

  @override
  String get nearestNoStops =>
      'Ainda não há paradas armazenadas em cache para esta área';

  @override
  String nearestBest(String name, int minutes) {
    return '$name ·Desvio de $minutes minutos';
  }

  @override
  String get listEmptyNoLocationTitle => 'Nenhuma localização ainda';

  @override
  String get listEmptyNoLocationBody =>
      'As paradas são classificadas de acordo com a distância que elas levam você para fora de sua rota, então isso precisa saber onde você está.';

  @override
  String get listEmptyNoTilesTitle => 'Nenhum mapa nesta compilação';

  @override
  String get listEmptyNoTilesBody =>
      'Esta compilação não tem origem de bloco configurada, então as paradas podem ser listadas, mas não desenhadas.A classificação ainda funciona.';

  @override
  String get listEmptyNoDataTitle => 'Nada baixado aqui';

  @override
  String get listEmptyNoDataBody => 'No stops saved for this area yet.';

  @override
  String listSemanticDetour(int minutes) {
    return '$minutes desvio de minuto';
  }

  @override
  String get listSemanticEstimated => 'estimado';

  @override
  String listSemanticKilometres(int km) {
    return '$km quilômetros de distância';
  }

  @override
  String listSemanticDistance(String distance) {
    return '$distance de distância';
  }

  @override
  String get listSemanticBlocked => 'relatado como bloqueado';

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
    return 'Bloqueado relatado $ago';
  }

  @override
  String freshnessVans(int count, String ago) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Confirmado por $count vans · último $ago',
      one: 'Confirmado por 1 van · $ago',
    );
    return '$_temp0';
  }

  @override
  String freshnessConfirmed(String ago) {
    return 'Última confirmação$ago';
  }

  @override
  String agoMonths(int count) {
    return '$count meses atrás';
  }

  @override
  String agoWeeks(int count) {
    return '$count semanas atrás';
  }

  @override
  String agoDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dias atrás',
      one: '1 dia atrás',
    );
    return '$_temp0';
  }

  @override
  String agoHours(int count) {
    return '$count h atrás';
  }

  @override
  String get agoJustNow => 'agora mesmo';

  @override
  String cardDetour(int minutes) {
    return '$minutes desvio min';
  }

  @override
  String cardDetourEstimated(int minutes) {
    return '~$minutes desvio min, estimado';
  }

  @override
  String get chipPotableWater => 'Água potável';

  @override
  String get chipBlack => 'Preto';

  @override
  String get chipLpg => 'LPG';

  @override
  String get chipShorePower => 'Energia da costa';

  @override
  String chipHeightLimit(String height) {
    return '${height}limite';
  }

  @override
  String get chipHeightUnknown => 'Altura desconhecida';

  @override
  String get back => 'Voltar';

  @override
  String get forecastTitle => 'Próximos 7 dias';

  @override
  String get forecastPlanEyebrow => 'O PLANO';

  @override
  String get forecastEmpty =>
      'Nenhum plano pode ser traçado ainda - registre um nível ou dois e volte.';

  @override
  String get forecastRefreshFailed =>
      'Couldn\'t refresh the forecast. Showing the last saved plan.';

  @override
  String get forecastLive => 'Previsão ao vivo.';

  @override
  String forecastLiveKnown(String age) {
    return 'Atualizado $age.';
  }

  @override
  String get forecastCached => 'Em Cacheprevisão.';

  @override
  String forecastCachedKnown(String age) {
    return 'Última atualização $age — sem conexão desde.';
  }

  @override
  String get forecastClimatology => 'Nenhuma previsão para parte desta semana.';

  @override
  String get forecastClimatologyKnown =>
      'Usando a média sazonal de onde você está.';

  @override
  String get today => 'Hoje';

  @override
  String get tomorrow => 'Amanhã';

  @override
  String forecastDaySemantic(
    String when,
    String limitedBy,
    String remaining,
    String weather,
  ) {
    return '$when, limitado por $limitedBy, $remaining à esquerda, $weather';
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
  String get rungForecast => 'previsão';

  @override
  String get rungCached => 'em cache';

  @override
  String get rungSeasonal => 'sazonal';

  @override
  String get rungNoData => 'sem dados';

  @override
  String get spokenFreshWater => 'água doce';

  @override
  String get spokenGreyWater => 'água cinza';

  @override
  String get spokenPower => 'potência';

  @override
  String get spokenPropane => 'propano';

  @override
  String get spokenBattery => 'oa bateria';

  @override
  String whyRunsOutFirst(String resource) {
    return '$resource esgota-se primeiro neste dia.';
  }

  @override
  String whyRange(String low, String high, String basis) {
    return 'Entre $low e $high neste ritmo - $basis.';
  }

  @override
  String get whyBasisToday => 'o clima de hoje é o mais conhecido';

  @override
  String whyBasisDay(int day) {
    return 'dia $day da previsão';
  }

  @override
  String caveatAssumingFull(String resources) {
    return 'Assumindo tanques cheios - nada registrado para $resources ainda.Registre um nível e este plano se tornará uma medida em vez de uma suposição.';
  }

  @override
  String caveatList(String items, String last) {
    return '$items e $last';
  }

  @override
  String get diagnosticsTitle => 'Diagnóstico';

  @override
  String get clockSkewWhat => 'O relógio do seu telefone mudou.';

  @override
  String clockSkewKnown(String duration) {
    return 'Alguns de seus registros têm datas de $duration no futuro, portanto, os horários no aplicativo podem estar errados até que ele seja atualizado.Seus níveis e totais não são afetados.';
  }

  @override
  String durationDays(int count) {
    return '$count dias';
  }

  @override
  String durationHours(int count) {
    return '$count horas';
  }

  @override
  String get diagnosticsRecentErrors => 'ERROS RECENTES';

  @override
  String get diagnosticsNoErrors => 'Nada deu errado nesta sessão.';

  @override
  String get diagnosticsBreadcrumbs => 'BREADCRUBS';

  @override
  String get diagnosticsNoBreadcrumbs => 'Nada registrado ainda.';

  @override
  String get diagnosticsExport => 'Suporte de exportaçãobundle';

  @override
  String get diagnosticsExportHint =>
      'Abre a planilha de compartilhamento com um arquivo de relatório.Ele não contém dados de localização.';

  @override
  String get diagnosticsExportNoDb =>
      'Nada para exportar — o banco de dados não pôde ser aberto nesta inicialização.';

  @override
  String get diagnosticsExportFailed =>
      'Não foi possível criar o pacote configurável.Tente novamente.';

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
      'O pacote lista contagens, versões e mensagens de erro.Ele nunca contém suas posições, seu conteúdo de registro ou seu e-mail.';

  @override
  String get recent => 'RECENT';

  @override
  String get last14Days => 'ÚLTIMOS 14 DIAS';

  @override
  String get yourLog => 'Seu registro';

  @override
  String get worksOffline => 'funciona off-line · sincroniza mais tarde';

  @override
  String get opensAmountEntry => 'Abre entrada de valor';

  @override
  String get filterAll => 'Todos';

  @override
  String get filterFresh => 'Fresh';

  @override
  String get logEmptyFilteredTitle => 'Nada aqui ainda';

  @override
  String get logEmptyTitle => 'Nenhuma entrada ainda';

  @override
  String get logEmptyFilteredBody =>
      'Nada registrado para este recurso.Outros recursos podem ter entradas.';

  @override
  String get logEmptyBody =>
      'Seu número é uma estimativa de sua configuração até você registrar um preenchimento ou despejo.O primeiro é o que mais ensina o modelo.';

  @override
  String get logLoadFailedWhat => 'Seu log não pôde ser carregado.';

  @override
  String get logLoadFailedKnown =>
      'Suas entradas ainda estão salvas neste telefone - reinicie o aplicativo para tentar novamente.';

  @override
  String logReads(String amount) {
    return 'lê $amount';
  }

  @override
  String get logWaitingToSync => 'esperando para sincronizar';

  @override
  String get logRowFresh => 'Água doce';

  @override
  String get logRowGrey => 'Cinzaágua';

  @override
  String get logRowPropane => 'Propano';

  @override
  String get logRowPower => 'Power';

  @override
  String get undoFailed => 'Não foi possível restaurar essa entrada.';

  @override
  String get recentUnavailable =>
      'Não foi possível carregar as entradas recentes.Eles ainda estão salvos neste telefone.';

  @override
  String get resourceNoEntries => 'Ainda não há entradas para este recurso.';

  @override
  String get resourceMissingTitle => 'Não instalado';

  @override
  String resourceMissingBody(Object resource) {
    return 'Nenhum sistema $resource está configurado para esta van, então não há nada aqui para medir.';
  }

  @override
  String percentAccurate(int percent) {
    return '$percent% preciso';
  }

  @override
  String modelAccurateSemantic(int percent) {
    return 'modelo $percent por cento preciso';
  }

  @override
  String vsEstimate(String delta) {
    return '$delta% vs. est.';
  }

  @override
  String get chartCaptionMeasured =>
      'Barras são o que você usou.A linha tracejada é o que estimamos.';

  @override
  String get chartCaptionEstimated =>
      'Nada registrado nesta janela ainda - a linha tracejada é nossa estimativa para sua configuração.';

  @override
  String get confidenceEstimated => 'estimado a partir de sua configuração';

  @override
  String get confidenceLearning => 'aprendendo com seus registros';

  @override
  String get confidenceMeasured => 'medido a partir de seutoras';

  @override
  String get unitSpokenLitres => 'litros';

  @override
  String get unitSpokenGallons => 'galões';

  @override
  String get unitSpokenKilograms => 'quilogramas';

  @override
  String get unitSpokenPounds => 'libras';

  @override
  String get unitSpokenWattHours => 'watts-hora';

  @override
  String get breakdownShowers => 'chuveiros';

  @override
  String get breakdownDishes => 'pratos';

  @override
  String get breakdownDrinkingCooking => 'beber +cozinhar';

  @override
  String get breakdownHygiene => 'higiene';

  @override
  String get breakdownDog => 'cachorro';

  @override
  String get breakdownShowerDishesHygiene => 'chuveiro + louça + higiene';

  @override
  String get breakdownCaptured => 'capturado';

  @override
  String get breakdownGenerated => 'gerado';

  @override
  String get breakdownLoad => 'carga';

  @override
  String get breakdownSolar => 'solar';

  @override
  String get breakdownAlternator => 'alternador';

  @override
  String get breakdownFridge => 'geladeira';

  @override
  String get breakdownDevices => 'dispositivos';

  @override
  String get breakdownWaterPump => 'bomba de água';

  @override
  String get breakdownHeaterFan => 'ventilador do aquecedor';

  @override
  String get breakdownInverterIdle => 'inversorinativo';

  @override
  String get breakdownParasitic => 'parasitário';

  @override
  String get breakdownCooking => 'cozinhar';

  @override
  String get breakdownHeating => 'aquecimento';

  @override
  String get downloadsLoadFailedWhat =>
      'Seus downloads não puderam ser listados.';

  @override
  String get downloadsLoadFailedKnown =>
      'Os próprios mapas ainda estão neste telefone.';

  @override
  String get deleteRegionFailed =>
      'Não foi possível excluir esse download.Ainda está neste telefone.';

  @override
  String get nearestUnavailable =>
      'Não foi possível verificar as paradas próximas';

  @override
  String get stopsLoadFailed =>
      'Não foi possível carregar as paradas.Seus downloads ainda estão neste telefone.';

  @override
  String get reportSheetFailed =>
      'Não foi possível enviar o relatório.Sua nota e foto ainda estão aqui. Tente novamente.';

  @override
  String get reportSheetPhotoFailed => 'Não foi possível anexar a foto.';

  @override
  String get verdictOther => 'uma mudança';

  @override
  String get photoConsent =>
      'As fotos são armazenadas apenas neste telefone.As informações de localização e câmera são removidas antes que a foto seja salva e nada é carregado ou mostrado a mais ninguém.';

  @override
  String get dwellPromptArrived =>
      'Acomodado. Uma rápida verificação do tanque agora torna os próximos dias mais precisos.';

  @override
  String get dwellPromptDeparted =>
      'Em movimento novamente.O que você usou enquanto estava estacionado é a coisa mais útil que você pode nos dizer.';

  @override
  String get dwellPromptLogLevels => 'Níveis de registro';

  @override
  String get dwellPromptLogFillDump => 'Registre um preenchimento ou despejo';

  @override
  String get dwellPromptNotNow => 'Agora não';

  @override
  String get dwellPromptStopAsking => 'Pare de perguntar';

  @override
  String get dwellStopTitle => 'Parar esses check-ins?';

  @override
  String get dwellStopBody =>
      'O aplicativo irá parar de notar quando você estacionou e não sugerirá o login novamente.Você pode ativá-lo novamente a qualquer momento nas configurações de notificação da guia Construir.';

  @override
  String get dwellStopCancel => 'Mantenha-os';

  @override
  String get dwellStopDone =>
      'Os check-ins estão desativados.Ative-os novamente a qualquer momento na guia Construir.';

  @override
  String get dwellStopFailed =>
      'Não foi possível salvar.Os check-ins ainda estão em andamento.';

  @override
  String verdictCloseCall(String list) {
    return '$list acabam juntos.';
  }

  @override
  String get verdictCloseCallDetail =>
      'Eles estão dentro da margem desta estimativa - registre alguns preenchimentos e podemos diferenciá-los.';

  @override
  String get verdictGrey => 'A água cinza acaba primeiro.';

  @override
  String get verdictWater => 'A água doce acaba primeiro.';

  @override
  String get verdictPower => 'A energia acaba primeiro.';

  @override
  String get verdictPropane => 'O propano acabaprimeiro.';

  @override
  String get verdictNotPower =>
      'Sem energia.A maioria das pessoas entende isso errado.';

  @override
  String verdictPowerHeadroom(int days) {
    return 'Seu tanque cinza tem $days dias de espaço livre que você não está usando.';
  }

  @override
  String get verdictPowerNoHeadroom => 'Nada mais está impedindo você.';

  @override
  String get verdictPropaneDetail =>
      'Não é água - seus tanques duram mais que suas garrafas.';

  @override
  String get stripNow => 'Agora';

  @override
  String stripDaySemantic(String when, String resource) {
    return '$when, limitado por $resource';
  }

  @override
  String stripFlipTail(String resource) {
    return '.Em vez disso, $resource se torna seu limite.';
  }

  @override
  String stripFlipTailBecause(String because, String resource) {
    return '— $because.Em vez disso, $resource se torna seu limite.';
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
      'Nenhuma parada corresponde aos seus filtros';

  @override
  String listEmptyFilteredBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count paradas são baixadas por aqui, mas seus filtros escondem todas elas.',
      one: '1 parada foi baixada por aqui, mas seus filtros estão ocultosisso.',
    );
    return '$_temp0';
  }

  @override
  String get listClearFilters => 'Limpar filtros';

  @override
  String get mapRecentre => 'Centro na minha van';

  @override
  String get gateDiagnostics => 'Diagnóstico e suporte';

  @override
  String resourceLogCta(String resource) {
    return 'Log $resource';
  }

  @override
  String get logActionDumpBlack => 'Dumped preto';

  @override
  String get logConfirmDumpBlack => 'Despejo preto registrado.';

  @override
  String get logFullHintBlack => 'esvaziado completamente';

  @override
  String get logRowBlack => 'Água preta';

  @override
  String get logWhenEyebrow => 'WHEN';

  @override
  String get logWhenNow => 'Agora mesmo';

  @override
  String get logWhenHint => 'Alterar quando isso aconteceu';

  @override
  String get logWhenFuture =>
      'Escolha um momento no passado - uma entrada não pode ter acontecido depois de agora.';

  @override
  String logWhenSemantic(String when) {
    return 'Aconteceu $when';
  }

  @override
  String get recoveryVaultTitle => 'Começandofresco';

  @override
  String get recoveryVaultBody =>
      'Este dispositivo não conseguiu desbloquear o banco de dados anterior, então um novo foi iniciado.Nada foi excluído: o arquivo antigo foi mantido no armazenamento do aplicativo como vantera.sqlite.orphaned, e o suporte pode orientar você sobre como recuperá-lo.';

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

/// The translations for Portuguese, as used in Brazil (`pt_BR`).
class LPtBr extends LPt {
  LPtBr() : super('pt_BR');

  @override
  String get appTitle => 'Vantera';

  @override
  String get autonomyEyebrow => 'FORA DA REDE POR';

  @override
  String lastUpdated(String date) {
    return 'pausado · última atualização $date';
  }

  @override
  String get notUpdating => 'pausado';

  @override
  String get logCtaEmpty =>
      'Nada registrado ainda.Estimativas até você registrar um preenchimento.';

  @override
  String logCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entradas registradas · precisão do modelo melhorando',
      one: '1 entrada registrada · precisão do modelo melhorando',
    );
    return '$_temp0';
  }

  @override
  String get logAFillOrDump => 'Registrar um preenchimento ou despejo';

  @override
  String get sevenDayPlan => 'Plano de sete dias';

  @override
  String get sevenDayPlanHint => 'Abre o plano completo';

  @override
  String get solarUnavailable => 'Previsão solarindisponível.';

  @override
  String get solarUnavailableKnown =>
      'Usando o rendimento típico de sua configuração.';

  @override
  String get syncedNoForecast =>
      'Sincronizado.Previsão solar ainda indisponível.';

  @override
  String failureOffline(String feature) {
    return '$feature indisponível off-line.';
  }

  @override
  String failureStorageFull(String feature) {
    return 'Seu telefone está sem espaço, então $feature não pode ser salvo.';
  }

  @override
  String failureClockSkew(String feature) {
    return 'O relógio do seu telefone mudou, então $feature foi recalculado.';
  }

  @override
  String failurePermissionRevoked(String feature) {
    return '$feature precisa de uma permissão que foi desativada.';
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
    return '${feature}indisponível.';
  }

  @override
  String get retry => 'Tente novamente';

  @override
  String get online => 'On-line';

  @override
  String offlineWith(String detail) {
    return 'Off-line.$detail';
  }

  @override
  String get allSynced => 'TUDO SINCRONIZADO';

  @override
  String toSync(int count) {
    return '$count TO SYNC';
  }

  @override
  String paywallSetUp(String rig) {
    return '$rig — configure';
  }

  @override
  String paywallWelcomeBack(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Bem-vindo de volta — seus $count logs e seu modelo estão exatamente onde você os deixou.eles.',
      one:
          'Bem-vindo de volta — seu 1 log e seu modelo estão exatamente onde você os deixou.',
    );
    return '$_temp0';
  }

  @override
  String paywallHeadline(String duration) {
    return 'Você está em $duration - hoje.';
  }

  @override
  String get paywallPromise =>
      'Isso muda com o clima e com cada preenchimento que você registra.Vantera mantém tudo certo e indica a parada a ser feita antes de secar.';

  @override
  String get gateEyebrow => 'SOMENTE PARA ASSINANTES';

  @override
  String get gateUnlock => 'See plans →';

  @override
  String get gateKeepsYourData =>
      'Teste gratuito para novos assinantes.Cancele a qualquer momento - seus registros permanecem neste telefone de qualquer maneira.';

  @override
  String get gateLogTitle => 'É aqui que o número se torna seu.';

  @override
  String get gateLogBody =>
      'Cada preenchimento e despejo que você registra ensina o modelo desta van - seus chuveiros, sua geladeira.Sem eles, estamos usando a média de outra pessoa.';

  @override
  String get gateMapTitle =>
      'Água, lixões e propano, na estrada em que você já está.';

  @override
  String get gateMapBody =>
      'Paradas filtradas de acordo com o que sua van realmente faz e classificadas por desvio, salvas no telefone - para que o mapa ainda funcione no vale sem sinal.';

  @override
  String get gateBuildTitle => 'Troque a van antes de gastar nela.';

  @override
  String get gateBuildBody =>
      'Mova o tanque, a bateria ou o conjuntoe observe a resposta dos dias - a mesma aritmética do seu número real.Mais barato descobrir aqui do que em uma oficina.';

  @override
  String get gateForecastTitle =>
      'Saiba o dia em que você vai acabar.Com antecedência.';

  @override
  String get gateForecastBody =>
      'Sete dias de sol, clima e uso próprio, simulados hora a hora.Ele nomeia o dia, o que acaba e a parada a ser feita primeiro.';

  @override
  String get gateHomeTitle => 'Seu número, ao vivo.';

  @override
  String get gateHomeBody =>
      'Essa é sua van atrás do borrão - seus tanques, sua bateria, o clima onde você está, recalculado todos os dias.É real;simplesmente ainda não está funcionando.';

  @override
  String get gateResourceTitle => 'A história toda em um tanque.';

  @override
  String get gateResourceBody =>
      'O que ele contém, o que você realmente usa, o quanto temos certeza e a tendência em cada preenchimento que você registrou.';

  @override
  String get gateServiceTitle => 'Tudo o que se sabe sobre esta parada.';

  @override
  String get gateServiceBody =>
      'O que é necessário, quanto custa, quando alguém o encontrou funcionando pela última vez e a que distância realmente está da sua rota.';

  @override
  String get gateRegionsTitle => 'Pegue o mapa onde o sinal não está.';

  @override
  String get gateRegionsBody =>
      'Baixe uma região - blocos, paradas e previsão - e todas as telas continuarão funcionando nobalsa e no final da pista.Você escolhe o que fica armazenado e vê quanto custa.';

  @override
  String get gateMyData => 'Exportar ou excluir meus dados';

  @override
  String get accountTitle => 'Seus dados';

  @override
  String get paywallClose => 'Fechar';

  @override
  String get paywallCloseHint =>
      'Rejeita a oferta.O aplicativo para de resolver as coisas para você;nada é excluído e você ainda pode exportar tudo.';

  @override
  String guessGapTitle(String delta) {
    return 'Você estava $delta fora.';
  }

  @override
  String guessGap(String guess, String actual) {
    return 'Você adivinhou $guess.Você está em $actual.Essa lacuna fecha toda vez que você registra um preenchimento.';
  }

  @override
  String get tuneDiscoveryTitle => 'Você mesmo descobriu isso.';

  @override
  String tuneDiscovery(String control, String value, String duration) {
    return '$control em $value leva você para $duration.';
  }

  @override
  String get variantPersonal =>
      'Esse é o número da sua van, não uma regra prática.';

  @override
  String get variantLoss =>
      'Sem uma assinatura, é uma captura de tela - congelada no dia em que você parar.Seus registros permanecem seus de qualquer maneira.';

  @override
  String get variantSocial =>
      'Ele fica mais nítido cada vez que você registra um preenchimento.Nossa média nunca será.';

  @override
  String calibrationFills(int count, String resource) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count MAIS PREENCHIMENTOS E SUA TAXA $resource PODEM SER MEDIDAS, NÃO ESTIMADAS',
      one:
          'MAIS UM PREENCHIMENTO E SUA TAXA $resource PODEM SER MEDIDAS, NÃO ESTIMADAS',
    );
    return '$_temp0';
  }

  @override
  String get paywallSeePlans => 'Veja o preço →';

  @override
  String get trialTimelineEyebrow => 'COMOO TESTE GRATUITO FUNCIONA';

  @override
  String get trialTodayWhen => 'Hoje';

  @override
  String trialTodayWhat(String offer) {
    return '$offer começa agora.Tudo é desbloqueado e você não é cobrado.';
  }

  @override
  String get trialEndsWhen => 'Então';

  @override
  String get trialEndsWhat =>
      'Ele é renovado pelo preço acima, a menos que você cancele - dois toques em Configurações.';

  @override
  String get benefitsEyebrow => 'O QUE VOCÊ GANHA';

  @override
  String get benefitLearnsTitle => 'Torna-se sua van, não uma média';

  @override
  String get benefitLearnsBody =>
      'sua primeira entrada move o número mais do que qualquer outra;cada abastecimento depois de negociar nossa estimativa para seus chuveiros, sua geladeira, seu inverno';

  @override
  String get benefitLiveTitle => 'Um número que acompanha';

  @override
  String get benefitLiveBody =>
      'recalculado todos os dias em relação ao clima onde você realmente está, não onde você partiu';

  @override
  String get benefitPlanTitle => 'A semana, antes de acontecer';

  @override
  String get benefitPlanBody =>
      'sete dias simulados hora a hora: qual dia você seca e o que acaba primeiro';

  @override
  String get benefitWaterTitle => 'Água, lixões e propano emsua rota';

  @override
  String get benefitWaterBody =>
      'paradas filtradas de acordo com o que sua van faz, classificada por desvio, salva no telefone';

  @override
  String get benefitOfflineTitle => 'Funciona sem sinal';

  @override
  String get benefitOfflineBody =>
      'baixe uma região e cada tela ainda computa, offline, neste telefone';

  @override
  String get planAnnual => 'ANUAL';

  @override
  String get planMonthly => 'MENSAL';

  @override
  String get bestValue => 'BESTVALOR';

  @override
  String get periodYear => 'ano';

  @override
  String get periodMonth => 'mês';

  @override
  String planPerYear(String price) {
    return '$price / ano';
  }

  @override
  String planPerMonth(String price) {
    return '$price / mês';
  }

  @override
  String planIntroThen(String offer, String price) {
    return '$offer, depois $price';
  }

  @override
  String planPerMonthBilledYearly(String perMonth) {
    return '$perMonth/mês, faturado anualmente';
  }

  @override
  String planPerMonthSaving(String perMonth, int percent) {
    return '$perMonth/mês, faturado anualmente — $percent% menos que mensalmente';
  }

  @override
  String autoRenewIntro(String offer, String price) {
    return '$offer, depois $price.Renova automaticamente até ser cancelado.Cancele a qualquer momento nas Configurações, pelo menos 24 horas antes da renovação.';
  }

  @override
  String autoRenew(String price) {
    return '$price.Renova automaticamente até ser cancelado.Cancele a qualquer momento nas Configurações, pelo menos 24 horas antes da renovação.';
  }

  @override
  String get checkingPrices => 'Verificando preços com a loja…';

  @override
  String get priceUnreachable =>
      'A loja não está acessível, por isso não podemos mostrar o preço que seria cobrado.Tente novamente quando tiver sinal.';

  @override
  String get buying => 'Um momento…';

  @override
  String get checkingPrice => 'Verificando preço…';

  @override
  String get priceUnavailable => 'Preço indisponível';

  @override
  String get priceUnavailableHint =>
      'Indisponível até que a loja confirme o preço';

  @override
  String startFree(String offer) {
    return 'Iniciar $offer';
  }

  @override
  String subscribeFor(String price) {
    return 'Assine - $price';
  }

  @override
  String get noChargeToday =>
      'Sem custos hoje.Cancele a qualquer momento em Configurações.';

  @override
  String get restorePurchases => 'Restaurar compras';

  @override
  String get restoring => 'Verificando com a loja…';

  @override
  String get terms => 'Termos';

  @override
  String get privacy => 'Privacidade';

  @override
  String couldNotOpen(String url) {
    return 'Não foi possível abrir $url';
  }

  @override
  String get storeNoConnectionPurchase =>
      'Sem conexão com a loja.Nada foi cobrado.';

  @override
  String get storeFailedPurchase =>
      'A loja não conseguiu concluir isso.Nada foi cobrado.';

  @override
  String get storePurchasePending =>
      'Sua compra aguarda aprovação.Tudo é desbloqueado automaticamente assim que for aprovado.';

  @override
  String get restored => 'Restaurado.Está tudo pronto.';

  @override
  String get nothingToRestore => 'Nada para restaurar nesta conta da loja.';

  @override
  String get storeNoConnectionRestore =>
      'Sem conexão com a loja.Tente novamente quando tiver sinal.';

  @override
  String get storeFailedRestore =>
      'A loja não conseguiu verificar isso.Tente novamente em breve.';

  @override
  String trialEndsOn(String date) {
    return 'Sua avaliação termina $date.';
  }

  @override
  String get sinceYouStarted => 'DESDE QUE VOCÊ COMEÇOU';

  @override
  String fillsLogged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'preenchimentos e despejos registrados',
      one: 'preenchimento ou despejo registrado',
    );
    return '$_temp0';
  }

  @override
  String yourRealUse(String resource, String confidence) {
    return '$resource — seu uso real,$confidence';
  }

  @override
  String perDay(String amount) {
    return '$amount/dia';
  }

  @override
  String get modelAccuracy =>
      'precisão do modelo, medida em relação aos seus próprios registros';

  @override
  String get nothingToDo => 'Nada a fazer se quiser continuar.';

  @override
  String planStartsOn(String date) {
    return 'Em $date seu plano começa.Nada a fazer se quiser continuar.';
  }

  @override
  String get soundsGood => 'Parece bom';

  @override
  String get managePlan => 'Gerenciar plano';

  @override
  String get recoveryEyebrow => 'ALGO ESTÁ ERRADO';

  @override
  String recoveryTitle(String app) {
    return '$app não foi possível iniciar.';
  }

  @override
  String get recoveryBody =>
      'Seus registros ainda estão neste telefone – o aplicativo simplesmente não pode abrir agora.Enviar o relatório abaixo é a maneira mais rápida de recuperá-los e não contém dados de localização e nada sobre onde você estacionou.';

  @override
  String get recoverySend => 'Envie um relatório';

  @override
  String get recoverySendFailed =>
      'Couldn\'t open the share sheet. Try again, or contact support.';

  @override
  String get recoveryStartOver => 'Recomeçar';

  @override
  String get recoveryStartOverWarning =>
      'Recomeçar exclui todos os registros, todas as regiões baixadas e a configuração da sua van.Isso não pode ser desfeito e sua assinatura não será afetada - restaure-a do acesso pago posteriormente.';

  @override
  String get recoveryDeleting => 'Excluindo…';

  @override
  String get recoveryConfirmDelete => 'Sim, exclua tudo e reinicie';

  @override
  String get cancel => 'Cancelar';

  @override
  String get recoveryDoneTitle => 'Concluído';

  @override
  String recoveryDoneBody(String app) {
    return 'Feche $app completamente e abra-o novamente para concluir a configuração.';
  }

  @override
  String get ok => 'OK';

  @override
  String gaugeOpensDetail(String resource) {
    return 'Abre$resource em detalhes';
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
    return '$weekday $date: nada registrado';
  }

  @override
  String chartEstimatePerDay(String amount, String unit) {
    return 'Estimado $amount $unit por dia';
  }

  @override
  String chartEmpty(int days) {
    return 'Gráfico de uso diário.Nada registrado nos últimos $days dias.';
  }

  @override
  String chartSummary(int days, int measured) {
    return 'Gráfico de uso diário, $days dias, $measured deles medidos.';
  }

  @override
  String get quickLog => 'Registro rápido';

  @override
  String get backToActions => 'Voltar à lista de ações';

  @override
  String get undo => 'Desfazer';

  @override
  String get logNotSaved =>
      'Isso não foi salvo.Nada foi registrado – tente novamente.';

  @override
  String get entryDeleted => 'Entrada excluída.';

  @override
  String get deleteFailed =>
      'Não foi possível excluir isso.Ele ainda está no seu log.';

  @override
  String get delete => 'Excluir';

  @override
  String get keep => 'Manter';

  @override
  String get keepIt => 'Manter';

  @override
  String get close => 'Fechar';

  @override
  String get done => 'Concluído';

  @override
  String get dismiss => 'Dispensar';

  @override
  String get deleted => 'Excluído.';

  @override
  String get routeNotFoundTitle => 'Esse link não funcionou';

  @override
  String get routeNotFoundBody =>
      'Ele aponta para algum lugar que esta versão do aplicativo não possui.Não há nada de errado com seus dados.';

  @override
  String get routeNotFoundAction => 'Vá para minha van';

  @override
  String get genericErrorTitle => 'Algo deu errado';

  @override
  String get genericErrorBody =>
      'Esta parte do aplicativo parou de funcionar.Reiniciar o aplicativo geralmente corrige o problema.';

  @override
  String get storeManageUnavailable =>
      'Não foi possível abrir a loja.Gerencie sua assinatura nas configurações de conta do seu dispositivo.';

  @override
  String get mapLayersFailed => 'O mapa foi carregado, mas suas paradas não.';

  @override
  String get stopsNearYou => 'Paradas perto de você';

  @override
  String get rankedByDetour => 'Classificadas por desvio, não por distância.';

  @override
  String get showMap => 'Mostrar mapa';

  @override
  String get showList => 'Mostrar lista';

  @override
  String get downloadThisArea => 'Baixar esta área';

  @override
  String get water => 'Água';

  @override
  String get grey => 'Cinza';

  @override
  String get propane => 'Propano';

  @override
  String get power => 'Power';

  @override
  String get filterOnRoute => 'Na rota';

  @override
  String get filterFree => 'Livre';

  @override
  String get filterHideBlocked => 'Ocultar bloqueado';

  @override
  String get downloadAreaTitle => 'Baixe esta área';

  @override
  String get downloadEstimating => 'Descubra quanto isso vai custar.';

  @override
  String downloadSize(String size) {
    return 'Sobre $size, incluindo as paradas desta área e oprevisão.';
  }

  @override
  String get downloadNoPointSource =>
      'Esta compilação não tem origem de parada configurada — apenas blocos de mapa e a previsão serão salvos.';

  @override
  String get downloadKeepOpen =>
      'Mantenha esta tela aberta.Cancelar exclui o que foi baixado até agora.';

  @override
  String get downloadStart => 'Download';

  @override
  String get downloadCancel => 'Cancelar download';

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
  String get downloadStageTiles => 'Mapa blocos…';

  @override
  String get downloadStagePoints => 'Paradas…';

  @override
  String get downloadStageForecast => 'Previsão…';

  @override
  String get downloadStageDone => 'Finalizando…';

  @override
  String downloadDone(String size, int stops) {
    return 'Baixado.$size para $stops paradas — esta área funciona sem sinal agora.';
  }

  @override
  String get downloadFailed =>
      'Esse download não terminou.Tudo o que caiu está na tela de armazenamento e pode ser excluído.';

  @override
  String get downloadsTitle => 'Downloads';

  @override
  String get downloadsEmpty =>
      'Nada foi baixado ainda.Baixe uma região do mapa e ela funcionará sem sinal - blocos, paradas e a previsão juntos.';

  @override
  String get onThisPhone => 'Neste telefone';

  @override
  String get interrupted => 'Interrompido';

  @override
  String regionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count regiões',
      one: '1 região',
    );
    return '$_temp0';
  }

  @override
  String stopCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count para',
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
    return 'Excluir $name';
  }

  @override
  String deleteRegionTitle(String name) {
    return 'Excluir $name?';
  }

  @override
  String deleteRegionBody(String size) {
    return 'Libera $size.O mapa e suas paradas param de funcionar off-line nesta área.';
  }

  @override
  String calibrationWithin(String percent) {
    return 'As estimativas de tamanho estão dentro de $percent% do real.';
  }

  @override
  String calibrationUnder(String percent) {
    return 'As estimativas de tamanho estão erradas em $percent% (subestimação).';
  }

  @override
  String calibrationOver(String percent) {
    return 'As estimativas de tamanho estão erradas em $percent% (superestimativa).';
  }

  @override
  String get accountHeading => 'ACCOUNT';

  @override
  String get accountChecking => 'Verificando seuconta…';

  @override
  String get accountSignedIn =>
      'Conectado. Seus registros são sincronizados com seus outros dispositivos.';

  @override
  String get accountNone =>
      'Sem conta.Tudo funciona e tudo permanece neste telefone.Adicione um apenas se quiser um segundo dispositivo ou um caminho de volta depois de perder este.';

  @override
  String get accountCreate => 'Crie uma conta';

  @override
  String get accountCreateDetail =>
      'Passkey, Apple, Google ou um link de e-mail.Sem senhas.';

  @override
  String get accountCreateUnavailable =>
      'Ainda não disponível nesta versão.Tudo funciona sem ele - seus dados ficam neste telefone.';

  @override
  String get accountSignOut => 'Sair';

  @override
  String get accountSignOutDetail =>
      'Mantém todos os registros neste telefone.';

  @override
  String get accountExport => 'Exporta meus dados';

  @override
  String get accountExportDetail =>
      'Cada linha que este aplicativo contém, como JSON.';

  @override
  String get accountManage => 'Gerenciar assinatura';

  @override
  String get accountManageDetail =>
      'Abre a loja.O cancelamento é feito lá, não aqui.';

  @override
  String get accountDelete => 'Exclua tudo';

  @override
  String get accountDeleteDetail =>
      'Conta e todos os dados locais.Exporte primeiro - isso é final.';

  @override
  String get accountSignedInToast => 'Conectado. Nada foi movido.';

  @override
  String get accountOffline =>
      'Sem conexão.Enquanto isso, seus dados estão seguros aqui e nada foi alterado.';

  @override
  String get accountFailed => 'Isso não foi concluído.Nada foi alterado.';

  @override
  String get deleteAllTitle => 'Excluir tudo?';

  @override
  String get deleteAllBody =>
      'Cada registro, seu perfil de van e sua conta.Isso não pode ser desfeito e leva até 30 dias para ser concluído do nosso lado.';

  @override
  String get coldTitle => 'Quantos dias até você ter que se mudar?';

  @override
  String get coldBody =>
      'A maioria dos moradores de vans adivinha.Você está prestes a saber.';

  @override
  String get coldCta => 'Configure minha van';

  @override
  String get coldCtaHint => 'Três perguntas, depois seu número';

  @override
  String get coldFootnote => 'Cerca de um minuto · sem conta, sem cartão';

  @override
  String get onboardingContinue => 'Continuar';

  @override
  String get onboardingBack => 'Voltar';

  @override
  String get onboardingReviewEyebrow => 'REVIEW';

  @override
  String onboardingStepEyebrow(int step, int total) {
    return 'ETAPA $step / $total';
  }

  @override
  String get onboardingReviewSpoken => 'Revise suas respostas';

  @override
  String onboardingStepSpoken(int step, int total) {
    return 'Etapa $step de $total';
  }

  @override
  String onboardingAnnouncement(String step, String title) {
    return '$step.$title';
  }

  @override
  String get rigTitle => 'Qual van?';

  @override
  String get rigSubtitle =>
      'Escolha seu veículo básico - já sabemos suas especificações.';

  @override
  String get rigSearchLabel => 'Pesquise vans por marca ou modelo';

  @override
  String get rigSearchHint => 'Pesquise vans';

  @override
  String get rigNoMatches =>
      'Nenhuma van com esse nome.Insira suas especificações manualmente abaixo - quatro números na placa da porta e nós os trataremos como dados de fábrica.';

  @override
  String rigRowSemantic(String name, String sub, int position, int total) {
    return '$name, $sub.$position de $total';
  }

  @override
  String get rigManualFigures =>
      'seus números - compare-os com seu V5C ou título';

  @override
  String get rigFactoryData => 'confirmado a partir dos dados de fábrica';

  @override
  String rigPayloadLine(String payload, String gvwr) {
    return '$payload de carga útil · GVWR $gvwr';
  }

  @override
  String get rigContinueHintDisabled => 'Escolha uma van primeiro';

  @override
  String get rigContinueHint => 'Vai para seus sistemas';

  @override
  String get rigFieldWheelbase => 'distância entre eixos(mm)';

  @override
  String get rigFieldRoof => 'altura do teto (mm)';

  @override
  String get rigFieldKerb => 'peso do meio-fio (kg)';

  @override
  String get rigFieldGvwr => 'GVWR (kg)';

  @override
  String get rigManualName => 'Minha van';

  @override
  String get rigManualSub => 'inserida manualmente';

  @override
  String get rigUseTheseSpecs => 'Use estas especificações';

  @override
  String get rigSpecsSaved =>
      'Especificações salvas - tratadas como dados de fábrica a partir de agora.';

  @override
  String rigErrorMissing(String field) {
    return 'Insira um $field.';
  }

  @override
  String rigErrorRange(String field, int min, int max, String unit) {
    return '$field deve estar entre $min e $max$unit.';
  }

  @override
  String get rigErrorPayload =>
      'GVWR deve ser maior que o peso total - caso contrário, a carga útil é zero ou negativa.';

  @override
  String get rigFieldNameWheelbase => 'distância entre eixos';

  @override
  String get rigFieldNameRoof => 'altura do teto';

  @override
  String get rigFieldNameKerb => 'peso do meio-fio';

  @override
  String get rigFieldNameGvwr => 'GVWR';

  @override
  String get systemsTitle => 'Seus sistemas';

  @override
  String systemsSubtitle(String rig) {
    return 'Os padrões são típicos para uma construção $rig.Ajuste ao seu.';
  }

  @override
  String get systemsContinueHint => 'Vai para quem está a bordo';

  @override
  String systemsUnitsLabel(String units) {
    return '$units unidades';
  }

  @override
  String get systemsWeightTitle => 'Peso, tudo cheio';

  @override
  String systemsWeightValue(String total, String limit) {
    return '$total de $limit';
  }

  @override
  String get systemsWeightNote =>
      'Estimado a partir de seus números mais uma conversão típica.Nada aqui impede você de construí-lo.';

  @override
  String get systemsFreshWater => 'Água doce';

  @override
  String get systemsFreshWaterSemantic => 'Capacidade de água doce';

  @override
  String get systemsGreyTank => 'Tanque cinza';

  @override
  String get systemsGreyTankSemantic => 'Capacidade do tanque cinza';

  @override
  String get systemsGreyCassette => 'Cassete';

  @override
  String get systemsGreyBlack => 'Tanque preto';

  @override
  String get systemsGreyNone => 'Nenhum';

  @override
  String get systemsBattery => 'Bateria de lazer';

  @override
  String get systemsBatterySemantic => 'Capacidade da bateria de lazer';

  @override
  String systemsBatteryAh(String ah) {
    return '$ah Ah';
  }

  @override
  String systemsBatteryAmpHours(String ah) {
    return '$ah amphoras';
  }

  @override
  String get systemsChemLifepo4 => 'LiFePO₄';

  @override
  String get systemsChemAgm => 'AGM';

  @override
  String get systemsChemLead => 'Lead-acid';

  @override
  String systemsChemNoteLifepo4(String usable) {
    return 'LiFePO₄ fornece ~90% disso - $usable Ah utilizável.';
  }

  @override
  String systemsChemNoteAgm(String usable) {
    return 'AGM fornece ~50% disso - $usable Ah utilizável.';
  }

  @override
  String get systemsChemNoteLead =>
      'O chumbo-ácido fornece a você~ 50% e odeia ciclos profundos.';

  @override
  String get systemsSolar => 'Matriz solar';

  @override
  String get systemsSolarSemantic => 'Tamanho da matriz solar';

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
      other: '$count garrafas',
      one: '1 garrafa',
    );
    return '$_temp0';
  }

  @override
  String get systemsHeaterLabel => 'Combustível do aquecedor';

  @override
  String get systemsHeaterDiesel => 'Diesel';

  @override
  String get systemsHeaterPropane => 'Propano';

  @override
  String get systemsHeaterNote =>
      'Um aquecedor a diesel ainda consome energia para seu ventilador - ele simplesmente nunca toca em suas garrafas.';

  @override
  String get widgetPromptEyebrow => 'SEU NÚMERO, FORA DOAPP';

  @override
  String get widgetPromptTitle => 'Coloque-o em sua tela inicial.';

  @override
  String get widgetPromptIos =>
      'Toque e segure sua tela inicial, toque em Editar e em Adicionar widget - e pesquise por Vantera.';

  @override
  String get widgetPromptAndroid =>
      'Toque e segure sua tela inicial, toque em Widgets e encontre Vantera.';

  @override
  String get widgetPromptDismiss => 'Entendi';

  @override
  String get payoffEyebrow => 'SEUS NÍVEIS REAIS';

  @override
  String payoffChange(String from, String to) {
    return '$from →$to';
  }

  @override
  String get payoffBody =>
      'Esse é o plano de hoje nos níveis que você acabou de registrar, em vez de tanques cheios.O restante ainda é considerado completo até que você os registre.';

  @override
  String get heroDeltaYesterday => 'DESDE ONTEM';

  @override
  String heroDeltaDaysAgo(int days) {
    return 'DESDE $days DIAS ATRÁS';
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
    return '$resource é o que decide hoje.';
  }

  @override
  String get heroDeltaHint => 'Abre seu sete diasplan';

  @override
  String get crewTitle => 'Quem está a bordo?';

  @override
  String get crewSubtitle => 'Escala de água e energia com as pessoas.';

  @override
  String get crewSolo => 'Só eu';

  @override
  String get crewDuo => 'Dois de nós';

  @override
  String get crewKids => 'Dois + crianças';

  @override
  String get crewDog => '+ cachorro';

  @override
  String get crewDogLabel => 'Viajando com um cachorro';

  @override
  String get crewContinueHint => 'Vai para suas respostas, para verificar';

  @override
  String get summaryTitle => 'Verifique isso.';

  @override
  String get summarySubtitle =>
      'Toque em qualquer coisa para alterá-lo.O número é tão bom quanto este.';

  @override
  String get summaryVan => 'Van';

  @override
  String get summaryNotChosen => 'Não escolhido';

  @override
  String summaryGreyValue(String size, String type) {
    return '$size · $type';
  }

  @override
  String get summaryBattery => 'Bateria';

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
      'O peso não altera seus dias fora da rede - ele muda se você é legal.';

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
  String get summaryGuessEyebrow => 'ANTES DE CONTARMOS';

  @override
  String get summaryGuessQuestion => 'Quantos dias você acha que duraria?';

  @override
  String get summaryGuessNote =>
      'Nenhuma resposta errada - só queremos seu instinto primeiro.';

  @override
  String get summaryGuessTwoDays => '2 dias';

  @override
  String get summaryGuessFourDays => '4 dias';

  @override
  String get summaryGuessWeek => 'uma semana';

  @override
  String get summaryGuessWeekOrMore => 'uma semana ou mais';

  @override
  String get summaryGuessWeekLabel => 'Asemana';

  @override
  String get summaryGuessLongerLabel => 'Mais';

  @override
  String get summaryCtaDisabled => 'Escolha um palpite acima';

  @override
  String get summaryCta => 'Mostre-me o número';

  @override
  String get summaryCompleteFailed => 'Isso não salvou.Tente novamente.';

  @override
  String get locationBackTooltip => 'Voltar ao seu número';

  @override
  String get locationPrivacy =>
      'Nada foi carregado.Sua posição nunca sai do telefone.';

  @override
  String get locationOpenDeviceSettings =>
      'Abra as configurações do dispositivo';

  @override
  String get locationOpenAppSettings => 'Abra as configurações do aplicativo';

  @override
  String get locationFinding => 'Encontrando você…';

  @override
  String get locationAllow => 'Permitir localização';

  @override
  String get locationTryAgain => 'Tente novamente';

  @override
  String get locationNotNow => 'Agora não';

  @override
  String get locationContinueWithout => 'Continue sem ele';

  @override
  String get locationAskTitle =>
      'Precisamos da sua localização para uma coisa: luz solar.';

  @override
  String get locationAskBody =>
      'O rendimento solar muda enormemente de acordo com a latitude e a estação.Sem ele, estaríamos adivinhando seu poder.';

  @override
  String get locationGrantedTitle => 'Entendi.';

  @override
  String get locationGrantedBody =>
      'Seus números solares agora usam o sol onde você realmente está.';

  @override
  String get locationApproximateDetail =>
      'Seu telefone nos deu uma posição aproximada, que é tudo que um modelo solar precisa - a latitude até os quilômetros mais próximos é muito melhor do que a própria previsão.';

  @override
  String get locationDeniedTitle => 'Sem problemas - tudo ainda funciona.';

  @override
  String get locationDeniedBody =>
      'Solar volta a um típicodia da estação baixa, que é quase certo na maior parte do ano e conservador no inverno.';

  @override
  String get locationDeniedDetail =>
      'Você pode ativar a localização mais tarde nas configurações, e o número ficará mais nítido no momento em que você fizer isso.';

  @override
  String get locationBlockedTitle =>
      'A localização está bloqueada para este aplicativo.';

  @override
  String get locationBlockedBody =>
      'Seu telefone não mostrará a caixa de diálogo de permissão novamente - ela deve ser alterada em Configurações.';

  @override
  String get locationBlockedDetail =>
      'Continue sem ela, se preferir.Solar volta para um dia típico de estação baixa e todo o resto não é afetado.';

  @override
  String get locationServiceOffTitle =>
      'Os serviços de localização estão desativados.';

  @override
  String get locationServiceOffBody =>
      'Essa é uma opção para todo o dispositivo, não uma permissão de aplicativo - nenhum aplicativo pode ver onde você está até que seja ligado novamente.';

  @override
  String get locationServiceOffDetail =>
      'Continue sem ele, se preferir.Solar volta a um dia típico de estação baixa.';

  @override
  String get locationNoFixTitle => 'Não foi possível consertar.';

  @override
  String get locationNoFixBody =>
      'A permissão foi concedida, mas seu telefone não está em posição no momento - geralmente em ambientes internos, subterrâneos ou em uma partida a frio.';

  @override
  String get locationNoFixDetail =>
      'Tente novamente ou continue: iremos buscá-lo na próxima vez que você abrir o aplicativo em algum lugar com vista para o céu.';

  @override
  String get keepMyNumberLive => 'Inicie meu teste gratuito';

  @override
  String get explainTitle => 'A aritmética';

  @override
  String get explainSubtitle =>
      'Mostramos nosso trabalho.Você verificaria de qualquer maneira.';

  @override
  String get explainEstimates =>
      'Estas são estimativas de sua configuração.Registre seus preenchimentos e isso será específico para você - seis em cada dez vans estão dentro de 8% no quinto preenchimento e cinco em seis após seis semanas.';

  @override
  String get explainWhyThisOne => 'POR QUE ESTE';

  @override
  String explainBinding(String binding) {
    return 'Cada um deles divide a capacidade por uma taxa.$binding dá a menor resposta, então é o seu limite.';
  }

  @override
  String explainCloseCall(String names) {
    return 'Cada um deles divide uma capacidade por uma taxa.$names pousam dentro da margem um do outro, então não vamos fingir que sabemos qual deles você acertou primeiro.Registrar alguns preenchimentos os separa.';
  }

  @override
  String explainHeadroom(String resource, String duration, String days) {
    return 'O próximo é $resource em $duration - $days dias de espaço livre que você não está usando.';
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
    return 'entre $low e $high';
  }

  @override
  String get revealYourAutonomy => 'VOCÊ PODE FICAR DE FORA';

  @override
  String revealYouSaid(String guess) {
    return 'VOCÊ DISSE $guess';
  }

  @override
  String revealHeroSemantic(String duration) {
    return 'Você pode ficar de fora $duration';
  }

  @override
  String revealGapMore(String delta) {
    return 'Isso é $delta mais do que você pensava.';
  }

  @override
  String revealGapLess(String delta) {
    return 'Isso é$delta menos do que você pensava.';
  }

  @override
  String revealGapAtLeastMore(String delta) {
    return 'Isso é pelo menos $delta mais do que você pensava.';
  }

  @override
  String revealGapAtLeastLess(String delta) {
    return 'Isso é pelo menos $delta menos do que você pensava.';
  }

  @override
  String horizonUntil(String weekday) {
    return 'Você está bem até $weekday.';
  }

  @override
  String get horizonTodayMorning => 'Você seca esta manhã.';

  @override
  String get horizonTodayAfternoon => 'Você seca esta tarde.';

  @override
  String get horizonTodayEvening => 'Você seca esta noite.';

  @override
  String get horizonTodayNight => 'Você seca esta noite.';

  @override
  String get horizonTomorrowMorning => 'Você seca amanhã de manhã.';

  @override
  String get horizonTomorrowAfternoon => 'Você seca amanhã à tarde.';

  @override
  String get horizonTomorrowEvening => 'Você seca amanhã à noite.';

  @override
  String get horizonTomorrowNight => 'Você seca amanhã à noite.';

  @override
  String get horizonBeyond =>
      'Mais de uma semana fora.Vamos restringi-lo conforme a previsão chega.';

  @override
  String get revealSharpenSolar => 'Afie meu solar';

  @override
  String get revealSkip => 'Pule para o resultado';

  @override
  String get revealWhatWouldFixIt => 'O que me daria mais tempo?';

  @override
  String get revealWhatWouldFixItHint =>
      'Mova sua construção e observe o número seguir';

  @override
  String get tuneTitle => 'O que lhe daria mais tempo?';

  @override
  String get tuneSubtitle => 'Mova qualquer coisa.O número segue.';

  @override
  String get tuneDisclaimer =>
      'Nada aqui muda sua construção - é a mesma corrida aritmética contra uma van que você poderia ter.';

  @override
  String get tuneHowWeGotThis => 'Como conseguimos isso';

  @override
  String get tuneFreshWater => 'Água doce';

  @override
  String get tuneGreyWater => 'Água cinza';

  @override
  String get tuneGreyTank => 'Tanque cinza';

  @override
  String get tunePropaneBottles => 'Garrafas de propano';

  @override
  String get tuneSolar => 'Solar';

  @override
  String get tuneBattery => 'Bateria';

  @override
  String tuneWatts(String value) {
    return '$value W';
  }

  @override
  String tuneAmpHours(String value) {
    return '$value Ah';
  }

  @override
  String get confirmedTitle => 'Você está dentro. A avaliação começou.';

  @override
  String get confirmedTrialEndsPrefix => 'Sua avaliação termina em';

  @override
  String get confirmedRemindSuffix =>
      '.Cancele a qualquer momento nas configurações de assinatura da sua loja.';

  @override
  String get confirmedLogFirstPrefix =>
      'Uma coisa a fazer primeiro: registre seu nível de água atual.Isso é o que transforma nossa estimativa em';

  @override
  String get confirmedYour => 'seu';

  @override
  String get confirmedNumberSuffix => 'número.';

  @override
  String get confirmedLogMyLevels => 'Registre meus níveis';

  @override
  String get confirmedLater => 'Farei isso mais tarde';

  @override
  String get logActionFillWater => 'Água doce cheia';

  @override
  String get logActionDumpGrey => 'Cinza despejado';

  @override
  String get logActionFillPropane => 'Propano reabastecido';

  @override
  String get logActionShorePower => 'Energia em terra';

  @override
  String get logConfirmFillWater => 'Água doceregistrado.';

  @override
  String get logConfirmDumpGrey => 'Despejo cinza registrado.';

  @override
  String get logConfirmFillPropane => 'Propano registrado.';

  @override
  String get logConfirmShorePower => 'Energia de costa registrada.';

  @override
  String get logFullHintWater => 'preenchido até o topo';

  @override
  String get logFullHintGrey => 'esvaziado completamente';

  @override
  String get logFullHintPropane => 'garrafas cheias';

  @override
  String get logFullHintPower => 'bateria totalmente cheia';

  @override
  String get logModeFilledUp => 'Cheio';

  @override
  String get logModeEmptied => 'Esvaziado';

  @override
  String get logModeAdded => 'Adicionado';

  @override
  String get logModeDumped => 'Despejado';

  @override
  String get logModeTankReads => 'Leituras do tanque';

  @override
  String get logIt => 'Logit';

  @override
  String get logStepLess => 'Menos';

  @override
  String get logStepMore => 'Mais';

  @override
  String get logExactTitle => 'Valor exato';

  @override
  String get logExactHint => 'Insira um valor exato';

  @override
  String logExactRange(String min, String max) {
    return 'Insira um número entre $min e $max';
  }

  @override
  String logLevelSemantic(String action) {
    return '$action nível';
  }

  @override
  String logPercentSemantic(int percent) {
    return '$percent por cento';
  }

  @override
  String logAmountSemantic(String action, String amount) {
    return '$action,$amount';
  }

  @override
  String get modelShiftEyebrow => 'MODELO MATURADO';

  @override
  String modelShiftLead(String noun) {
    return 'Seu $noun real é';
  }

  @override
  String modelShiftRate(String rate) {
    return '$rate/dia';
  }

  @override
  String modelShiftMiddle(String prior) {
    return ', não o $prior que assumimos.Seu número';
  }

  @override
  String modelShiftGain(String days, String direction) {
    return 'acaba de ter $days dias $direction';
  }

  @override
  String get modelShiftLonger => 'mais';

  @override
  String get modelShiftShorter => 'mais curto';

  @override
  String get modelShiftBody =>
      'Temos dados suficientes.Mudando das estimativas para o consumo real.';

  @override
  String get modelShiftNounWater => 'uso de água';

  @override
  String get modelShiftNounGrey => 'produção de água cinza';

  @override
  String get modelShiftNounPower => 'consumo de energia';

  @override
  String get modelShiftNounPropane => 'uso de propano';

  @override
  String get analyticsTitle => 'Ajude a melhorar o aplicativo';

  @override
  String get analyticsBody =>
      'Desligado por padrão.Ativá-lo envia quais telas você alcançou e aproximadamente até onde sua configuração o leva, em bandas, em vez de números exatos.Nunca a sua posição, nunca os seus registos, nunca nada que identifique você ou a sua carrinha.Você pode desligá-lo novamente a qualquer momento.';

  @override
  String get buildTitle => 'Sua compilação';

  @override
  String get buildSubtitle => 'Mova qualquer coisa.O número segue.';

  @override
  String get buildFreshWater => 'Água doce';

  @override
  String get buildGreyWater => 'Água cinza';

  @override
  String get buildBattery => 'Bateria';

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
  String get buildCrew => 'Tripulação';

  @override
  String get buildCrewSolo => 'Solo';

  @override
  String get buildCrewTwo => 'Dois';

  @override
  String get buildCrewTwoKids => 'Dois + filhos';

  @override
  String get buildSave => 'Salvar na minha construção';

  @override
  String get buildDiscard => 'Descartar';

  @override
  String get buildShare => 'Compartilhe minha configuração';

  @override
  String get shareEmpty =>
      'Calculando quanto tempo minha van dura fora da rede.';

  @override
  String shareFresh(String amount) {
    return '$amount fresco';
  }

  @override
  String shareGrey(String amount) {
    return '${amount}cinza';
  }

  @override
  String shareSolar(String watts) {
    return '$watts W solar';
  }

  @override
  String get buildOfflineMaps => 'Mapas e armazenamento off-line';

  @override
  String get buildSubscription => 'Assinatura';

  @override
  String get buildDiagnostics => 'Diagnósticos';

  @override
  String get notifyHeading => 'NOTIFICAÇÕES';

  @override
  String get notifyVanLabel => 'Sua van';

  @override
  String get notifyVanDetail =>
      'Tanques, energia e previsão - somente quando algo está prestes a mudar o que você pode fazer.Deu certo nesse telefone, então eles chegam sem sinal.';

  @override
  String get notifySilent => 'Desligado.Não notificaremos você sobre nada.';

  @override
  String notifyQuietHours(String from, String until, int cap) {
    return 'Nada é enviado entre $from:00 e $until:00, e nunca mais do que $cap em uma semana.Desligue ambos e não diremos nada.';
  }

  @override
  String get notifyOngoingLabel => 'Mantenha o número na sombra';

  @override
  String get notifyOngoingDetail =>
      'Uma notificação silenciosa e permanente mostrando quanto tempo resta.Nunca faz barulho e nunca conta para o limite semanal.';

  @override
  String get notifyObserveLabel => 'Deixe o aplicativo avisar onde estou';

  @override
  String get notifyObserveDetail =>
      'Uma posição corrigida cada vez que você abrir o aplicativo, usada para calcular em quais dias você dirigiu.Nada é enviado para lugar nenhum.';

  @override
  String get notifyOffWhat =>
      'As notificações estão desativadas para o Vantera.';

  @override
  String get notifyOffKnown =>
      'Nada chegará até que você as ative novamente - todo o resto no aplicativo não é afetado.';

  @override
  String get notifyOpenSettings => 'Abra as configurações de notificação';

  @override
  String get whatIfWouldBe => 'SERIA';

  @override
  String whatIfNoChange(String resource) {
    return 'Não o move - $resource ainda termina primeiro.';
  }

  @override
  String whatIfLimit(String resource, String days) {
    return '$resourceé o limite · $days';
  }

  @override
  String get factCost => 'Custo';

  @override
  String get factAccess => 'Acesso';

  @override
  String get factFitting => 'Ajuste';

  @override
  String get factWaterPressure => 'Pressão da água';

  @override
  String get factOperator => 'Operador';

  @override
  String get factHeightBarrier => 'Barreira de altura';

  @override
  String get factNotKnown => 'Não conhecido';

  @override
  String get disagreementTitle => 'Relatórios discordam';

  @override
  String disagreementCount(int count, String verdict) {
    return '$count ×$verdict';
  }

  @override
  String disagreementBodyNoConsensus(String counts) {
    return '$counts.Nada aqui está resolvido.';
  }

  @override
  String disagreementBody(String counts, String verdict) {
    return '$counts.Nada aqui está resolvido – o relatório mais recente dizia $verdict.';
  }

  @override
  String get verdictWorking => 'working';

  @override
  String get verdictBlocked => 'bloqueado';

  @override
  String get verdictClosed => 'fechado definitivamente';

  @override
  String get verdictPriceChanged => 'preço alterado';

  @override
  String get verdictBarrierWrong => 'altura da barreira errada';

  @override
  String get verdictMoved => 'movido';

  @override
  String get verdictBroken => 'quebrado';

  @override
  String get reportSheetTitle => 'O que há de errado?';

  @override
  String get reportSheetNoteHint => 'Mais alguma coisa?(opcional)';

  @override
  String get reportSheetTakePhoto => 'Tire uma foto';

  @override
  String get reportSheetChoosePhoto => 'Escolher na biblioteca';

  @override
  String get photoDeniedTitle => 'O acesso está desativado';

  @override
  String get photoDeniedBody =>
      'Vantera precisa de acesso para anexar uma foto ao seu relatório.Você pode ativá-lo nas configurações do seu telefone para este aplicativo - as fotos ainda permanecem neste telefone.';

  @override
  String get reportSheetPhotoAttached => 'Foto anexada · remover';

  @override
  String get reportSheetSubmit => 'Enviar relatório';

  @override
  String reportSheetPhotoRejected(String reason) {
    return 'Foto não utilizável: $reason';
  }

  @override
  String get reportSheetThanks => 'Denunciada - obrigado';

  @override
  String get reportSheetRateLimited =>
      'São muitos relatórios.Tente novamente em breve.';

  @override
  String get detailOwnPhotoNote =>
      'Sua foto.Armazenado neste telefone, não compartilhado.';

  @override
  String get detailPhotoMissing =>
      'Your photo for this stop is no longer on this phone. Take a new one below to attach it again.';

  @override
  String get directions => 'Instruções';

  @override
  String get details => 'Detalhes';

  @override
  String get detailConfirm => 'Confirmar';

  @override
  String get detailConfirmed => 'Confirmado';

  @override
  String get detailReportProblem => 'Informar um problema';

  @override
  String get detailConfirmThanks => 'Confirmado — obrigado';

  @override
  String get detailConfirmFailed => 'Isso não foi salvo.Tente novamente.';

  @override
  String get detailLoadFailedTitle => 'Não foi possível carregar esta parada';

  @override
  String get detailLoadFailedBody =>
      'A leitura falhou – a parada ainda pode estar neste telefone.Volte e tente novamente.';

  @override
  String get detailConfirmRateLimited =>
      'São muitas confirmações.Tente novamente em breve.';

  @override
  String noMapsApp(String coordinate) {
    return 'Nenhum aplicativo de mapas — $coordinate';
  }

  @override
  String noMapsAppCopied(String coordinate) {
    return 'Nenhum aplicativo de mapas — $coordinate copiado';
  }

  @override
  String get detailAttribution =>
      'Dados © contribuidores do OpenStreetMap, ODbL.Os relatos da comunidade são de pessoas que estiveram aqui.';

  @override
  String get detailMissingTitle => 'Parada não baixada';

  @override
  String get detailMissingBody =>
      'Esta parada não está em nenhuma região deste telefone.Baixe a região em que está e estará aqui, sem sinal.';

  @override
  String get nearestWater => 'Água doce mais próxima';

  @override
  String get nearestGrey => 'Lixo cinza mais próximo';

  @override
  String get nearestPropane => 'Propano mais próximo';

  @override
  String get nearestHookup => 'Conexão mais próxima';

  @override
  String get nearestNoLocation =>
      'Adicione sua localização para ver paradas perto de você';

  @override
  String get nearestNoStops =>
      'Ainda não há paradas armazenadas em cache para esta área';

  @override
  String nearestBest(String name, int minutes) {
    return '$name ·Desvio de $minutes minutos';
  }

  @override
  String get listEmptyNoLocationTitle => 'Nenhuma localização ainda';

  @override
  String get listEmptyNoLocationBody =>
      'As paradas são classificadas de acordo com a distância que elas levam você para fora de sua rota, então isso precisa saber onde você está.';

  @override
  String get listEmptyNoTilesTitle => 'Nenhum mapa nesta compilação';

  @override
  String get listEmptyNoTilesBody =>
      'Esta compilação não tem origem de bloco configurada, então as paradas podem ser listadas, mas não desenhadas.A classificação ainda funciona.';

  @override
  String get listEmptyNoDataTitle => 'Nada baixado aqui';

  @override
  String listSemanticDetour(int minutes) {
    return '$minutes desvio de minuto';
  }

  @override
  String get listSemanticEstimated => 'estimado';

  @override
  String listSemanticKilometres(int km) {
    return '$km quilômetros de distância';
  }

  @override
  String listSemanticDistance(String distance) {
    return '$distance de distância';
  }

  @override
  String get listSemanticBlocked => 'relatado como bloqueado';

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
    return 'Bloqueado relatado $ago';
  }

  @override
  String freshnessVans(int count, String ago) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Confirmado por $count vans · último $ago',
      one: 'Confirmado por 1 van · $ago',
    );
    return '$_temp0';
  }

  @override
  String freshnessConfirmed(String ago) {
    return 'Última confirmação$ago';
  }

  @override
  String agoMonths(int count) {
    return '$count meses atrás';
  }

  @override
  String agoWeeks(int count) {
    return '$count semanas atrás';
  }

  @override
  String agoDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dias atrás',
      one: '1 dia atrás',
    );
    return '$_temp0';
  }

  @override
  String agoHours(int count) {
    return '$count h atrás';
  }

  @override
  String get agoJustNow => 'agora mesmo';

  @override
  String cardDetour(int minutes) {
    return '$minutes desvio min';
  }

  @override
  String cardDetourEstimated(int minutes) {
    return '~$minutes desvio min, estimado';
  }

  @override
  String get chipPotableWater => 'Água potável';

  @override
  String get chipBlack => 'Preto';

  @override
  String get chipLpg => 'LPG';

  @override
  String get chipShorePower => 'Energia da costa';

  @override
  String chipHeightLimit(String height) {
    return '${height}limite';
  }

  @override
  String get chipHeightUnknown => 'Altura desconhecida';

  @override
  String get back => 'Voltar';

  @override
  String get forecastTitle => 'Próximos 7 dias';

  @override
  String get forecastPlanEyebrow => 'O PLANO';

  @override
  String get forecastEmpty =>
      'Nenhum plano pode ser traçado ainda - registre um nível ou dois e volte.';

  @override
  String get forecastLive => 'Previsão ao vivo.';

  @override
  String forecastLiveKnown(String age) {
    return 'Atualizado $age.';
  }

  @override
  String get forecastCached => 'Em Cacheprevisão.';

  @override
  String forecastCachedKnown(String age) {
    return 'Última atualização $age — sem conexão desde.';
  }

  @override
  String get forecastClimatology => 'Nenhuma previsão para parte desta semana.';

  @override
  String get forecastClimatologyKnown =>
      'Usando a média sazonal de onde você está.';

  @override
  String get today => 'Hoje';

  @override
  String get tomorrow => 'Amanhã';

  @override
  String forecastDaySemantic(
    String when,
    String limitedBy,
    String remaining,
    String weather,
  ) {
    return '$when, limitado por $limitedBy, $remaining à esquerda, $weather';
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
  String get rungForecast => 'previsão';

  @override
  String get rungCached => 'em cache';

  @override
  String get rungSeasonal => 'sazonal';

  @override
  String get rungNoData => 'sem dados';

  @override
  String get spokenFreshWater => 'água doce';

  @override
  String get spokenGreyWater => 'água cinza';

  @override
  String get spokenPower => 'potência';

  @override
  String get spokenPropane => 'propano';

  @override
  String get spokenBattery => 'oa bateria';

  @override
  String whyRunsOutFirst(String resource) {
    return '$resource esgota-se primeiro neste dia.';
  }

  @override
  String whyRange(String low, String high, String basis) {
    return 'Entre $low e $high neste ritmo - $basis.';
  }

  @override
  String get whyBasisToday => 'o clima de hoje é o mais conhecido';

  @override
  String whyBasisDay(int day) {
    return 'dia $day da previsão';
  }

  @override
  String caveatAssumingFull(String resources) {
    return 'Assumindo tanques cheios - nada registrado para $resources ainda.Registre um nível e este plano se tornará uma medida em vez de uma suposição.';
  }

  @override
  String caveatList(String items, String last) {
    return '$items e $last';
  }

  @override
  String get diagnosticsTitle => 'Diagnóstico';

  @override
  String get clockSkewWhat => 'O relógio do seu telefone mudou.';

  @override
  String clockSkewKnown(String duration) {
    return 'Alguns de seus registros têm datas de $duration no futuro, portanto, os horários no aplicativo podem estar errados até que ele seja atualizado.Seus níveis e totais não são afetados.';
  }

  @override
  String durationDays(int count) {
    return '$count dias';
  }

  @override
  String durationHours(int count) {
    return '$count horas';
  }

  @override
  String get diagnosticsRecentErrors => 'ERROS RECENTES';

  @override
  String get diagnosticsNoErrors => 'Nada deu errado nesta sessão.';

  @override
  String get diagnosticsBreadcrumbs => 'BREADCRUBS';

  @override
  String get diagnosticsNoBreadcrumbs => 'Nada registrado ainda.';

  @override
  String get diagnosticsExport => 'Suporte de exportaçãobundle';

  @override
  String get diagnosticsExportHint =>
      'Abre a planilha de compartilhamento com um arquivo de relatório.Ele não contém dados de localização.';

  @override
  String get diagnosticsExportNoDb =>
      'Nada para exportar — o banco de dados não pôde ser aberto nesta inicialização.';

  @override
  String get diagnosticsExportFailed =>
      'Não foi possível criar o pacote configurável.Tente novamente.';

  @override
  String get diagnosticsBundleNote =>
      'O pacote lista contagens, versões e mensagens de erro.Ele nunca contém suas posições, seu conteúdo de registro ou seu e-mail.';

  @override
  String get recent => 'RECENT';

  @override
  String get last14Days => 'ÚLTIMOS 14 DIAS';

  @override
  String get yourLog => 'Seu registro';

  @override
  String get worksOffline => 'funciona off-line · sincroniza mais tarde';

  @override
  String get opensAmountEntry => 'Abre entrada de valor';

  @override
  String get filterAll => 'Todos';

  @override
  String get filterFresh => 'Fresh';

  @override
  String get logEmptyFilteredTitle => 'Nada aqui ainda';

  @override
  String get logEmptyTitle => 'Nenhuma entrada ainda';

  @override
  String get logEmptyFilteredBody =>
      'Nada registrado para este recurso.Outros recursos podem ter entradas.';

  @override
  String get logEmptyBody =>
      'Seu número é uma estimativa de sua configuração até você registrar um preenchimento ou despejo.O primeiro é o que mais ensina o modelo.';

  @override
  String get logLoadFailedWhat => 'Seu log não pôde ser carregado.';

  @override
  String get logLoadFailedKnown =>
      'Suas entradas ainda estão salvas neste telefone - reinicie o aplicativo para tentar novamente.';

  @override
  String logReads(String amount) {
    return 'lê $amount';
  }

  @override
  String get logWaitingToSync => 'esperando para sincronizar';

  @override
  String get logRowFresh => 'Água doce';

  @override
  String get logRowGrey => 'Cinzaágua';

  @override
  String get logRowPropane => 'Propano';

  @override
  String get logRowPower => 'Power';

  @override
  String get undoFailed => 'Não foi possível restaurar essa entrada.';

  @override
  String get recentUnavailable =>
      'Não foi possível carregar as entradas recentes.Eles ainda estão salvos neste telefone.';

  @override
  String get resourceNoEntries => 'Ainda não há entradas para este recurso.';

  @override
  String get resourceMissingTitle => 'Não instalado';

  @override
  String resourceMissingBody(Object resource) {
    return 'Nenhum sistema $resource está configurado para esta van, então não há nada aqui para medir.';
  }

  @override
  String percentAccurate(int percent) {
    return '$percent% preciso';
  }

  @override
  String modelAccurateSemantic(int percent) {
    return 'modelo $percent por cento preciso';
  }

  @override
  String vsEstimate(String delta) {
    return '$delta% vs. est.';
  }

  @override
  String get chartCaptionMeasured =>
      'Barras são o que você usou.A linha tracejada é o que estimamos.';

  @override
  String get chartCaptionEstimated =>
      'Nada registrado nesta janela ainda - a linha tracejada é nossa estimativa para sua configuração.';

  @override
  String get confidenceEstimated => 'estimado a partir de sua configuração';

  @override
  String get confidenceLearning => 'aprendendo com seus registros';

  @override
  String get confidenceMeasured => 'medido a partir de seutoras';

  @override
  String get unitSpokenLitres => 'litros';

  @override
  String get unitSpokenGallons => 'galões';

  @override
  String get unitSpokenKilograms => 'quilogramas';

  @override
  String get unitSpokenPounds => 'libras';

  @override
  String get unitSpokenWattHours => 'watts-hora';

  @override
  String get breakdownShowers => 'chuveiros';

  @override
  String get breakdownDishes => 'pratos';

  @override
  String get breakdownDrinkingCooking => 'beber +cozinhar';

  @override
  String get breakdownHygiene => 'higiene';

  @override
  String get breakdownDog => 'cachorro';

  @override
  String get breakdownShowerDishesHygiene => 'chuveiro + louça + higiene';

  @override
  String get breakdownCaptured => 'capturado';

  @override
  String get breakdownGenerated => 'gerado';

  @override
  String get breakdownLoad => 'carga';

  @override
  String get breakdownSolar => 'solar';

  @override
  String get breakdownAlternator => 'alternador';

  @override
  String get breakdownFridge => 'geladeira';

  @override
  String get breakdownDevices => 'dispositivos';

  @override
  String get breakdownWaterPump => 'bomba de água';

  @override
  String get breakdownHeaterFan => 'ventilador do aquecedor';

  @override
  String get breakdownInverterIdle => 'inversorinativo';

  @override
  String get breakdownParasitic => 'parasitário';

  @override
  String get breakdownCooking => 'cozinhar';

  @override
  String get breakdownHeating => 'aquecimento';

  @override
  String get downloadsLoadFailedWhat =>
      'Seus downloads não puderam ser listados.';

  @override
  String get downloadsLoadFailedKnown =>
      'Os próprios mapas ainda estão neste telefone.';

  @override
  String get deleteRegionFailed =>
      'Não foi possível excluir esse download.Ainda está neste telefone.';

  @override
  String get nearestUnavailable =>
      'Não foi possível verificar as paradas próximas';

  @override
  String get stopsLoadFailed =>
      'Não foi possível carregar as paradas.Seus downloads ainda estão neste telefone.';

  @override
  String get reportSheetFailed =>
      'Não foi possível enviar o relatório.Sua nota e foto ainda estão aqui. Tente novamente.';

  @override
  String get reportSheetPhotoFailed => 'Não foi possível anexar a foto.';

  @override
  String get verdictOther => 'uma mudança';

  @override
  String get photoConsent =>
      'As fotos são armazenadas apenas neste telefone.As informações de localização e câmera são removidas antes que a foto seja salva e nada é carregado ou mostrado a mais ninguém.';

  @override
  String get dwellPromptArrived =>
      'Acomodado. Uma rápida verificação do tanque agora torna os próximos dias mais precisos.';

  @override
  String get dwellPromptDeparted =>
      'Em movimento novamente.O que você usou enquanto estava estacionado é a coisa mais útil que você pode nos dizer.';

  @override
  String get dwellPromptLogLevels => 'Níveis de registro';

  @override
  String get dwellPromptLogFillDump => 'Registre um preenchimento ou despejo';

  @override
  String get dwellPromptNotNow => 'Agora não';

  @override
  String get dwellPromptStopAsking => 'Pare de perguntar';

  @override
  String get dwellStopTitle => 'Parar esses check-ins?';

  @override
  String get dwellStopBody =>
      'O aplicativo irá parar de notar quando você estacionou e não sugerirá o login novamente.Você pode ativá-lo novamente a qualquer momento nas configurações de notificação da guia Construir.';

  @override
  String get dwellStopCancel => 'Mantenha-os';

  @override
  String get dwellStopDone =>
      'Os check-ins estão desativados.Ative-os novamente a qualquer momento na guia Construir.';

  @override
  String get dwellStopFailed =>
      'Não foi possível salvar.Os check-ins ainda estão em andamento.';

  @override
  String verdictCloseCall(String list) {
    return '$list acabam juntos.';
  }

  @override
  String get verdictCloseCallDetail =>
      'Eles estão dentro da margem desta estimativa - registre alguns preenchimentos e podemos diferenciá-los.';

  @override
  String get verdictGrey => 'A água cinza acaba primeiro.';

  @override
  String get verdictWater => 'A água doce acaba primeiro.';

  @override
  String get verdictPower => 'A energia acaba primeiro.';

  @override
  String get verdictPropane => 'O propano acabaprimeiro.';

  @override
  String get verdictNotPower =>
      'Sem energia.A maioria das pessoas entende isso errado.';

  @override
  String verdictPowerHeadroom(int days) {
    return 'Seu tanque cinza tem $days dias de espaço livre que você não está usando.';
  }

  @override
  String get verdictPowerNoHeadroom => 'Nada mais está impedindo você.';

  @override
  String get verdictPropaneDetail =>
      'Não é água - seus tanques duram mais que suas garrafas.';

  @override
  String get stripNow => 'Agora';

  @override
  String stripDaySemantic(String when, String resource) {
    return '$when, limitado por $resource';
  }

  @override
  String stripFlipTail(String resource) {
    return '.Em vez disso, $resource se torna seu limite.';
  }

  @override
  String stripFlipTailBecause(String because, String resource) {
    return '— $because.Em vez disso, $resource se torna seu limite.';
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
      'Nenhuma parada corresponde aos seus filtros';

  @override
  String listEmptyFilteredBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count paradas são baixadas por aqui, mas seus filtros escondem todas elas.',
      one: '1 parada foi baixada por aqui, mas seus filtros estão ocultosisso.',
    );
    return '$_temp0';
  }

  @override
  String get listClearFilters => 'Limpar filtros';

  @override
  String get mapRecentre => 'Centro na minha van';

  @override
  String get gateDiagnostics => 'Diagnóstico e suporte';

  @override
  String resourceLogCta(String resource) {
    return 'Log $resource';
  }

  @override
  String get logActionDumpBlack => 'Dumped preto';

  @override
  String get logConfirmDumpBlack => 'Despejo preto registrado.';

  @override
  String get logFullHintBlack => 'esvaziado completamente';

  @override
  String get logRowBlack => 'Água preta';

  @override
  String get logWhenEyebrow => 'WHEN';

  @override
  String get logWhenNow => 'Agora mesmo';

  @override
  String get logWhenHint => 'Alterar quando isso aconteceu';

  @override
  String get logWhenFuture =>
      'Escolha um momento no passado - uma entrada não pode ter acontecido depois de agora.';

  @override
  String logWhenSemantic(String when) {
    return 'Aconteceu $when';
  }

  @override
  String get recoveryVaultTitle => 'Começandofresco';

  @override
  String get recoveryVaultBody =>
      'Este dispositivo não conseguiu desbloquear o banco de dados anterior, então um novo foi iniciado.Nada foi excluído: o arquivo antigo foi mantido no armazenamento do aplicativo como vantera.sqlite.orphaned, e o suporte pode orientar você sobre como recuperá-lo.';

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
