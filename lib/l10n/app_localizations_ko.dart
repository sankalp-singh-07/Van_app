// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Korean (`ko`).
class LKo extends L {
  LKo([String locale = 'ko']) : super(locale);

  @override
  String get appTitle => 'Vantera';

  @override
  String get autonomyEyebrow => '오프그리드 지속';

  @override
  String lastUpdated(String date) {
    return 'paused · 마지막 업데이트 $date';
  }

  @override
  String get notUpdating => '일시 정지됨';

  @override
  String get logCtaEmpty => '아직 기록된 내용이 없습니다.채우기를 기록할 때까지의 추정치입니다.';

  @override
  String logCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 항목 기록됨 · 모델 정확도 향상',
      one: '1개의 항목 기록됨 · 모델 정확도 향상',
    );
    return '$_temp0';
  }

  @override
  String get logAFillOrDump => '채우기 또는 덤프 기록';

  @override
  String get sevenDayPlan => '7일 계획';

  @override
  String get sevenDayPlanHint => '전체 계획 열기';

  @override
  String get solarUnavailable => '태양 예보사용할 수 없습니다.';

  @override
  String get solarUnavailableKnown => '설정의 일반적인 출력량을 사용합니다.';

  @override
  String get syncedNoForecast => '동기화되었습니다.일조 예보는 아직 사용할 수 없습니다.';

  @override
  String failureOffline(String feature) {
    return '$feature은 오프라인으로 사용할 수 없습니다.';
  }

  @override
  String failureStorageFull(String feature) {
    return '휴대폰에 공간이 부족하여 $feature을(를) 저장할 수 없습니다.';
  }

  @override
  String failureClockSkew(String feature) {
    return '휴대폰의 시계가 변경되어 $feature이(가) 다시 계산되었습니다.';
  }

  @override
  String failurePermissionRevoked(String feature) {
    return '$feature에 꺼진 권한이 필요합니다.';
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
    return '$feature사용할 수 없습니다.';
  }

  @override
  String get retry => '재시도';

  @override
  String get online => '온라인';

  @override
  String offlineWith(String detail) {
    return '오프라인.$detail';
  }

  @override
  String get allSynced => '모두 동기화됨';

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
      other: '돌아온 것을 환영합니다 — $count 로그와 모델은 정확히 떠난 위치에 있습니다.그들.',
      one: '돌아온 것을 환영합니다 — 1 로그와 모델은 정확히 떠난 위치에 있습니다.',
    );
    return '$_temp0';
  }

  @override
  String paywallHeadline(String duration) {
    return '당신은 오늘 $duration에 있습니다.';
  }

  @override
  String get paywallPromise =>
      '그것은 날씨와 기록하는 모든 내용에 따라 움직입니다.Vantera는 이를 올바르게 유지하고 완전히 마르기 전에 정류장 이름을 지정합니다.';

  @override
  String get gateEyebrow => '구독자 전용';

  @override
  String get gateUnlock => 'See plans →';

  @override
  String get gateKeepsYourData =>
      '신규 가입자를 위한 무료 평가판입니다.언제든지 취소하십시오. 귀하의 기록은 어느 쪽이든 이 전화기에 남아 있습니다.';

  @override
  String get gateLogTitle => '여기서 번호가 귀하의 것이 됩니다.';

  @override
  String get gateLogBody =>
      '귀하가 기록하는 모든 채우기 및 덤프는 이 밴, 즉 샤워기, 냉장고 모델을 가르쳐줍니다.그것들이 없으면 우리는 다른 사람의 평균을 사용하고 있는 것입니다.';

  @override
  String get gateMapTitle => '당신이 이미 가고 있는 도로의 물, 덤프 및 프로판.';

  @override
  String get gateMapBody =>
      '당신의 밴이 실제로 이동하는 거리로 필터링되고 우회로 순위가 매겨진 정류장이 휴대폰에 저장됩니다. 따라서 지도는 신호 없이 계곡에서 계속 작동합니다.';

  @override
  String get gateBuildTitle => '사용하기 전에 밴을 교체하십시오.';

  @override
  String get gateBuildBody =>
      '탱크, 배터리 또는 어레이를 이동하고 날짜 응답을 확인하세요.— 실제 번호와 동일한 산술입니다.워크숍에서 알아보는 것보다 여기에서 알아보는 것이 더 저렴합니다.';

  @override
  String get gateForecastTitle => '소진되는 날을 알아보세요.사전에.';

  @override
  String get gateForecastBody =>
      '7일간의 태양, 날씨 및 자체 사용을 시간별로 시뮬레이션합니다.날짜, 소진된 항목, 먼저 정차해야 할 정류장의 이름이 지정됩니다.';

  @override
  String get gateHomeTitle => '번호가 실시간으로 표시됩니다.';

  @override
  String get gateHomeBody =>
      '그것이 흐릿한 뒤에 있는 여러분의 밴입니다. 탱크, 배터리, 현재 있는 날씨가 매일 다시 계산됩니다.그것은 진짜입니다.아직 실행되지 않았습니다.';

  @override
  String get gateResourceTitle => '하나의 탱크에 대한 전체 이야기입니다.';

  @override
  String get gateResourceBody =>
      '보유 내용, 실제로 사용하는 내용, 확신하는 정도, 기록한 모든 채우기에 대한 추세.';

  @override
  String get gateServiceTitle => '이 정류장에 대해 알려진 모든 것.';

  @override
  String get gateServiceBody =>
      '필요한 것, 비용, 마지막으로 작동하는 것을 발견한 시기, 실제로 경로에서 얼마나 멀리 떨어져 있는지.';

  @override
  String get gateRegionsTitle => '신호가 없는 곳에서 지도를 가져옵니다.';

  @override
  String get gateRegionsBody =>
      '지역 다운로드(타일, 정지 및 예측) 및 모든 화면이 계속 작동합니다.페리와 선로의 맨 끝에서.저장된 항목을 선택하고 비용을 확인하세요.';

  @override
  String get gateMyData => '내 데이터 내보내기 또는 삭제';

  @override
  String get accountTitle => '사용자 데이터';

  @override
  String get paywallClose => '닫기';

  @override
  String get paywallCloseHint =>
      '제안을 닫습니다.앱이 작업을 중단합니다.아무것도 삭제되지 않으며 여전히 모든 것을 내보낼 수 있습니다.';

  @override
  String guessGapTitle(String delta) {
    return '당신은 $delta 아웃되었습니다.';
  }

  @override
  String guessGap(String guess, String actual) {
    return '당신은 $guess을 추측했습니다.현재 $actual에 있습니다.그 격차는 충전을 기록할 때마다 줄어듭니다.';
  }

  @override
  String get tuneDiscoveryTitle => '이 문제는 직접 해결하셨습니다.';

  @override
  String tuneDiscovery(String control, String value, String duration) {
    return '$control($value)는 $duration(으)로 이동합니다.';
  }

  @override
  String get variantPersonal => '이것은 귀하의 밴 번호이지 경험 법칙이 아닙니다.';

  @override
  String get variantLoss =>
      '구독이 없으면 스크린샷입니다. 중단하는 날 정지됩니다.어느 쪽이든 로그는 그대로 유지됩니다.';

  @override
  String get variantSocial => '채우기를 기록할 때마다 로그가 더 선명해집니다.평균은 결코 그렇지 않습니다.';

  @override
  String calibrationFills(int count, String resource) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 더 많은 채우기를 하면 $resource 비율을 측정할 수 있지만 추정할 수 없습니다.',
      one: '한 번 더 채우면 $resource 비율을 측정할 수 있으며 추정할 수 없습니다.',
    );
    return '$_temp0';
  }

  @override
  String get paywallSeePlans => '가격 보기→';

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
  String get trialTimelineEyebrow => '무료 평가판 작동 방식';

  @override
  String get trialTodayWhen => '오늘';

  @override
  String trialTodayWhat(String offer) {
    return '$offer이(가) 지금 시작됩니다.모든 것이 잠금 해제되고 요금이 청구되지 않습니다.';
  }

  @override
  String get trialEndsWhen => '그러면';

  @override
  String get trialEndsWhat => '취소하지 않는 한 위의 가격으로 갱신됩니다. 설정에서 두 번 탭하면 됩니다.';

  @override
  String get benefitsEyebrow => '얻는 것';

  @override
  String get benefitLearnsTitle => '평균 차량이 아닌 귀하의 밴이 됩니다.';

  @override
  String get benefitLearnsBody =>
      '첫 번째 항목은 다른 것보다 숫자를 더 많이 이동합니다.샤워기, 냉장고, 겨울에 대한 추정치를 교환한 후 모든 채우기';

  @override
  String get benefitLiveTitle => '유지되는 숫자';

  @override
  String get benefitLiveBody => '출발 장소가 아닌 실제로 있는 날씨에 대해 매일 재계산';

  @override
  String get benefitPlanTitle => '일어나기 전 일주일';

  @override
  String get benefitPlanBody => '7일 동안 시간 단위로 시뮬레이션: 물이 없는 날, 가장 먼저 소진되는 날짜';

  @override
  String get benefitWaterTitle => '물, 덤프 및 프로판경로';

  @override
  String get benefitWaterBody => '밴이 가는 길을 필터링하고 우회로 순위를 매기고 휴대폰에 저장합니다';

  @override
  String get benefitOfflineTitle => '신호 없이 작동합니다';

  @override
  String get benefitOfflineBody => '지역을 다운로드하면 모든 화면이 이 휴대폰에서 오프라인으로 계속 계산됩니다';

  @override
  String get planAnnual => 'ANNUAL';

  @override
  String get planMonthly => '월간';

  @override
  String get bestValue => 'BESTVALUE';

  @override
  String get periodYear => 'year';

  @override
  String get periodMonth => 'month';

  @override
  String planPerYear(String price) {
    return '$price/년';
  }

  @override
  String planPerMonth(String price) {
    return '$price/월';
  }

  @override
  String planIntroThen(String offer, String price) {
    return '$offer, 이후 $price';
  }

  @override
  String planPerMonthBilledYearly(String perMonth) {
    return '$perMonth/월, 연간 청구';
  }

  @override
  String planPerMonthSaving(String perMonth, int percent) {
    return '$perMonth/월, 매년 청구 — 월별 청구서보다 $percent% 적음';
  }

  @override
  String autoRenewIntro(String offer, String price) {
    return '$offer, 이후 $price.취소할 때까지 자동으로 갱신됩니다.갱신하기 최소 24시간 전에 설정에서 언제든지 취소하세요.';
  }

  @override
  String autoRenew(String price) {
    return '$price.취소할 때까지 자동으로 갱신됩니다.갱신하기 최소 24시간 전에 설정에서 언제든지 취소하십시오.';
  }

  @override
  String get checkingPrices => '스토어에서 가격을 확인하는 중…';

  @override
  String get priceUnreachable =>
      '스토어에 연결할 수 없으므로 청구될 가격을 표시할 수 없습니다.신호가 있으면 다시 시도해 주세요.';

  @override
  String get buying => '잠깐만…';

  @override
  String get checkingPrice => '가격 확인 중…';

  @override
  String get priceUnavailable => '가격을 확인할 수 없습니다';

  @override
  String get priceUnavailableHint => '상점에서 가격을 확인할 때까지 사용할 수 없습니다.';

  @override
  String startFree(String offer) {
    return '시작 $offer';
  }

  @override
  String subscribeFor(String price) {
    return '구독 — $price';
  }

  @override
  String get noChargeToday => '오늘은 무료입니다.설정에서 언제든지 취소하세요.';

  @override
  String get restorePurchases => '구매 복원';

  @override
  String get restoring => '스토어에 확인 중…';

  @override
  String get terms => '약관';

  @override
  String get privacy => '개인정보';

  @override
  String couldNotOpen(String url) {
    return '열 수 없음 $url';
  }

  @override
  String get storeNoConnectionPurchase => '매장과 연결이 되지 않습니다.청구된 금액이 없습니다.';

  @override
  String get storeFailedPurchase => '매장에서 해당 작업을 완료할 수 없습니다.청구된 금액이 없습니다.';

  @override
  String get storePurchasePending => '구매가 승인 대기 중입니다.승인되면 모든 것이 자동으로 잠금 해제됩니다.';

  @override
  String get restored => '복원되었습니다.모든 설정이 완료되었습니다.';

  @override
  String get nothingToRestore => '이 스토어 계정에서 복원할 항목이 없습니다.';

  @override
  String get storeNoConnectionRestore => '스토어에 연결되지 않습니다.신호가 있을 때 다시 시도하세요.';

  @override
  String get storeFailedRestore => '상점에서 확인할 수 없습니다.잠시 후 다시 시도하십시오.';

  @override
  String trialEndsOn(String date) {
    return '평가판은 $date.';
  }

  @override
  String get sinceYouStarted => '시작한 이후';

  @override
  String fillsLogged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '채우기 및 덤프 기록',
      one: '채우기 또는 덤프 기록',
    );
    return '$_temp0';
  }

  @override
  String yourRealUse(String resource, String confidence) {
    return '$resource — 실제 사용,$confidence';
  }

  @override
  String perDay(String amount) {
    return '$amount/일';
  }

  @override
  String get modelAccuracy => '자신의 로그를 기준으로 측정한 모델 정확도';

  @override
  String get nothingToDo => '계속하려면 수행할 작업이 없습니다.';

  @override
  String planStartsOn(String date) {
    return '$date에 계획이 시작됩니다.계속하려면 할 일이 없습니다.';
  }

  @override
  String get soundsGood => '좋네요';

  @override
  String get managePlan => '계획 관리';

  @override
  String get recoveryEyebrow => '뭔가 잘못되었습니다';

  @override
  String recoveryTitle(String app) {
    return '$app을(를) 시작할 수 없습니다.';
  }

  @override
  String get recoveryBody =>
      '로그가 아직 이 휴대전화에 남아 있습니다. 지금은 앱을 열 수 없습니다.아래 보고서를 보내는 것이 가장 빠른 방법이며, 여기에는 위치 데이터나 주차 위치에 대한 정보가 포함되어 있지 않습니다.';

  @override
  String get recoverySend => '보고서 보내기';

  @override
  String get recoverySendFailed =>
      'Couldn\'t open the share sheet. Try again, or contact support.';

  @override
  String get recoveryStartOver => '다시 시작';

  @override
  String get recoveryStartOverWarning =>
      '다시 시작하면 모든 로그, 모든 다운로드한 지역 및 밴 설정이 삭제됩니다.취소할 수 없으며 구독에는 영향이 없습니다. 나중에 페이월에서 복원하세요.';

  @override
  String get recoveryDeleting => '삭제 중…';

  @override
  String get recoveryConfirmDelete => '예, 모든 것을 삭제하고 다시 시작하세요';

  @override
  String get cancel => '취소';

  @override
  String get recoveryDoneTitle => '완료';

  @override
  String recoveryDoneBody(String app) {
    return '$app을(를) 완전히 닫고 다시 열어 설정을 완료하세요.';
  }

  @override
  String get ok => 'OK';

  @override
  String gaugeOpensDetail(String resource) {
    return '열기$resource 자세히';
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
    return '$weekday $date: 기록되지 않음';
  }

  @override
  String chartEstimatePerDay(String amount, String unit) {
    return '일일 예상 $amount $unit';
  }

  @override
  String chartEmpty(int days) {
    return '일일 사용 차트입니다.지난 $days일 동안 기록된 내용이 없습니다.';
  }

  @override
  String chartSummary(int days, int measured) {
    return '일일 사용 차트, $days일, 그 중 $measured이 측정되었습니다.';
  }

  @override
  String get quickLog => '빠른 로그';

  @override
  String get backToActions => '작업 목록으로 돌아가기';

  @override
  String get undo => '실행 취소';

  @override
  String get logNotSaved => '저장되지 않았습니다.아무것도 기록되지 않았습니다. 다시 시도하십시오.';

  @override
  String get entryDeleted => '항목이 삭제되었습니다.';

  @override
  String get deleteFailed => '삭제할 수 없습니다.그것은 여전히 ​​로그에 있습니다.';

  @override
  String get delete => '삭제';

  @override
  String get keep => '유지';

  @override
  String get keepIt => '유지';

  @override
  String get close => '닫기';

  @override
  String get done => '완료';

  @override
  String get dismiss => '해제';

  @override
  String get deleted => '삭제되었습니다.';

  @override
  String get routeNotFoundTitle => '해당 링크가 작동하지 않았습니다';

  @override
  String get routeNotFoundBody => '이 버전의 앱에 없는 어딘가를 가리킵니다.데이터에는 아무런 문제가 없습니다.';

  @override
  String get routeNotFoundAction => '내 밴으로 가세요';

  @override
  String get genericErrorTitle => '뭔가 문제가 발생했습니다';

  @override
  String get genericErrorBody =>
      '앱의 이 부분이 작동을 멈췄습니다.일반적으로 앱을 다시 시작하면 문제가 해결됩니다.';

  @override
  String get storeManageUnavailable => '스토어를 열 수 없습니다.기기의 계정 설정에서 구독을 관리하세요.';

  @override
  String get mapLayersFailed => '지도가 로드되었지만 정류장은 로드되지 않았습니다.';

  @override
  String get stopsNearYou => '가까운 정류장';

  @override
  String get rankedByDetour => '거리가 아닌 우회로 순위가 지정됩니다.';

  @override
  String get showMap => '지도 표시';

  @override
  String get showList => '목록 표시';

  @override
  String get downloadThisArea => '이 지역 다운로드';

  @override
  String get water => '물';

  @override
  String get grey => '회색';

  @override
  String get propane => '프로판';

  @override
  String get power => '전력';

  @override
  String get filterOnRoute => '경로에서';

  @override
  String get filterFree => '무료';

  @override
  String get filterHideBlocked => '숨기기 차단됨';

  @override
  String get downloadAreaTitle => '이 지역을 다운로드';

  @override
  String get downloadEstimating => '비용이 얼마나 드는지 알아보세요.';

  @override
  String downloadSize(String size) {
    return '$size 정보, 이 지역의 정류장 및예측.';
  }

  @override
  String get downloadNoPointSource =>
      '이 빌드에는 정지 소스가 구성되어 있지 않습니다. 지도 타일과 예측만 저장됩니다.';

  @override
  String get downloadKeepOpen => '이 화면을 열어 두세요.취소하면 지금까지 내려온 내용이 삭제됩니다.';

  @override
  String get downloadStart => '다운로드';

  @override
  String get downloadCancel => '다운로드 취소';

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
  String get downloadStageTiles => '지도 타일…';

  @override
  String get downloadStagePoints => '중지…';

  @override
  String get downloadStageForecast => '예측…';

  @override
  String get downloadStageDone => '완료…';

  @override
  String downloadDone(String size, int stops) {
    return '다운로드되었습니다.$stops 정류장에 대한 $size — 이 지역은 현재 신호 없이 작동합니다.';
  }

  @override
  String get downloadFailed =>
      '다운로드가 완료되지 않았습니다.내려온 것은 모두 저장 화면에 있으며 삭제할 수 있습니다.';

  @override
  String get downloadsTitle => '다운로드';

  @override
  String get downloadsEmpty =>
      '아직 다운로드된 항목이 없습니다.지도에서 지역을 다운로드하면 신호 없이 작동합니다. 타일, 정류장 및 일기예보가 함께 표시됩니다.';

  @override
  String get onThisPhone => '이 휴대전화에서';

  @override
  String get interrupted => 'Interrupted';

  @override
  String regionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 지역',
      one: '1 지역',
    );
    return '$_temp0';
  }

  @override
  String stopCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 정류장',
      one: '1 중지',
    );
    return '$_temp0';
  }

  @override
  String estimatedSize(String size) {
    return '$size est.';
  }

  @override
  String deleteRegion(String name) {
    return '삭제 $name';
  }

  @override
  String deleteRegionTitle(String name) {
    return '삭제 $name?';
  }

  @override
  String deleteRegionBody(String size) {
    return '__$size을 해제합니다.이 지역에서는 지도 및 정류장이 오프라인 작동을 멈춥니다.';
  }

  @override
  String calibrationWithin(String percent) {
    return '예상 크기는 실제 크기의 $percent% 이내입니다.';
  }

  @override
  String calibrationUnder(String percent) {
    return '예상 크기는 $percent%만큼 벗어났습니다(과소 추정).';
  }

  @override
  String calibrationOver(String percent) {
    return '크기 추정은 $percent%만큼 벗어났습니다(과대 추정).';
  }

  @override
  String get accountHeading => 'ACCOUNT';

  @override
  String get accountChecking => '확인하는 중계정…';

  @override
  String get accountSignedIn => '로그인되었습니다. 로그는 다른 기기와 동기화됩니다.';

  @override
  String get accountNone =>
      '계정이 없습니다.모든 것이 작동하며 모든 것이 이 전화기에 유지됩니다.두 번째 장치를 원하거나 이 장치를 분실한 후 돌아가고 싶은 경우에만 하나를 추가하세요.';

  @override
  String get accountCreate => '계정 만들기';

  @override
  String get accountCreateDetail =>
      'Passkey, Apple, Google 또는 이메일 링크.비밀번호가 없습니다.';

  @override
  String get accountCreateUnavailable =>
      '이 버전에서는 아직 사용할 수 없습니다.모든 것이 작동합니다. 데이터는 이 휴대폰에 있습니다.';

  @override
  String get accountSignOut => '로그아웃';

  @override
  String get accountSignOutDetail => '이 휴대폰의 모든 로그를 유지합니다.';

  @override
  String get accountExport => '내 데이터 내보내기';

  @override
  String get accountExportDetail => '이 앱에 포함된 모든 행은 JSON으로 저장됩니다.';

  @override
  String get accountManage => '구독 관리';

  @override
  String get accountManageDetail => '스토어를 엽니다.취소는 여기가 아닌 그곳에서 이루어집니다.';

  @override
  String get accountDelete => '모든 항목을 삭제';

  @override
  String get accountDeleteDetail =>
      '계정 및 모든 로컬 데이터를 삭제합니다.먼저 내보내기 — 이것이 최종입니다.';

  @override
  String get accountSignedInToast => '로그인되었습니다. 아무것도 이동되지 않았습니다.';

  @override
  String get accountOffline =>
      '연결되지 않았습니다.귀하의 데이터는 여기 있는 동안 안전하며 변경된 사항이 없습니다.';

  @override
  String get accountFailed => '완료되지 않았습니다.아무것도 변경되지 않았습니다.';

  @override
  String get deleteAllTitle => '모든 것을 삭제하시겠습니까?';

  @override
  String get deleteAllBody =>
      '모든 로그, 밴 프로필 및 계정.이 작업은 취소할 수 없으며, 저희 측에서 완료하는 데 최대 30일이 소요됩니다.';

  @override
  String get coldTitle => '이사해야 할 때까지 며칠이 소요됩니까?';

  @override
  String get coldBody => '대부분의 밴 거주자들이 추측합니다.곧 알게 되실 겁니다.';

  @override
  String get coldCta => '내 밴을 설정하세요';

  @override
  String get coldCtaHint => '세 가지 질문, 그 다음 귀하의 번호';

  @override
  String get coldFootnote => '약 1분 · 계정 없음, 카드 없음';

  @override
  String get onboardingContinue => '계속';

  @override
  String get onboardingBack => '뒤로';

  @override
  String get onboardingReviewEyebrow => 'REVIEW';

  @override
  String onboardingStepEyebrow(int step, int total) {
    return 'STEP $step / $total';
  }

  @override
  String get onboardingReviewSpoken => '답변을 검토하세요';

  @override
  String onboardingStepSpoken(int step, int total) {
    return '$total';
  }

  @override
  String onboardingAnnouncement(String step, String title) {
    return '$step 중 $step단계.$title';
  }

  @override
  String get rigTitle => '어떤 밴인가요?';

  @override
  String get rigSubtitle => '기본 차량을 선택하세요. 우리는 이미 해당 사양을 알고 있습니다.';

  @override
  String get rigSearchLabel => '제조사 또는 모델별로 밴을 검색하세요.';

  @override
  String get rigSearchHint => '밴을 검색';

  @override
  String get rigNoMatches =>
      '해당 이름의 밴이 없습니다.아래에 사양을 직접 입력하세요. 도어 플레이트에 있는 4개의 숫자를 공장 데이터로 처리합니다.';

  @override
  String rigRowSemantic(String name, String sub, int position, int total) {
    return '$name, $sub.$position/$total';
  }

  @override
  String get rigManualFigures => '수치 — V5C 또는 제목과 비교하여 확인';

  @override
  String get rigFactoryData => '공장 데이터에서 확인됨';

  @override
  String rigPayloadLine(String payload, String gvwr) {
    return '__페이로드의 PH_0__ · GVWR $gvwr';
  }

  @override
  String get rigContinueHintDisabled => '밴을 먼저 선택';

  @override
  String get rigContinueHint => '시스템으로 이동';

  @override
  String get rigFieldWheelbase => '휠베이스(mm)';

  @override
  String get rigFieldRoof => '지붕 높이 (mm)';

  @override
  String get rigFieldKerb => '연석 중량 (kg)';

  @override
  String get rigFieldGvwr => 'GVWR(kg)';

  @override
  String get rigManualName => '내 밴';

  @override
  String get rigManualSub => '수동 입력';

  @override
  String get rigUseTheseSpecs => '이 사양 사용';

  @override
  String get rigSpecsSaved => '저장된 사양 — 여기부터 공장 데이터로 처리됩니다.';

  @override
  String rigErrorMissing(String field) {
    return '$field을(를) 입력하세요.';
  }

  @override
  String rigErrorRange(String field, int min, int max, String unit) {
    return '$field은(는) $min에서 $max 사이여야 합니다.$unit.';
  }

  @override
  String get rigErrorPayload =>
      'GVWR은 연석 중량보다 커야 합니다. 그렇지 않으면 페이로드는 0이거나 음수입니다.';

  @override
  String get rigFieldNameWheelbase => 'wheelbase';

  @override
  String get rigFieldNameRoof => '지붕 높이';

  @override
  String get rigFieldNameKerb => '연석 중량';

  @override
  String get rigFieldNameGvwr => 'GVWR';

  @override
  String get systemsTitle => '귀하의 시스템';

  @override
  String systemsSubtitle(String rig) {
    return '기본값은 $rig 빌드에 일반적입니다.귀하에게 맞게 조정하세요.';
  }

  @override
  String get systemsContinueHint => '탑승자에게 전달됩니다';

  @override
  String systemsUnitsLabel(String units) {
    return '$units 단위';
  }

  @override
  String get systemsWeightTitle => '무게, 모든 것이 가득 찼습니다';

  @override
  String systemsWeightValue(String total, String limit) {
    return '$total/$limit';
  }

  @override
  String get systemsWeightNote =>
      '수치에 일반적인 변환을 더해 추정합니다.여기에는 아무것도 건설을 방해하지 않습니다.';

  @override
  String get systemsFreshWater => '담수';

  @override
  String get systemsFreshWaterSemantic => '담수 용량';

  @override
  String get systemsGreyTank => '회색 탱크';

  @override
  String get systemsGreyTankSemantic => '회색 탱크 용량';

  @override
  String get systemsGreyCassette => '카세트';

  @override
  String get systemsGreyBlack => '블랙 탱크';

  @override
  String get systemsGreyNone => '없음';

  @override
  String get systemsBattery => '레저 배터리';

  @override
  String get systemsBatterySemantic => '레저 배터리 용량';

  @override
  String systemsBatteryAh(String ah) {
    return '$ah Ah';
  }

  @override
  String systemsBatteryAmpHours(String ah) {
    return '$ah amphour';
  }

  @override
  String get systemsChemLifepo4 => 'LiFePO₄';

  @override
  String get systemsChemAgm => 'AGM';

  @override
  String get systemsChemLead => '납산';

  @override
  String systemsChemNoteLifepo4(String usable) {
    return 'LiFePO₄는 그 중 ~90%를 제공합니다 — $usable 아 사용할 수 있습니다.';
  }

  @override
  String systemsChemNoteAgm(String usable) {
    return 'AGM은 그 중 ~50%를 제공합니다 — $usable 아 사용할 수 있습니다.';
  }

  @override
  String get systemsChemNoteLead => '납산은 여러분에게 제공합니다~50%, 딥 사이클을 싫어합니다.';

  @override
  String get systemsSolar => '태양광 어레이';

  @override
  String get systemsSolarSemantic => '태양광 어레이 크기';

  @override
  String systemsSolarW(String watts) {
    return '$watts W';
  }

  @override
  String systemsSolarWatts(String watts) {
    return '$watts와트';
  }

  @override
  String systemsBottleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count병',
      one: '1병',
    );
    return '$_temp0';
  }

  @override
  String get systemsHeaterLabel => '히터 연료';

  @override
  String get systemsHeaterDiesel => '디젤';

  @override
  String get systemsHeaterPropane => '프로판';

  @override
  String get systemsHeaterNote => '디젤 히터는 여전히 팬에 전력을 공급합니다. 단지 병에 닿지 않습니다.';

  @override
  String get widgetPromptEyebrow => '당신의 번호, 외부앱';

  @override
  String get widgetPromptTitle => '홈 화면에 배치하세요.';

  @override
  String get widgetPromptIos =>
      '홈 화면을 길게 터치하고 편집, 위젯 추가를 차례로 탭하고 Vantera를 검색하세요.';

  @override
  String get widgetPromptAndroid => '홈 화면을 길게 터치하고 위젯을 탭한 다음 Vantera를 찾으세요.';

  @override
  String get widgetPromptDismiss => '확인';

  @override
  String get payoffEyebrow => '실제 수준';

  @override
  String payoffChange(String from, String to) {
    return '$from →$to';
  }

  @override
  String get payoffBody =>
      '이것은 가득 찬 탱크 대신 방금 기록한 레벨에 대한 오늘의 계획입니다.나머지는 기록할 때까지 여전히 가득 찬 것으로 간주됩니다.';

  @override
  String get heroDeltaYesterday => 'SINCE YESTERDAY';

  @override
  String heroDeltaDaysAgo(int days) {
    return 'SINCE $days DAYS AGO';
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
    return '$resource에 따라 오늘이 결정됩니다.';
  }

  @override
  String get heroDeltaHint => '7일이 열립니다.plan';

  @override
  String get crewTitle => '승객은 누구인가요?';

  @override
  String get crewSubtitle => '사람과 함께하는 수도 및 전력 규모.';

  @override
  String get crewSolo => '나만';

  @override
  String get crewDuo => '우리 둘';

  @override
  String get crewKids => '두 명 + 아이';

  @override
  String get crewDog => '+ 개';

  @override
  String get crewDogLabel => '개와 함께 여행';

  @override
  String get crewContinueHint => '답변으로 이동하여 확인하세요';

  @override
  String get summaryTitle => '이것을 확인하세요.';

  @override
  String get summarySubtitle => '변경하려면 아무거나 누르세요.숫자는 이 정도입니다.';

  @override
  String get summaryVan => 'Van';

  @override
  String get summaryNotChosen => '선택되지 않음';

  @override
  String summaryGreyValue(String size, String type) {
    return '$size · $type';
  }

  @override
  String get summaryBattery => '배터리';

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
  String get summaryCrew => '승무원';

  @override
  String get summaryWeightNote =>
      '무게는 오프 그리드 날짜를 바꾸지 않습니다. 귀하가 합법적인지 여부를 변경합니다.';

  @override
  String summaryRowSemantic(String label, String value) {
    return '$label: $value';
  }

  @override
  String summaryRowSemanticDetail(String label, String value, String detail) {
    return '$label: $value, $detail';
  }

  @override
  String get summaryEdit => '편집';

  @override
  String get summaryGuessEyebrow => '말하기 전에';

  @override
  String get summaryGuessQuestion => '몇 일 정도 버틸 수 있다고 생각하시나요?';

  @override
  String get summaryGuessNote => '오답은 없습니다. 먼저 본능을 따르세요.';

  @override
  String get summaryGuessTwoDays => '2일';

  @override
  String get summaryGuessFourDays => '4일';

  @override
  String get summaryGuessWeek => '1주일';

  @override
  String get summaryGuessWeekOrMore => '1주일 이상';

  @override
  String get summaryGuessWeekLabel => 'A주';

  @override
  String get summaryGuessLongerLabel => '더 길다';

  @override
  String get summaryCtaDisabled => '위에서 추측을 선택하세요';

  @override
  String get summaryCta => '번호를 보여주세요';

  @override
  String get summaryCompleteFailed => '저장되지 않았습니다.다시 시도해 보세요.';

  @override
  String get locationBackTooltip => '번호로 돌아가기';

  @override
  String get locationPrivacy => '아무 것도 업로드되지 않았습니다.당신의 위치는 휴대전화를 떠나지 않습니다.';

  @override
  String get locationOpenDeviceSettings => '기기 설정 열기';

  @override
  String get locationOpenAppSettings => '앱 설정 열기';

  @override
  String get locationFinding => '당신을 찾는 중…';

  @override
  String get locationAllow => '위치 허용';

  @override
  String get locationTryAgain => '다시 시도';

  @override
  String get locationNotNow => '지금은 아님';

  @override
  String get locationContinueWithout => '그것 없이 계속하기';

  @override
  String get locationAskTitle => '한 가지를 위해 귀하의 위치가 필요합니다: 햇빛.';

  @override
  String get locationAskBody =>
      '태양열 생산량은 위도와 계절에 따라 엄청나게 달라집니다.그것 없이는 우리는 당신의 전력을 추측할 것입니다.';

  @override
  String get locationGrantedTitle => '알았습니다.';

  @override
  String get locationGrantedBody => '당신의 태양 수치는 이제 당신이 실제로 있는 곳의 태양을 사용합니다.';

  @override
  String get locationApproximateDetail =>
      '당신의 휴대폰은 우리에게 대략적인 위치를 제공했으며 이는 태양 모델에 필요한 모든 것입니다. 가장 가까운 몇 킬로미터까지의 위도는 예측 자체보다 훨씬 더 미세합니다.';

  @override
  String get locationDeniedTitle => '문제 없습니다. 모든 것이 여전히 작동합니다.';

  @override
  String get locationDeniedBody =>
      '태양은 일반적인 어깨 시즌으로 돌아갑니다.이는 일년 중 대부분 정확하고 겨울에는 보수적입니다.';

  @override
  String get locationDeniedDetail =>
      '나중에 설정에서 위치를 켤 수 있으며, 그렇게 하는 순간 숫자가 더 커집니다.';

  @override
  String get locationBlockedTitle => '이 앱에서는 위치가 차단됩니다.';

  @override
  String get locationBlockedBody =>
      '휴대폰에 권한 대화 상자가 다시 표시되지 않습니다. 권한 대화 상자는 설정에서 변경해야 합니다.';

  @override
  String get locationBlockedDetail =>
      '원하는 경우 위치 설정 없이 계속 진행하세요.Solar는 일반적인 성수기 날로 돌아가고 다른 모든 것은 영향을 받지 않습니다.';

  @override
  String get locationServiceOffTitle => '위치 서비스가 꺼져 있습니다.';

  @override
  String get locationServiceOffBody =>
      '이는 앱 권한이 아닌 기기 전체의 스위치입니다. 다시 켜질 때까지 어떤 앱도 사용자의 위치를 ​​알 수 없습니다.';

  @override
  String get locationServiceOffDetail =>
      '원하는 경우 이 스위치 없이 계속 진행하세요.Solar는 일반적인 성수기의 날로 돌아갑니다.';

  @override
  String get locationNoFixTitle => '수정할 수 없습니다.';

  @override
  String get locationNoFixBody =>
      '권한이 부여되었지만 현재 휴대폰의 위치가 없습니다. 일반적으로 실내, 지하 또는 콜드 스타트입니다.';

  @override
  String get locationNoFixDetail =>
      '다시 시도하거나 계속하세요. 다음에 하늘이 보이는 곳에서 앱을 열면 해당 앱을 선택하겠습니다.';

  @override
  String get keepMyNumberLive => '무료 평가판 시작';

  @override
  String get explainTitle => '연산';

  @override
  String get explainSubtitle => '우리는 우리의 작업을 보여줍니다.어쨌든 확인해 보세요.';

  @override
  String get explainEstimates =>
      '이 값은 설정에 따른 추정치입니다.충전량을 기록하면 이는 귀하에게 구체적입니다. 밴 10대 중 6대는 5회 충전 시 8% 범위 내에 있고, 6주 후에는 6대 중 5대가 충전됩니다.';

  @override
  String get explainWhyThisOne => '이 이유';

  @override
  String explainBinding(String binding) {
    return '이 각각은 용량을 비율로 나눕니다.$binding은 가장 작은 답변을 제공하므로 귀하의 한도입니다.';
  }

  @override
  String explainCloseCall(String names) {
    return '이 각각은 용량을 비율로 나눕니다.$names 서로의 여백 내에 착지하므로 어느 것을 먼저 쳤는지 아는 척하지 않습니다.몇 번의 채우기를 기록하면 분리됩니다.';
  }

  @override
  String explainHeadroom(String resource, String duration, String days) {
    return '다음은 $duration에서 $resource입니다. 사용하지 않는 헤드룸은 $days일입니다.';
  }

  @override
  String explainListAnd(String items, String last) {
    return '$items 및 $last';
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
    return '$low과 $high';
  }

  @override
  String get revealYourAutonomy => '외박할 수 있습니다';

  @override
  String revealYouSaid(String guess) {
    return '당신이 말함 $guess';
  }

  @override
  String revealHeroSemantic(String duration) {
    return '외박해도 됩니다 $duration';
  }

  @override
  String revealGapMore(String delta) {
    return '생각보다 $delta 더 많습니다.';
  }

  @override
  String revealGapLess(String delta) {
    return '그렇습니다$delta 생각보다 적습니다.';
  }

  @override
  String revealGapAtLeastMore(String delta) {
    return '생각한 것보다 적어도 $delta 많습니다.';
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
    return '생각한 것보다 적어도 $delta 적습니다.';
  }

  @override
  String horizonUntil(String weekday) {
    return '$weekday까지 괜찮습니다.';
  }

  @override
  String get horizonTodayMorning => '오늘 아침에 건조합니다.';

  @override
  String get horizonTodayAfternoon => '오늘 오후에 건조합니다.';

  @override
  String get horizonTodayEvening => '오늘 저녁에 건조함.';

  @override
  String get horizonTodayNight => '오늘 밤에 건조함.';

  @override
  String get horizonTomorrowMorning => '내일 아침에 건조함.';

  @override
  String get horizonTomorrowAfternoon => '내일 오후에 건조함.';

  @override
  String get horizonTomorrowEvening => '내일 저녁에 건조함.';

  @override
  String get horizonTomorrowNight => '내일 밤에는 건조함.';

  @override
  String get horizonBeyond => '일주일 이상.예측이 나오면 범위를 좁히겠습니다.';

  @override
  String get revealSharpenSolar => '태양광을 선명하게 하세요';

  @override
  String get revealSkip => '결과로 건너뛰기';

  @override
  String get revealWhatWouldFixIt => '더 오래 지속되는 것은 무엇입니까?';

  @override
  String get revealWhatWouldFixItHint => '빌드를 이동하고 숫자가 따라오는 것을 지켜보세요';

  @override
  String get tuneTitle => '더 오래 지속되는 것은 무엇입니까?';

  @override
  String get tuneSubtitle => '무엇이든 이동하세요.숫자는 다음과 같습니다.';

  @override
  String get tuneDisclaimer =>
      '여기서 빌드를 변경하는 것은 없습니다. 이는 귀하가 가지고 있는 밴에 대해 동일한 산술 실행입니다.';

  @override
  String get tuneHowWeGotThis => '우리가 이것을 얻은 방법';

  @override
  String get tuneFreshWater => '신선한 물';

  @override
  String get tuneGreyWater => '회색 물';

  @override
  String get tuneGreyTank => '회색 탱크';

  @override
  String get tunePropaneBottles => '프로판 병';

  @override
  String get tuneSolar => '태양광';

  @override
  String get tuneBattery => '배터리';

  @override
  String tuneWatts(String value) {
    return '$value W';
  }

  @override
  String tuneAmpHours(String value) {
    return '$value 아';
  }

  @override
  String get confirmedTitle => '참가하셨습니다. 평가판이 시작되었습니다.';

  @override
  String get confirmedTrialEndsPrefix => '귀하의 평가판은';

  @override
  String get confirmedRemindSuffix => '에 종료됩니다.매장의 구독 설정에서 언제든지 취소하실 수 있습니다.';

  @override
  String get confirmedLogFirstPrefix => '먼저 해야 할 일: 현재 수위를 기록하세요.이것이 우리 추정치를';

  @override
  String get confirmedYour => '귀하의';

  @override
  String get confirmedNumberSuffix => '번호로 바꾸는 것입니다.';

  @override
  String get confirmedLogMyLevels => '내 레벨을 기록합니다';

  @override
  String get confirmedLater => '나중에 할게요';

  @override
  String get logActionFillWater => '담수를 채웠습니다';

  @override
  String get logActionDumpGrey => '회색을 버렸습니다';

  @override
  String get logActionFillPropane => '프로판을 가득 채웠습니다';

  @override
  String get logActionShorePower => '해안 전력';

  @override
  String get logConfirmFillWater => '담수기록됨.';

  @override
  String get logConfirmDumpGrey => '회색 덤프 기록됨.';

  @override
  String get logConfirmFillPropane => '프로판 기록됨.';

  @override
  String get logConfirmShorePower => '해안 전력 기록됨.';

  @override
  String get logFullHintWater => '상단에 채워짐';

  @override
  String get logFullHintGrey => '완전히 비움';

  @override
  String get logFullHintPropane => '병 가득';

  @override
  String get logFullHintPower => '배터리 다시 가득';

  @override
  String get logModeFilledUp => '채워짐';

  @override
  String get logModeEmptied => '비움';

  @override
  String get logModeAdded => '추가';

  @override
  String get logModeDumped => '덤프됨';

  @override
  String get logModeTankReads => '탱크 읽기';

  @override
  String get logIt => '로그it';

  @override
  String get logStepLess => '적음';

  @override
  String get logStepMore => '더보기';

  @override
  String get logExactTitle => '정확한 금액';

  @override
  String get logExactHint => '정확한 금액을 입력하세요';

  @override
  String logExactRange(String min, String max) {
    return '$min에서 $max';
  }

  @override
  String logLevelSemantic(String action) {
    return '$action 레벨';
  }

  @override
  String logPercentSemantic(int percent) {
    return '$percent퍼센트';
  }

  @override
  String logAmountSemantic(String action, String amount) {
    return '$action 사이의 숫자를 입력하세요,$amount';
  }

  @override
  String get modelShiftEyebrow => '모델 성숙됨';

  @override
  String modelShiftLead(String noun) {
    return '실제 $noun은(는)';
  }

  @override
  String modelShiftRate(String rate) {
    return '$rate/일입니다.';
  }

  @override
  String modelShiftMiddle(String prior) {
    return ', 우리가 가정한 $prior이 아닙니다.귀하의 전화번호는';
  }

  @override
  String modelShiftGain(String days, String direction) {
    return '방금 $days일이 지났습니다. $direction';
  }

  @override
  String get modelShiftLonger => '더 길어졌습니다';

  @override
  String get modelShiftShorter => '더 짧아졌습니다';

  @override
  String get modelShiftBody => '데이터가 충분합니다.추정치에서 실제 소비량으로 전환합니다.';

  @override
  String get modelShiftNounWater => '물 사용';

  @override
  String get modelShiftNounGrey => '중수 생산';

  @override
  String get modelShiftNounPower => '전력 소모';

  @override
  String get modelShiftNounPropane => '프로판 사용';

  @override
  String get analyticsTitle => '앱 개선에 참여';

  @override
  String get analyticsBody =>
      '기본적으로 꺼져 있습니다.이 기능을 켜면 도달한 화면과 설정이 대략 얼마나 멀리까지 도달했는지를 정확한 수치가 아닌 밴드 단위로 전송합니다.귀하의 위치나 기록, 귀하 또는 귀하의 밴을 식별하는 어떠한 정보도 절대 포함하지 마십시오.언제든지 다시 끌 수 있습니다.';

  @override
  String get buildTitle => '빌드';

  @override
  String get buildSubtitle => '무엇이든 이동하세요.숫자는 다음과 같습니다.';

  @override
  String get buildFreshWater => '담수';

  @override
  String get buildGreyWater => '회색수';

  @override
  String get buildBattery => '배터리';

  @override
  String get buildSolar => '태양광';

  @override
  String buildAmpHours(String value) {
    return '$value Ah';
  }

  @override
  String buildWatts(String value) {
    return '$value W';
  }

  @override
  String get buildCrew => '승무원';

  @override
  String get buildCrewSolo => '솔로';

  @override
  String get buildCrewTwo => '두';

  @override
  String get buildCrewTwoKids => '두 명 + 어린이';

  @override
  String get buildSave => '내 빌드에 저장';

  @override
  String get buildSaved => 'Build saved.';

  @override
  String get buildSaveFailed =>
      'Couldn\'t save your build. Your changes are still here.';

  @override
  String get buildDiscard => '폐기';

  @override
  String get buildDiscardTitle => 'Discard changes?';

  @override
  String get buildDiscardBody =>
      'Your edited setup hasn\'t been saved. Discard it and go back to your saved build?';

  @override
  String get buildShare => '내 설정 공유';

  @override
  String get shareEmpty => '내 밴이 독립형으로 얼마나 오래 지속되는지 알아보세요.';

  @override
  String shareFresh(String amount) {
    return '$amount fresh';
  }

  @override
  String shareGrey(String amount) {
    return '${amount}grey';
  }

  @override
  String shareSolar(String watts) {
    return '$watts W Solar';
  }

  @override
  String get buildOfflineMaps => '오프라인 지도 및 저장소';

  @override
  String get buildSubscription => '구독';

  @override
  String get buildDiagnostics => '진단';

  @override
  String get notifyHeading => '알림';

  @override
  String get notifyVanLabel => '당신의 밴';

  @override
  String get notifyVanDetail =>
      '탱크, 동력 및 예측 - 무언가가 당신이 할 수 있는 일을 바꾸려고 할 때만 가능합니다.이 전화기로 작업을 해서 신호 없이 도착했습니다.';

  @override
  String get notifySilent => '꺼짐.우리는 귀하에게 아무 것도 알리지 않습니다.';

  @override
  String notifyQuietHours(String from, String until, int cap) {
    return '$from:00에서 $until:00 사이에는 아무 것도 전송되지 않으며 일주일에 $cap을 초과하지 않습니다.둘 다 끄면 우리는 아무 말도 하지 않습니다.';
  }

  @override
  String get notifyOngoingLabel => '번호를 그늘에 보관하세요';

  @override
  String get notifyOngoingDetail =>
      '남은 기간을 알려주는 조용하고 영구적인 알림입니다.소리가 나지 않으며 주간 한도에 포함되지 않습니다.';

  @override
  String get notifyObserveLabel => '내가 어디에 있는지 앱에 알려주세요';

  @override
  String get notifyObserveDetail =>
      '앱을 열 때마다 한 위치가 수정되어 운전한 날짜를 계산하는 데 사용됩니다.아무데도 전송되지 않습니다.';

  @override
  String get notifyOffWhat => 'Vantera에 대한 알림이 꺼졌습니다.';

  @override
  String get notifyOffKnown =>
      '다시 켤 때까지 아무 것도 도착하지 않습니다. 앱의 다른 모든 것은 영향을 받지 않습니다.';

  @override
  String get notifyOpenSettings => '알림 설정 열기';

  @override
  String get whatIfWouldBe => '될 것';

  @override
  String whatIfNoChange(String resource) {
    return '이동하지 않습니다. — $resource이 여전히 부족합니다.먼저.';
  }

  @override
  String whatIfLimit(String resource, String days) {
    return '$resource이(가) 한계입니다 · $days';
  }

  @override
  String get factCost => '비용';

  @override
  String get factAccess => '액세스';

  @override
  String get factFitting => '부팅';

  @override
  String get factWaterPressure => '수압';

  @override
  String get factOperator => '운영자';

  @override
  String get factHeightBarrier => '높이 장벽';

  @override
  String get factNotKnown => '알 수 없음';

  @override
  String get disagreementTitle => '보고동의하지 않음';

  @override
  String disagreementCount(int count, String verdict) {
    return '$count × $verdict';
  }

  @override
  String disagreementBodyNoConsensus(String counts) {
    return '$counts.여기에는 아무것도 해결되지 않았습니다.';
  }

  @override
  String disagreementBody(String counts, String verdict) {
    return '$counts.여기에는 아무것도 해결되지 않았습니다. 가장 최근 보고서에는 $verdict.';
  }

  @override
  String get verdictWorking => '작업 중이라고 나와 있습니다.';

  @override
  String get verdictBlocked => '차단됨';

  @override
  String get verdictClosed => '완전히 폐쇄';

  @override
  String get verdictPriceChanged => '가격 변경';

  @override
  String get verdictBarrierWrong => '배리어 높이가 잘못됨';

  @override
  String get verdictMoved => '이동';

  @override
  String get verdictBroken => '깨짐';

  @override
  String get reportSheetTitle => '무슨 문제가 있나요?';

  @override
  String get reportSheetNoteHint => '다른 문제가 있나요?(선택 사항)';

  @override
  String get reportSheetTakePhoto => '사진 찍기';

  @override
  String get reportSheetChoosePhoto => '라이브러리에서 선택';

  @override
  String get photoDeniedTitle => '액세스가 꺼졌습니다';

  @override
  String get photoDeniedBody =>
      'Vantera가 보고서에 사진을 첨부하려면 액세스 권한이 필요합니다.이 앱에 대한 휴대전화 설정에서 이 기능을 켤 수 있습니다. 사진은 계속 이 휴대전화에 남아 있습니다.';

  @override
  String get reportSheetPhotoAttached => '사진 첨부 · 제거';

  @override
  String get reportSheetSubmit => '보고서 보내기';

  @override
  String reportSheetPhotoRejected(String reason) {
    return '사용할 수 없는 사진: $reason';
  }

  @override
  String get reportSheetThanks => '신고됨 — 감사합니다';

  @override
  String get reportSheetRateLimited => '많은 신고가 접수되었습니다.잠시 후 다시 시도해 주세요.';

  @override
  String get detailOwnPhotoNote => '사진입니다.공유되지 않고 이 휴대전화에 저장되었습니다.';

  @override
  String get detailPhotoMissing =>
      'Your photo for this stop is no longer on this phone. Take a new one below to attach it again.';

  @override
  String get directions => '길찾기';

  @override
  String get details => '세부정보';

  @override
  String get detailConfirm => '확인';

  @override
  String get detailConfirmed => '확인됨';

  @override
  String get detailReportProblem => '문제 신고';

  @override
  String get detailConfirmThanks => '확인됨 — 감사합니다';

  @override
  String get detailConfirmFailed => '저장되지 않았습니다.다시 시도하세요.';

  @override
  String get detailLoadFailedTitle => '이 정류장을 로드할 수 없습니다.';

  @override
  String get detailLoadFailedBody =>
      '읽기에 실패했습니다. 정류장이 아직 이 휴대전화에 있을 수 있습니다.돌아가서 다시 시도해 보세요.';

  @override
  String get detailConfirmRateLimited => '많은 확인이 되었습니다.잠시 후 다시 시도하십시오.';

  @override
  String noMapsApp(String coordinate) {
    return '지도 앱 없음 — $coordinate';
  }

  @override
  String noMapsAppCopied(String coordinate) {
    return '지도 앱 없음 — $coordinate 복사됨';
  }

  @override
  String get detailAttribution =>
      'Data © OpenStreetMap contributors, ODbL.커뮤니티 신고는 여기 서 있던 사람들이 작성한 것입니다.';

  @override
  String get detailMissingTitle => '정류장이 다운로드되지 않았습니다';

  @override
  String get detailMissingBody =>
      '이 휴대전화의 어느 지역에도 이 정류장이 없습니다.그것이 있는 지역을 다운로드하면 신호 없이 여기에 있을 것입니다.';

  @override
  String get nearestWater => '가장 가까운 담수';

  @override
  String get nearestGrey => '가장 가까운 회색 덤프';

  @override
  String get nearestPropane => '가장 가까운 프로판';

  @override
  String get nearestHookup => '가장 가까운 연결';

  @override
  String get nearestNoLocation => '근처 정류장을 보려면 위치를 추가하세요';

  @override
  String get nearestNoStops => '이 지역에 대해 아직 캐시된 정류장이 없습니다';

  @override
  String nearestBest(String name, int minutes) {
    return '$name ·$minutes분 우회';
  }

  @override
  String get listEmptyNoLocationTitle => '아직 위치가 없습니다';

  @override
  String get listEmptyNoLocationBody =>
      '정류장은 경로에서 얼마나 멀리 떨어져 있는지에 따라 순위가 매겨지므로 현재 위치를 알아야 합니다.';

  @override
  String get listEmptyNoTilesTitle => '이 빌드에는 지도가 없습니다';

  @override
  String get listEmptyNoTilesBody =>
      '이 빌드에는 구성된 타일 소스가 없으므로 정류장은 나열될 수 있지만 그려질 수는 없습니다.순위는 여전히 작동합니다.';

  @override
  String get listEmptyNoDataTitle => '여기에 다운로드된 항목이 없습니다.';

  @override
  String get listEmptyNoDataBody => 'No stops saved for this area yet.';

  @override
  String listSemanticDetour(int minutes) {
    return '$minutes분 우회';
  }

  @override
  String get listSemanticEstimated => '예상';

  @override
  String listSemanticKilometres(int km) {
    return '$km킬로미터 거리';
  }

  @override
  String listSemanticDistance(String distance) {
    return '$distance거리';
  }

  @override
  String get listSemanticBlocked => '차단 보고됨';

  @override
  String minutesShort(int minutes) {
    return '$minutes분';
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
    return '차단된 것으로 보고됨 $ago';
  }

  @override
  String freshnessVans(int count, String ago) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '밴 1대에 의해 확인됨 · 마지막 $ago',
      one: '밴 1대에 의해 확인됨 · $ago',
    );
    return '$_temp0';
  }

  @override
  String freshnessConfirmed(String ago) {
    return '마지막으로 확인됨$ago';
  }

  @override
  String agoMonths(int count) {
    return '$count개월 전';
  }

  @override
  String agoWeeks(int count) {
    return '$count주 전';
  }

  @override
  String agoDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count일 전',
      one: '1일 전',
    );
    return '$_temp0';
  }

  @override
  String agoHours(int count) {
    return '$count시간 전';
  }

  @override
  String get agoJustNow => '지금';

  @override
  String cardDetour(int minutes) {
    return '$minutes분 우회';
  }

  @override
  String cardDetourEstimated(int minutes) {
    return '~$minutes분 우회, 예상';
  }

  @override
  String get chipPotableWater => '식수';

  @override
  String get chipBlack => '블랙';

  @override
  String get chipLpg => 'LPG';

  @override
  String get chipShorePower => '해안 전력';

  @override
  String chipHeightLimit(String height) {
    return '$height한도';
  }

  @override
  String get chipHeightUnknown => '높이 알 수 없음';

  @override
  String get back => '뒤로';

  @override
  String get forecastTitle => '다음 7일';

  @override
  String get forecastPlanEyebrow => '계획';

  @override
  String get forecastEmpty => '아직 계획을 세울 수 없습니다. 한두 단계 기록하고 다시 오세요.';

  @override
  String get forecastRefreshFailed =>
      'Couldn\'t refresh the forecast. Showing the last saved plan.';

  @override
  String get forecastLive => '실시간 예보.';

  @override
  String forecastLiveKnown(String age) {
    return '업데이트됨 $age.';
  }

  @override
  String get forecastCached => '캐시됨예보.';

  @override
  String forecastCachedKnown(String age) {
    return '마지막 업데이트 $age — 이후 연결이 없습니다.';
  }

  @override
  String get forecastClimatology => '이번 주에는 예보가 없습니다.';

  @override
  String get forecastClimatologyKnown => '현재 위치의 계절 평균을 사용합니다.';

  @override
  String get today => '오늘';

  @override
  String get tomorrow => '내일';

  @override
  String forecastDaySemantic(
    String when,
    String limitedBy,
    String remaining,
    String weather,
  ) {
    return '$when, $limitedBy으로 제한, $remaining 남음, $weather';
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
  String get weatherTypicalSun => '전형적인 태양';

  @override
  String weatherSunHours(String value) {
    return '${value}sun-h';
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
  String get rungSeasonal => '계절';

  @override
  String get rungNoData => '데이터 없음';

  @override
  String get spokenFreshWater => '담수';

  @override
  String get spokenGreyWater => '회색 물';

  @override
  String get spokenPower => 'power';

  @override
  String get spokenPropane => '프로판';

  @override
  String get spokenBattery => 'the배터리';

  @override
  String whyRunsOutFirst(String resource) {
    return '$resource이 날 가장 먼저 소모됩니다.';
  }

  @override
  String whyRange(String low, String high, String basis) {
    return '이 속도로 $low에서 $high 사이 — $basis.';
  }

  @override
  String get whyBasisToday => '오늘의 날씨가 가장 잘 알려져 있습니다';

  @override
  String whyBasisDay(int day) {
    return '일기예보의 $day일';
  }

  @override
  String caveatAssumingFull(String resources) {
    return '탱크가 가득 찼다고 가정 - $resources에 대해서는 아직 기록된 내용이 없습니다.레벨을 기록하면 이 계획이 가정이 아닌 측정값이 됩니다.';
  }

  @override
  String caveatList(String items, String last) {
    return '$items 및 $last';
  }

  @override
  String get diagnosticsTitle => '진단';

  @override
  String get clockSkewWhat => '휴대폰의 시계가 이동했습니다.';

  @override
  String clockSkewKnown(String duration) {
    return '일부 로그의 날짜는 $duration 이후이므로 따라잡을 때까지 앱의 시간이 틀릴 수 있습니다.레벨과 총계는 영향을 받지 않습니다.';
  }

  @override
  String durationDays(int count) {
    return '$count일';
  }

  @override
  String durationHours(int count) {
    return '$count시간';
  }

  @override
  String get diagnosticsRecentErrors => '최근 오류';

  @override
  String get diagnosticsNoErrors => '이 세션에서는 아무 문제도 발생하지 않았습니다.';

  @override
  String get diagnosticsBreadcrumbs => 'BREADCRUMBS';

  @override
  String get diagnosticsNoBreadcrumbs => '아직 기록된 것이 없습니다.';

  @override
  String get diagnosticsExport => '지원 번들 내보내기';

  @override
  String get diagnosticsExportHint => '열기보고서 파일이 포함된 공유 시트.위치 데이터가 없습니다.';

  @override
  String get diagnosticsExportNoDb => '내보낼 항목이 없습니다. 이 실행 시 데이터베이스를 열 수 없습니다.';

  @override
  String get diagnosticsExportFailed => '번들을 빌드할 수 없습니다.다시 시도하십시오.';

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
      '번들은 개수, 버전 및 오류 메시지를 나열합니다.여기에는 귀하의 직위, 로그 내용 또는 이메일이 포함되지 않습니다.';

  @override
  String get recent => 'RECENT';

  @override
  String get last14Days => '지난 14일';

  @override
  String get yourLog => '귀하의 로그';

  @override
  String get worksOffline => '오프라인으로 작동 · 나중에 동기화';

  @override
  String get opensAmountEntry => '금액 항목 열기';

  @override
  String get filterAll => '모두';

  @override
  String get filterFresh => '새로고침';

  @override
  String get logEmptyFilteredTitle => '아직 아무것도 없습니다';

  @override
  String get logEmptyTitle => '아직 항목이 없습니다';

  @override
  String get logEmptyFilteredBody =>
      '이 자원에 대해 기록된 것이 없습니다.다른 리소스에 항목이 있을 수 있습니다.';

  @override
  String get logEmptyBody =>
      '귀하의 숫자는 채우기 또는 덤프를 기록할 때까지 설정에서 추정한 수치입니다.첫 번째는 모델을 가장 많이 가르치는 것입니다.';

  @override
  String get logLoadFailedWhat => '로그를 로드할 수 없습니다.';

  @override
  String get logLoadFailedKnown =>
      '항목이 여전히 이 휴대전화에 저장되어 있습니다. 다시 시도하려면 앱을 다시 시작하세요.';

  @override
  String logReads(String amount) {
    return '읽기 $amount';
  }

  @override
  String get logWaitingToSync => '동기화 대기 중';

  @override
  String get logRowFresh => '신선한 물';

  @override
  String get logRowGrey => '회색water';

  @override
  String get logRowPropane => 'Propane';

  @override
  String get logRowPower => 'Power';

  @override
  String get undoFailed => '해당 항목을 복원할 수 없습니다.';

  @override
  String get recentUnavailable => '최근 항목을 로드할 수 없습니다.이 전화기에는 여전히 저장되어 있습니다.';

  @override
  String get resourceNoEntries => '아직 이 리소스에 대한 항목이 없습니다.';

  @override
  String get resourceMissingTitle => '장착되지 않음';

  @override
  String resourceMissingBody(Object resource) {
    return '이 밴에는 $resource 시스템이 설정되어 있지 않으므로 측정할 내용이 없습니다.';
  }

  @override
  String percentAccurate(int percent) {
    return '$percent% 정확';
  }

  @override
  String modelAccurateSemantic(int percent) {
    return '모델 $percent% 정확';
  }

  @override
  String vsEstimate(String delta) {
    return '$delta% 대 추정.';
  }

  @override
  String get chartCaptionMeasured => '바는 귀하가 사용한 것입니다.점선은 우리가 추정한 값입니다.';

  @override
  String get chartCaptionEstimated =>
      '아직 이 창에 기록된 내용은 없습니다. 점선은 귀하의 설정에 대한 추정치입니다.';

  @override
  String get confidenceEstimated => '귀하의 설정에서 추정';

  @override
  String get confidenceLearning => '귀하의 로그에서 학습';

  @override
  String get confidenceMeasured => '귀하의 설정에서 측정로그';

  @override
  String get unitSpokenLitres => '리터';

  @override
  String get unitSpokenGallons => '갤런';

  @override
  String get unitSpokenKilograms => '킬로그램';

  @override
  String get unitSpokenPounds => '파운드';

  @override
  String get unitSpokenWattHours => '와트시';

  @override
  String get breakdownShowers => '샤워';

  @override
  String get breakdownDishes => '접시';

  @override
  String get breakdownDrinkingCooking => '음주 +요리';

  @override
  String get breakdownHygiene => '위생';

  @override
  String get breakdownDog => '개';

  @override
  String get breakdownShowerDishesHygiene => '샤워 + 접시 + 위생';

  @override
  String get breakdownCaptured => 'Capture';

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
  String get breakdownWaterPump => 'water Pump';

  @override
  String get breakdownHeaterFan => 'heater fan';

  @override
  String get breakdownInverterIdle => 'inverter유휴';

  @override
  String get breakdownParasitic => '기생';

  @override
  String get breakdownCooking => '요리';

  @override
  String get breakdownHeating => '난방';

  @override
  String get downloadsLoadFailedWhat => '다운로드를 나열할 수 없습니다.';

  @override
  String get downloadsLoadFailedKnown => '지도 자체가 아직 이 휴대전화에 있습니다.';

  @override
  String get deleteRegionFailed => '해당 다운로드를 삭제할 수 없습니다.아직 이 휴대전화에 있습니다.';

  @override
  String get nearestUnavailable => '주변 정류장을 확인할 수 없습니다.';

  @override
  String get stopsLoadFailed => '정류장을 로드할 수 없습니다.다운로드 항목이 아직 이 휴대전화에 남아 있습니다.';

  @override
  String get reportSheetFailed =>
      '보고서를 보낼 수 없습니다.메모와 사진이 아직 남아 있습니다. 다시 시도하세요.';

  @override
  String get reportSheetPhotoFailed => '사진을 첨부할 수 없습니다.';

  @override
  String get verdictOther => '변경사항';

  @override
  String get photoConsent =>
      '사진은 이 휴대전화에만 저장됩니다.사진이 저장되기 전에 위치 및 카메라 정보가 제거되며 아무것도 업로드되거나 다른 사람에게 표시되지 않습니다.';

  @override
  String get dwellPromptArrived => '정착되었습니다. 이제 빠른 탱크 점검으로 앞으로 며칠이 더 정확해집니다.';

  @override
  String get dwellPromptDeparted =>
      '다시 이동 중입니다.주차하는 동안 사용한 내용이 우리에게 알려줄 수 있는 가장 유용한 정보입니다.';

  @override
  String get dwellPromptLogLevels => '로그 수준';

  @override
  String get dwellPromptLogFillDump => '채우기 또는 덤프 기록';

  @override
  String get dwellPromptNotNow => '지금은 안 됨';

  @override
  String get dwellPromptStopAsking => '묻지 마세요';

  @override
  String get dwellStopTitle => '이 체크인을 중지하시겠습니까?';

  @override
  String get dwellStopBody =>
      '주차하면 앱이 알림을 중지하고 다시 로깅을 제안하지 않습니다.빌드 탭의 알림 설정에서 언제든지 다시 켤 수 있습니다.';

  @override
  String get dwellStopCancel => '유지하세요';

  @override
  String get dwellStopDone => '체크인이 꺼져 있습니다.빌드 탭에서 언제든지 다시 켤 수 있습니다.';

  @override
  String get dwellStopFailed => '저장할 수 없습니다.체크인은 아직 켜져 있습니다.';

  @override
  String verdictCloseCall(String list) {
    return '$list 함께 소모됩니다.';
  }

  @override
  String get verdictCloseCallDetail =>
      '이 예상 범위 내에 있습니다. 몇 번의 채우기를 기록하면 구분할 수 있습니다.';

  @override
  String get verdictGrey => '회색 물이 먼저 소모됩니다.';

  @override
  String get verdictWater => '신선한 물이 먼저 소모됩니다.';

  @override
  String get verdictPower => '전력이 먼저 소모됩니다.';

  @override
  String get verdictPropane => '프로판이 소모됩니다.먼저.';

  @override
  String get verdictNotPower => '전원이 아닙니다.대부분의 사람들은 이것을 잘못 알고 있습니다.';

  @override
  String verdictPowerHeadroom(int days) {
    return '회색 탱크에는 $days일간 사용하지 않는 여유 공간이 있습니다.';
  }

  @override
  String get verdictPowerNoHeadroom => '다른 어떤 것도 여러분을 방해할 수 없습니다.';

  @override
  String get verdictPropaneDetail => '물이 아닙니다. 탱크가 병보다 오래갑니다.';

  @override
  String get stripNow => '이제';

  @override
  String stripDaySemantic(String when, String resource) {
    return '$when, $resource';
  }

  @override
  String stripFlipTail(String resource) {
    return '로 제한됩니다.대신 $resource이 한도가 됩니다.';
  }

  @override
  String stripFlipTailBecause(String because, String resource) {
    return '— $because.대신 $resource이(가) 한도가 됩니다.';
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
  String get listEmptyFilteredTitle => '필터와 일치하는 정류장이 없습니다';

  @override
  String listEmptyFilteredBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 정류장이 여기 주변에 다운로드되지만 필터가 모두 숨겨져 있습니다.',
      one: '1개의 정류장이 이 근처에 다운로드되지만 필터는 숨겨집니다.it.',
    );
    return '$_temp0';
  }

  @override
  String get listClearFilters => '필터 지우기';

  @override
  String get mapRecentre => '내 밴의 중앙';

  @override
  String get gateDiagnostics => '진단 및 지원';

  @override
  String resourceLogCta(String resource) {
    return '로그 $resource';
  }

  @override
  String get logActionDumpBlack => '덤프된 검정색';

  @override
  String get logConfirmDumpBlack => '블랙 덤프가 기록되었습니다.';

  @override
  String get logFullHintBlack => '완전히 비었습니다';

  @override
  String get logRowBlack => '검은 물';

  @override
  String get logWhenEyebrow => 'WHEN';

  @override
  String get logWhenNow => '지금';

  @override
  String get logWhenHint => '이러한 상황이 발생한 때 변경';

  @override
  String get logWhenFuture => '과거의 시간을 선택하세요. 항목이 지금보다 늦게 발생할 수 없습니다.';

  @override
  String logWhenSemantic(String when) {
    return '발생한 $when';
  }

  @override
  String get recoveryVaultTitle => '시작하는 중fresh';

  @override
  String get recoveryVaultBody =>
      '이 장치는 이전 데이터베이스를 잠금 해제할 수 없어 새 데이터베이스가 시작되었습니다.아무것도 삭제되지 않았습니다. 이전 파일은 앱 저장소 내부에 vantera.sqlite.orphaned로 보관되었으며 지원팀에서 복구 방법을 알려드릴 수 있습니다.';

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
