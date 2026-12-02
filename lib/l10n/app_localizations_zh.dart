// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class LZh extends L {
  LZh([String locale = 'zh']) : super(locale);

  @override
  String get appTitle => 'Vantera';

  @override
  String get autonomyEyebrow => '离网时长';

  @override
  String lastUpdated(String date) {
    return 'paused·上次更新$date';
  }

  @override
  String get notUpdating => '已暂停';

  @override
  String get logCtaEmpty => '尚未记录任何内容。直到您记录填充为止的估计。';

  @override
  String logCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个已记录条目·提高模型精度',
      one: '已记录 1 个条目·提高模型精度',
    );
    return '$_temp0';
  }

  @override
  String get logAFillOrDump => '记录填充或转储';

  @override
  String get sevenDayPlan => '七天计划';

  @override
  String get sevenDayPlanHint => '打开完整计划';

  @override
  String get solarUnavailable => '太阳能预报不可用.';

  @override
  String get solarUnavailableKnown => '使用您设置的典型产量.';

  @override
  String get syncedNoForecast => '已同步。太阳能预报仍然不可用。';

  @override
  String failureOffline(String feature) {
    return '$feature 无法离线使用。';
  }

  @override
  String failureStorageFull(String feature) {
    return '您的手机空间不足，因此无法保存 $feature。';
  }

  @override
  String failureClockSkew(String feature) {
    return '您手机的时钟已更改，因此 $feature 已重新计算。';
  }

  @override
  String failurePermissionRevoked(String feature) {
    return '$feature 需要已关闭的权限。';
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
    return '$feature不可用.';
  }

  @override
  String get retry => '重试';

  @override
  String get online => '在线';

  @override
  String offlineWith(String detail) {
    return '离线。$detail';
  }

  @override
  String get allSynced => '全部已同步';

  @override
  String toSync(int count) {
    return '$count 至同步';
  }

  @override
  String paywallSetUp(String rig) {
    return '$rig — 设置';
  }

  @override
  String paywallWelcomeBack(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '欢迎回来 — 您的 $count 日志和您的模型位于您离开的位置他们。',
      one: '欢迎回来 — 您的 1 条日志和您的模型位于您离开的位置。',
    );
    return '$_temp0';
  }

  @override
  String paywallHeadline(String duration) {
    return '你今天在$duration。';
  }

  @override
  String get paywallPromise =>
      '它随着天气和你记录的每次填充而变化。Vantera 保持了正确的做法，并在耗尽之前指定了停止位置。';

  @override
  String get gateEyebrow => '仅限订阅者';

  @override
  String get gateUnlock => 'See plans →';

  @override
  String get gateKeepsYourData => '新订阅者免费试用。随时取消——无论哪种方式，你的日志都会保留在这部手机上。';

  @override
  String get gateLogTitle => '这就是你的号码。';

  @override
  String get gateLogBody =>
      '你记录的每次填充和倾倒都会教会这辆货车的模型——你的淋浴、你的冰箱。如果没有它们，我们将使用其他人的平均值。';

  @override
  String get gateMapTitle => '水、垃圾场和丙烷，在您已经行驶的道路上。';

  @override
  String get gateMapBody =>
      '根据您的货车实际行驶的站点进行过滤，并按绕道排名，保存到手机中 - 因此地图在没有信号的山谷中仍然可以使用。';

  @override
  String get gateBuildTitle => '在花钱之前更换货车。';

  @override
  String get gateBuildBody => '移动油箱、电池或阵列并观察日子答案——与你的实时数字相同的算术。在这里比在研讨会上更便宜。';

  @override
  String get gateForecastTitle => '知道你用完的那一天。提前.';

  @override
  String get gateForecastBody =>
      '七天的阳光、天气和你自己的使用情况，逐小时模拟。它列出了日子、用完的东西以及首先要停的地方。';

  @override
  String get gateHomeTitle => '你的电话号码，实时。';

  @override
  String get gateHomeBody =>
      '那是你的货车背后的模糊——你的坦克，你的电池，你所在的天气，每天都会重新计算。这是真实的；它只是还没有运行。';

  @override
  String get gateResourceTitle => '一辆坦克的整个故事。';

  @override
  String get gateResourceBody => '它包含什么，您实际使用什么，我们有多确定，以及您记录的每个填充的趋势。';

  @override
  String get gateServiceTitle => '关于此站点的所有信息。';

  @override
  String get gateServiceBody => '它需要什么，花费多少钱，当有人最后发现它工作时，以及它与您的路线到底有多远。';

  @override
  String get gateRegionsTitle => '在没有信号的地方绘制地图。';

  @override
  String get gateRegionsBody =>
      '下载一个区域 - 平铺，停靠点和预报 - 每个屏幕都保持工作在渡轮上和轨道的远端。您选择存储的内容，然后查看其费用。';

  @override
  String get gateMyData => '导出或删除我的数据';

  @override
  String get accountTitle => '您的数据';

  @override
  String get paywallClose => '关闭';

  @override
  String get paywallCloseHint => '取消报价。该应用程序不再为您解决问题；没有删除任何内容，您仍然可以导出所有内容。';

  @override
  String guessGapTitle(String delta) {
    return '您被 $delta 淘汰了。';
  }

  @override
  String guessGap(String guess, String actual) {
    return '您猜对了 $guess。您现在在 $actual。每次您记录填充时，这个差距都会缩小。';
  }

  @override
  String get tuneDiscoveryTitle => '您自己解决了这个问题。';

  @override
  String tuneDiscovery(String control, String value, String duration) {
    return '$control在$value带您到$duration.';
  }

  @override
  String get variantPersonal => '这是您的货车号码，而不是经验法则。';

  @override
  String get variantLoss => '如果没有订阅，它只是一个屏幕截图 - 在您停止的那天冻结。无论哪种方式，您的日志都属于您。';

  @override
  String get variantSocial => '每次您记录填充时，它都会变得更加清晰。我们的平均值永远不会。';

  @override
  String calibrationFills(int count, String resource) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 更多填充，您的 $resource 费率可以测量，而不是估计',
      one: '再填充一次，您的 $resource 费率可以测量，而不是估计',
    );
    return '$_temp0';
  }

  @override
  String get paywallSeePlans => '查看价格→';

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
  String get trialTimelineEyebrow => '免费试用如何运作';

  @override
  String get trialTodayWhen => '今天';

  @override
  String trialTodayWhat(String offer) {
    return '$offer 现在开始。一切都会解锁，并且您无需付费。';
  }

  @override
  String get trialEndsWhen => '然后';

  @override
  String get trialEndsWhat => '除非您取消，否则它将按上述价格续订 - 在“设置”中轻按两次。';

  @override
  String get benefitsEyebrow => '您将获得什么';

  @override
  String get benefitLearnsTitle => '它将成为您的货车，而不是普通的货车';

  @override
  String get benefitLearnsBody =>
      '您的第一个条目移动的数字比其他任何条目都多；每次填充后，它会交换我们对您的淋浴、冰箱和冬天的估计';

  @override
  String get benefitLiveTitle => '一个保持不变的数字';

  @override
  String get benefitLiveBody => '每天根据您实际所在的天气重新计算，而不是您出发的';

  @override
  String get benefitPlanTitle => '发生之前的一周';

  @override
  String get benefitPlanBody => '每小时模拟七天：哪一天您会干涸，什么首先耗尽';

  @override
  String get benefitWaterTitle => '您的水、垃圾和丙烷路线';

  @override
  String get benefitWaterBody => '停靠点过滤到您的货车所经过的地方，按绕道排名，保存到手机';

  @override
  String get benefitOfflineTitle => '在没有信号的情况下工作';

  @override
  String get benefitOfflineBody => '下载一个区域，每个屏幕仍然在该手机上离线计算';

  @override
  String get planAnnual => '年度';

  @override
  String get planMonthly => '每月';

  @override
  String get bestValue => '最佳VALUE';

  @override
  String get periodYear => '年';

  @override
  String get periodMonth => '月';

  @override
  String planPerYear(String price) {
    return '$price /年';
  }

  @override
  String planPerMonth(String price) {
    return '$price / 月';
  }

  @override
  String planIntroThen(String offer, String price) {
    return '$offer，然后 $price';
  }

  @override
  String planPerMonthBilledYearly(String perMonth) {
    return '$perMonth/月，按年计费';
  }

  @override
  String planPerMonthSaving(String perMonth, int percent) {
    return '$perMonth/月，按年计费 — 比每月';
  }

  @override
  String autoRenewIntro(String offer, String price) {
    return '$offer 少 $price%，然后 $price。自动续订直至取消。可以随时在“设置”中取消，至少在续订前 24 小时内取消。';
  }

  @override
  String autoRenew(String price) {
    return '$price。自动续订直至取消。可以随时在“设置”中取消，至少在续订前 24 小时内取消。';
  }

  @override
  String get checkingPrices => '与商店检查价格...';

  @override
  String get priceUnreachable => '无法联系到商店，因此我们无法向您显示将收取的价格。有信号时重试。';

  @override
  String get buying => '稍等...';

  @override
  String get checkingPrice => '检查价格...';

  @override
  String get priceUnavailable => '价格不可用';

  @override
  String get priceUnavailableHint => '在商店确认价格之前不可用';

  @override
  String startFree(String offer) {
    return '开始$offer';
  }

  @override
  String subscribeFor(String price) {
    return '订阅 — $price';
  }

  @override
  String get noChargeToday => '今天不收费。在“设置”中随时取消。';

  @override
  String get restorePurchases => '恢复购买';

  @override
  String get restoring => '与商店核实...';

  @override
  String get terms => '条款';

  @override
  String get privacy => '隐私';

  @override
  String couldNotOpen(String url) {
    return '无法打开$url';
  }

  @override
  String get storeNoConnectionPurchase => '与商店没有连接。没有收取任何费用。';

  @override
  String get storeFailedPurchase => '商店无法完成该操作。未收取任何费用。';

  @override
  String get storePurchasePending => '您的购买正在等待批准。一旦获得批准，一切都会自动解锁。';

  @override
  String get restored => '已恢复。一切就绪。';

  @override
  String get nothingToRestore => '此商店帐户上没有任何可恢复的内容。';

  @override
  String get storeNoConnectionRestore => '没有与商店的连接。有信号时重试。';

  @override
  String get storeFailedRestore => '商店无法检查。请稍后重试。';

  @override
  String trialEndsOn(String date) {
    return '您的试用结束$date.';
  }

  @override
  String get sinceYouStarted => '自您开始';

  @override
  String fillsLogged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '填充和转储记录',
      one: '填充或转储记录',
    );
    return '$_temp0';
  }

  @override
  String yourRealUse(String resource, String confidence) {
    return '$resource — 您的实际用途，$confidence';
  }

  @override
  String perDay(String amount) {
    return '$amount/天';
  }

  @override
  String get modelAccuracy => '模型准确度，根据您自己的日志测量';

  @override
  String get nothingToDo => '如果您想继续，则无需执行任何操作。';

  @override
  String planStartsOn(String date) {
    return '您的计划于 $date 开始。如果您想继续，则无需执行任何操作。';
  }

  @override
  String get soundsGood => '听起来不错';

  @override
  String get managePlan => '管理计划';

  @override
  String get recoveryEyebrow => '有问题';

  @override
  String recoveryTitle(String app) {
    return '$app无法启动。';
  }

  @override
  String get recoveryBody =>
      '您的日志仍在这部手机上 - 应用程序现在无法打开。发送下面的报告是找回他们的最快方法，它不包含位置数据，也不包含任何有关您停车位置的信息。';

  @override
  String get recoverySend => '发送报告';

  @override
  String get recoverySendFailed =>
      'Couldn\'t open the share sheet. Try again, or contact support.';

  @override
  String get recoveryStartOver => '重新开始';

  @override
  String get recoveryStartOverWarning =>
      '重新开始会删除每个日志、每个下载的区域和您的货车设置。它无法撤消，并且您的订阅不受影响 - 之后从付费专区恢复它。';

  @override
  String get recoveryDeleting => '删除…';

  @override
  String get recoveryConfirmDelete => '是的，删除所有内容并重新启动';

  @override
  String get cancel => '取消';

  @override
  String get recoveryDoneTitle => '完成';

  @override
  String recoveryDoneBody(String app) {
    return '完全关闭$app并再次打开它以完成设置。';
  }

  @override
  String get ok => 'OK';

  @override
  String gaugeOpensDetail(String resource) {
    return '打开$resource 详细信息';
  }

  @override
  String chartDayValue(
    String weekday,
    String date,
    String amount,
    String unit,
  ) {
    return '$weekday $date：$amount $unit';
  }

  @override
  String chartDayEmpty(String weekday, String date) {
    return '$weekday $date：没有记录';
  }

  @override
  String chartEstimatePerDay(String amount, String unit) {
    return '估计每天$amount $unit';
  }

  @override
  String chartEmpty(int days) {
    return '日常使用图表。过去 $days 天没有记录任何内容。';
  }

  @override
  String chartSummary(int days, int measured) {
    return '每日使用图表，$days 天，测量了 $measured 个。';
  }

  @override
  String get quickLog => '快速日志';

  @override
  String get backToActions => '返回操作列表';

  @override
  String get undo => '撤消';

  @override
  String get logNotSaved => '没有保存。未记录任何内容 — 再试一次。';

  @override
  String get entryDeleted => '条目已删除。';

  @override
  String get deleteFailed => '无法删除它。它仍在您的日志中。';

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
  String get routeNotFoundTitle => '该链接不起作用';

  @override
  String get routeNotFoundBody => '它指向此版本的应用程序没有的地方。您的数据没有任何问题。';

  @override
  String get routeNotFoundAction => '去我的货车';

  @override
  String get genericErrorTitle => '出了点问题';

  @override
  String get genericErrorBody => '应用程序的这一部分停止工作。重新启动应用程序通常可以解决该问题。';

  @override
  String get storeManageUnavailable => '无法打开商店。从设备的帐户设置管理您的订阅。';

  @override
  String get mapLayersFailed => '地图已加载，但其停靠点未加载。';

  @override
  String get stopsNearYou => '您附近的停靠点';

  @override
  String get rankedByDetour => '按绕道而不是距离排名。';

  @override
  String get showMap => '显示地图';

  @override
  String get showList => '显示列表';

  @override
  String get downloadThisArea => '下载此区域';

  @override
  String get water => '水';

  @override
  String get grey => '灰色';

  @override
  String get propane => '丙烷';

  @override
  String get power => '电力';

  @override
  String get filterOnRoute => '在路线';

  @override
  String get filterFree => '免费';

  @override
  String get filterHideBlocked => '隐藏被封锁';

  @override
  String get downloadAreaTitle => '下载此区域';

  @override
  String get downloadEstimating => '计算出这将花费你多少费用.';

  @override
  String downloadSize(String size) {
    return '关于$size，包括该区域的站点和预测.';
  }

  @override
  String get downloadNoPointSource => '此版本没有配置停止源 - 仅地图图块，并且将保存预测。';

  @override
  String get downloadKeepOpen => '保持此屏幕打开。取消将删除迄今为止已删除的内容。';

  @override
  String get downloadStart => '下载';

  @override
  String get downloadCancel => '取消下载';

  @override
  String get downloadCancelConfirm =>
      'Stop here? What has come down so far is removed.';

  @override
  String get downloadNeedsArea =>
      'No area to download yet — pan the map or wait for your location.';

  @override
  String downloadProgress(String size, int percent) {
    return '$size·$percent%';
  }

  @override
  String get downloadStageTiles => '地图图块…';

  @override
  String get downloadStagePoints => '停止…';

  @override
  String get downloadStageForecast => '预测…';

  @override
  String get downloadStageDone => '正在完成…';

  @override
  String downloadDone(String size, int stops) {
    return '已下载。$size 为 $stops 站 — 该区域目前无信号。';
  }

  @override
  String get downloadFailed => '该下载未完成。无论下来的内容都在存储屏幕上，可以删除。';

  @override
  String get downloadsTitle => '下载';

  @override
  String get downloadsEmpty =>
      '尚未下载任何内容。从地图上下载一个区域，它可以在没有信号的情况下工作 - 图块、停靠点和天气预报一起工作。';

  @override
  String get onThisPhone => '在此手机上';

  @override
  String get interrupted => 'Interrupted';

  @override
  String regionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 区域',
      one: '1 区域',
    );
    return '$_temp0';
  }

  @override
  String stopCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 停止',
      one: '1 停止',
    );
    return '$_temp0';
  }

  @override
  String estimatedSize(String size) {
    return '$size est.';
  }

  @override
  String deleteRegion(String name) {
    return '删除 $name';
  }

  @override
  String deleteRegionTitle(String name) {
    return '删除 $name?';
  }

  @override
  String deleteRegionBody(String size) {
    return '释放 $size。地图及其站点在此区域停止离线工作。';
  }

  @override
  String calibrationWithin(String percent) {
    return '尺寸估计值与实际尺寸相差 $percent% 以内。';
  }

  @override
  String calibrationUnder(String percent) {
    return '尺寸估计值已偏离 $percent%（低估）。';
  }

  @override
  String calibrationOver(String percent) {
    return '尺寸估计值已偏离 $percent%（高估）。';
  }

  @override
  String get accountHeading => 'ACCOUNT';

  @override
  String get accountChecking => '检查您的帐户…';

  @override
  String get accountSignedIn => '已登录。您的日志同步到其他设备。';

  @override
  String get accountNone =>
      '没有帐户。一切正常，一切都保留在这部手机上。仅当您想要第二台设备或丢失这台设备后想找回时，才添加一台。';

  @override
  String get accountCreate => '创建帐户';

  @override
  String get accountCreateDetail => '密码、Apple、Google 或电子邮件链接。没有密码。';

  @override
  String get accountCreateUnavailable => '此版本尚不可用。一切都无需任何操作 - 您的数据存储在这部手机上。';

  @override
  String get accountSignOut => '注销';

  @override
  String get accountSignOutDetail => '保留此手机上的所有日志。';

  @override
  String get accountExport => '导出我的数据';

  @override
  String get accountExportDetail => '此应用程序保存的每一行，作为 JSON.';

  @override
  String get accountManage => '管理订阅';

  @override
  String get accountManageDetail => '打开商店。取消是在那里完成的，而不是在这里。';

  @override
  String get accountDelete => '删除所有内容';

  @override
  String get accountDeleteDetail => '帐户和所有本地数据。首先导出 - 这是最终版本。';

  @override
  String get accountSignedInToast => '已登录。没有任何内容被移动。';

  @override
  String get accountOffline => '没有连接。与此同时，您的数据在这里是安全的，没有任何改变。';

  @override
  String get accountFailed => '那没有完成。什么都没有改变。';

  @override
  String get deleteAllTitle => '删除所有内容？';

  @override
  String get deleteAllBody => '每条日志，你的货车资料和你的帐户。此操作无法撤消，我们这边最多需要 30 天才能完成。';

  @override
  String get coldTitle => '您需要多少天才能搬家？';

  @override
  String get coldBody => '大多数货车居民都在猜测。你即将知道.';

  @override
  String get coldCta => '设置我的货车';

  @override
  String get coldCtaHint => '三个问题，然后你的号码';

  @override
  String get coldFootnote => '大约一分钟·没有帐户，没有卡';

  @override
  String get onboardingContinue => '继续';

  @override
  String get onboardingBack => '返回';

  @override
  String get onboardingReviewEyebrow => '回顾';

  @override
  String onboardingStepEyebrow(int step, int total) {
    return '第$step / $total';
  }

  @override
  String get onboardingReviewSpoken => '查看您的答案';

  @override
  String onboardingStepSpoken(int step, int total) {
    return '$total';
  }

  @override
  String onboardingAnnouncement(String step, String title) {
    return '$step的第$step步。$title';
  }

  @override
  String get rigTitle => '哪辆货车？';

  @override
  String get rigSubtitle => '选择您的基本车辆 - 我们已经知道其规格。';

  @override
  String get rigSearchLabel => '按品牌或型号搜索货车';

  @override
  String get rigSearchHint => '搜索货车';

  @override
  String get rigNoMatches => '没有该名称的货车。在下面手动输入其规格 - 门板上的四个数字，我们将它们视为工厂数据。';

  @override
  String rigRowSemantic(String name, String sub, int position, int total) {
    return '$name、$sub。$position 的 $total';
  }

  @override
  String get rigManualFigures => '您的数据 — 根据您的 V5C 或标题检查';

  @override
  String get rigFactoryData => '从工厂数据确认';

  @override
  String rigPayloadLine(String payload, String gvwr) {
    return '__有效负载的 PH_0__ · GVWR $gvwr';
  }

  @override
  String get rigContinueHintDisabled => '首先选择一辆货车';

  @override
  String get rigContinueHint => '转到您的系统';

  @override
  String get rigFieldWheelbase => '轴距(毫米)';

  @override
  String get rigFieldRoof => '车顶高度(毫米)';

  @override
  String get rigFieldKerb => '路缘重量(公斤)';

  @override
  String get rigFieldGvwr => 'GVWR（公斤）';

  @override
  String get rigManualName => '我的货车';

  @override
  String get rigManualSub => '手动输入';

  @override
  String get rigUseTheseSpecs => '使用这些规格';

  @override
  String get rigSpecsSaved => '保存的规格-从这里开始视为工厂数据。';

  @override
  String rigErrorMissing(String field) {
    return '输入$field.';
  }

  @override
  String rigErrorRange(String field, int min, int max, String unit) {
    return '$field应在$min和$max之间$unit.';
  }

  @override
  String get rigErrorPayload => 'GVWR 必须大于整备质量，否则有效负载为零或负值。';

  @override
  String get rigFieldNameWheelbase => '轮距';

  @override
  String get rigFieldNameRoof => '车顶高度';

  @override
  String get rigFieldNameKerb => '路缘重量';

  @override
  String get rigFieldNameGvwr => 'GVWR';

  @override
  String get systemsTitle => '您的系统';

  @override
  String systemsSubtitle(String rig) {
    return '默认值是 $rig 构建的典型值。根据您的情况进行调整。';
  }

  @override
  String get systemsContinueHint => '转到船上人员';

  @override
  String systemsUnitsLabel(String units) {
    return '$units单位';
  }

  @override
  String get systemsWeightTitle => '重量，一切齐全';

  @override
  String systemsWeightValue(String total, String limit) {
    return '$total of $limit';
  }

  @override
  String get systemsWeightNote => '根据您的数字加上典型的换算估算。这里没有什么可以阻止你建造它。';

  @override
  String get systemsFreshWater => '淡水';

  @override
  String get systemsFreshWaterSemantic => '淡水容量';

  @override
  String get systemsGreyTank => '灰罐';

  @override
  String get systemsGreyTankSemantic => '灰罐容量';

  @override
  String get systemsGreyCassette => '卡带';

  @override
  String get systemsGreyBlack => '黑罐';

  @override
  String get systemsGreyNone => '无';

  @override
  String get systemsBattery => '休闲电池';

  @override
  String get systemsBatterySemantic => '休闲电池容量';

  @override
  String systemsBatteryAh(String ah) {
    return '$ah Ah';
  }

  @override
  String systemsBatteryAmpHours(String ah) {
    return '$ah安培小时';
  }

  @override
  String get systemsChemLifepo4 => 'LiFePO₄';

  @override
  String get systemsChemAgm => 'AGM';

  @override
  String get systemsChemLead => '铅酸';

  @override
  String systemsChemNoteLifepo4(String usable) {
    return 'LiFePO₄为您提供〜90％的- $usable Ah可用。';
  }

  @override
  String systemsChemNoteAgm(String usable) {
    return 'AGM为您提供〜50％的- $usable Ah可用。';
  }

  @override
  String get systemsChemNoteLead => '铅酸为您提供〜50％，并且讨厌深循环。';

  @override
  String get systemsSolar => '太阳能阵列';

  @override
  String get systemsSolarSemantic => '太阳能阵列尺寸';

  @override
  String systemsSolarW(String watts) {
    return '$watts W';
  }

  @override
  String systemsSolarWatts(String watts) {
    return '$watts瓦';
  }

  @override
  String systemsBottleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 瓶',
      one: '1 瓶',
    );
    return '$_temp0';
  }

  @override
  String get systemsHeaterLabel => '加热器燃料';

  @override
  String get systemsHeaterDiesel => '柴油';

  @override
  String get systemsHeaterPropane => '丙烷';

  @override
  String get systemsHeaterNote => '柴油加热器仍然为其风扇供电 - 它只是永远不会接触您的瓶子。';

  @override
  String get widgetPromptEyebrow => '您的号码，在APP';

  @override
  String get widgetPromptTitle => '将其放在主屏幕上。';

  @override
  String get widgetPromptIos => '触摸并按住主屏幕，点击编辑，然后添加小部件 - 并搜索 Vantera。';

  @override
  String get widgetPromptAndroid => '触摸并按住主屏幕，点击小部件，然后找到 Vantera。';

  @override
  String get widgetPromptDismiss => '知道了';

  @override
  String get payoffEyebrow => '您的真实水平';

  @override
  String payoffChange(String from, String to) {
    return '$from →$to';
  }

  @override
  String get payoffBody => '这是今天您刚刚记录的水平的计划，而不是满箱的计划。其余的仍然假设已满，直到您记录它们为止。';

  @override
  String get heroDeltaYesterday => '自昨天起';

  @override
  String heroDeltaDaysAgo(int days) {
    return '自$days天前';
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
    return '$resource是今天决定的。';
  }

  @override
  String get heroDeltaHint => '打开你的7天plan';

  @override
  String get crewTitle => '谁在船上？';

  @override
  String get crewSubtitle => '与人一起的水和电力秤。';

  @override
  String get crewSolo => '只有我';

  @override
  String get crewDuo => '我们两个';

  @override
  String get crewKids => '两个+孩子';

  @override
  String get crewDog => '+狗';

  @override
  String get crewDogLabel => '带着狗旅行';

  @override
  String get crewContinueHint => '转到你的答案，检查';

  @override
  String get summaryTitle => '检查一遍.';

  @override
  String get summarySubtitle => '点击任何内容来更改它。这个数字就只有这个了.';

  @override
  String get summaryVan => 'Van';

  @override
  String get summaryNotChosen => '未选';

  @override
  String summaryGreyValue(String size, String type) {
    return '$size · $type';
  }

  @override
  String get summaryBattery => '电池';

  @override
  String summaryBatteryValue(String ah, String chem) {
    return '$ah 啊· $chem';
  }

  @override
  String get summarySolar => '太阳能';

  @override
  String summaryPropaneValue(String bottles, String size) {
    return '$bottles ×$size';
  }

  @override
  String get summaryCrew => 'Crew';

  @override
  String get summaryWeightNote => '体重不会改变你离网的日子——它会改变你是否合法。';

  @override
  String summaryRowSemantic(String label, String value) {
    return '$label：$value';
  }

  @override
  String summaryRowSemanticDetail(String label, String value, String detail) {
    return '$label：$value，$detail';
  }

  @override
  String get summaryEdit => '编辑';

  @override
  String get summaryGuessEyebrow => '在我们告诉你之前';

  @override
  String get summaryGuessQuestion => '你认为你能坚持多少天？';

  @override
  String get summaryGuessNote => '没有错误的答案 - 我们只是首先想要你的直觉。';

  @override
  String get summaryGuessTwoDays => '2天';

  @override
  String get summaryGuessFourDays => '4天';

  @override
  String get summaryGuessWeek => '一周';

  @override
  String get summaryGuessWeekOrMore => '一周或更长';

  @override
  String get summaryGuessWeekLabel => 'A周';

  @override
  String get summaryGuessLongerLabel => '更长';

  @override
  String get summaryCtaDisabled => '在上面选择一个猜测';

  @override
  String get summaryCta => '显示数字';

  @override
  String get summaryCompleteFailed => '没有保存。再试一次。';

  @override
  String get locationBackTooltip => '返回您的号码';

  @override
  String get locationPrivacy => '没有上传任何内容。您的位置永远不会离开手机。';

  @override
  String get locationOpenDeviceSettings => '打开设备设置';

  @override
  String get locationOpenAppSettings => '打开应用程序设置';

  @override
  String get locationFinding => '找到您...';

  @override
  String get locationAllow => '允许位置';

  @override
  String get locationTryAgain => '重试';

  @override
  String get locationNotNow => '现在不行';

  @override
  String get locationContinueWithout => '没有它继续';

  @override
  String get locationAskTitle => '我们需要你的位置做一件事：阳光。';

  @override
  String get locationAskBody => '太阳能发电量因纬度和季节而发生巨大变化。如果没有它，我们就会猜测你的功率。';

  @override
  String get locationGrantedTitle => '明白了。';

  @override
  String get locationGrantedBody => '你的太阳能数据现在使用的是你实际所在位置的太阳。';

  @override
  String get locationApproximateDetail =>
      '你的手机给了我们一个大概的位置，这就是太阳能模型所需要的——精确到几公里的纬度比预测本身要精确得多。';

  @override
  String get locationDeniedTitle => '没问题——一切仍然有效。';

  @override
  String get locationDeniedBody => '太阳能回落到典型的平季一天，一年中的大部分时间大致正确，冬季保守。';

  @override
  String get locationDeniedDetail => '您可以稍后从设置中打开位置，并且数字会在您打开时锐化。';

  @override
  String get locationBlockedTitle => '此应用程序的位置已被阻止。';

  @override
  String get locationBlockedBody => '您的手机将不会再次显示权限对话框 - 必须在“设置”中更改它。';

  @override
  String get locationBlockedDetail => '如果您愿意，可以继续不使用它。太阳能恢复到典型的平季日，其他一切都不受影响。';

  @override
  String get locationServiceOffTitle => '位置服务关闭。';

  @override
  String get locationServiceOffBody =>
      '这是一个设备范围的开关，而不是应用程序权限 - 没有应用程序可以看到你在哪里，直到它重新打开。';

  @override
  String get locationServiceOffDetail => '如果你愿意，可以在没有它的情况下继续。太阳能回落到典型的平季日。';

  @override
  String get locationNoFixTitle => '无法修复。';

  @override
  String get locationNoFixBody => '已授予许可，但您的手机现在没有位置 - 通常是在室内、地下或冷启动。';

  @override
  String get locationNoFixDetail => '再试一次，或继续：下次您在可以看到天空的地方打开应用程序时，我们会捡起它。';

  @override
  String get keepMyNumberLive => '开始我的免费试用';

  @override
  String get explainTitle => '算术';

  @override
  String get explainSubtitle => '我们展示我们的作品。无论如何，您都会检查它。';

  @override
  String get explainEstimates =>
      '这些是根据您的设置进行的估计。记录你的填充情况，这对你来说是特定的——到第五次填充时，十分之六的货车在 8% 以内，六周后六分之五的货车。';

  @override
  String get explainWhyThisOne => '为什么这个';

  @override
  String explainBinding(String binding) {
    return '每一个都将容量除以费率。$binding 给出最小的答案，因此它是您的极限。';
  }

  @override
  String explainCloseCall(String names) {
    return '其中每一个都将容量除以速率。$names 落在彼此的边缘内，因此我们不会假装知道您先击中了哪一个。记录几次填充会将它们分开。';
  }

  @override
  String explainHeadroom(String resource, String duration, String days) {
    return '接下来是 $resource，在 $duration — $days 天您未使用的净空空间。';
  }

  @override
  String explainListAnd(String items, String last) {
    return '$items 和 $last';
  }

  @override
  String explainResourceSemantic(
    String label,
    String days,
    String confidence,
    String cap,
    String rate,
  ) {
    return '$label、$days、$confidence。$cap。$rate';
  }

  @override
  String explainBetween(String low, String high) {
    return '在$low和$high';
  }

  @override
  String get revealYourAutonomy => '之间__您可以留在外面';

  @override
  String revealYouSaid(String guess) {
    return '您说过$guess';
  }

  @override
  String revealHeroSemantic(String duration) {
    return '您可以留在外面$duration';
  }

  @override
  String revealGapMore(String delta) {
    return '比您想象的多$delta。';
  }

  @override
  String revealGapLess(String delta) {
    return '就是$delta 比您想象的少。';
  }

  @override
  String revealGapAtLeastMore(String delta) {
    return '这至少比您想象的多 $delta。';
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
    return '这至少比您想象的少 $delta。';
  }

  @override
  String horizonUntil(String weekday) {
    return '您在 $weekday 之前一切都很好。';
  }

  @override
  String get horizonTodayMorning => '您今天早上跑干了。';

  @override
  String get horizonTodayAfternoon => '您今天下午跑干了。';

  @override
  String get horizonTodayEvening => '今晚你会干涸。';

  @override
  String get horizonTodayNight => '今晚你会干干。';

  @override
  String get horizonTomorrowMorning => '明天早上会干干。';

  @override
  String get horizonTomorrowAfternoon => '明天下午会干干。';

  @override
  String get horizonTomorrowEvening => '明天晚上会干干。';

  @override
  String get horizonTomorrowNight => '明天晚上会干干。';

  @override
  String get horizonBeyond => '一个多星期了。当预测到来时，我们会缩小范围。';

  @override
  String get revealSharpenSolar => '增强我的太阳能';

  @override
  String get revealSkip => '跳到结果';

  @override
  String get revealWhatWouldFixIt => '什么会给我更长的时间？';

  @override
  String get revealWhatWouldFixItHint => '移动你的构建并观察接下来的数字';

  @override
  String get tuneTitle => '什么会给你更长的时间？';

  @override
  String get tuneSubtitle => '移动任何东西。数字如下：';

  @override
  String get tuneDisclaimer => '这里没有任何东西会改变你的构建——它与你可能拥有的货车的算术运算相同。';

  @override
  String get tuneHowWeGotThis => '我们是如何得到这个';

  @override
  String get tuneFreshWater => '淡水';

  @override
  String get tuneGreyWater => '灰水';

  @override
  String get tuneGreyTank => '灰罐';

  @override
  String get tunePropaneBottles => '丙烷瓶';

  @override
  String get tuneSolar => '太阳能';

  @override
  String get tuneBattery => '电池';

  @override
  String tuneWatts(String value) {
    return '$value W';
  }

  @override
  String tuneAmpHours(String value) {
    return '$value 啊';
  }

  @override
  String get confirmedTitle => '您已加入。审判已开始。';

  @override
  String get confirmedTrialEndsPrefix => '您的审判于';

  @override
  String get confirmedRemindSuffix => '结束。可以随时在商店的订阅设置中取消。';

  @override
  String get confirmedLogFirstPrefix => '首先要做的一件事：记录当前的水位。这就是我们的估计变成';

  @override
  String get confirmedYour => '你的';

  @override
  String get confirmedNumberSuffix => '数字的原因。';

  @override
  String get confirmedLogMyLevels => '记录我的水平';

  @override
  String get confirmedLater => '我稍后再做';

  @override
  String get logActionFillWater => '填充淡水';

  @override
  String get logActionDumpGrey => '倾倒灰色';

  @override
  String get logActionFillPropane => '加满丙烷';

  @override
  String get logActionShorePower => '岸电';

  @override
  String get logConfirmFillWater => '淡水记录.';

  @override
  String get logConfirmDumpGrey => '灰色转储记录.';

  @override
  String get logConfirmFillPropane => '丙烷记录.';

  @override
  String get logConfirmShorePower => '岸电记录.';

  @override
  String get logFullHintWater => '填充到顶部';

  @override
  String get logFullHintGrey => '完全清空';

  @override
  String get logFullHintPropane => '瓶子已满';

  @override
  String get logFullHintPower => '电池已满';

  @override
  String get logModeFilledUp => '已充满';

  @override
  String get logModeEmptied => '已清空';

  @override
  String get logModeAdded => '已添加';

  @override
  String get logModeDumped => '已转储';

  @override
  String get logModeTankReads => '水箱读取';

  @override
  String get logIt => '日志它';

  @override
  String get logStepLess => '更少';

  @override
  String get logStepMore => '更多';

  @override
  String get logExactTitle => '准确金额';

  @override
  String get logExactHint => '输入准确金额';

  @override
  String logExactRange(String min, String max) {
    return '输入$min和$max';
  }

  @override
  String logLevelSemantic(String action) {
    return '$action级别__';
  }

  @override
  String logPercentSemantic(int percent) {
    return '$percent百分比';
  }

  @override
  String logAmountSemantic(String action, String amount) {
    return '$action之间的数字，$amount';
  }

  @override
  String get modelShiftEyebrow => '模型成熟';

  @override
  String modelShiftLead(String noun) {
    return '您的实际 $noun 是';
  }

  @override
  String modelShiftRate(String rate) {
    return '$rate/天';
  }

  @override
  String modelShiftMiddle(String prior) {
    return '，而不是我们假设的 $prior 。您的号码';
  }

  @override
  String modelShiftGain(String days, String direction) {
    return '刚刚有$days天$direction';
  }

  @override
  String get modelShiftLonger => '更长';

  @override
  String get modelShiftShorter => '更短';

  @override
  String get modelShiftBody => '我们已经获得了足够的数据。从估计值切换到实际消耗量。';

  @override
  String get modelShiftNounWater => '用水';

  @override
  String get modelShiftNounGrey => '灰水生产';

  @override
  String get modelShiftNounPower => '功耗';

  @override
  String get modelShiftNounPropane => '丙烷使用';

  @override
  String get analyticsTitle => '帮助改进应用程序';

  @override
  String get analyticsBody =>
      '默认关闭。打开它会发送您到达的屏幕以及您的设置使您大致走多远，以带状而不是精确的数字。绝不是您的位置，绝不是您的日志，绝不是任何可以识别您或您的货车的信息。您可以随时再次将其关闭。';

  @override
  String get buildTitle => '您的构建';

  @override
  String get buildSubtitle => '移动任何东西。数字如下：';

  @override
  String get buildFreshWater => '淡水';

  @override
  String get buildGreyWater => '灰水';

  @override
  String get buildBattery => '电池';

  @override
  String get buildSolar => '太阳能';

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
  String get buildCrewSolo => '独奏';

  @override
  String get buildCrewTwo => '两个';

  @override
  String get buildCrewTwoKids => '两个+孩子';

  @override
  String get buildSave => '保存到我的构建';

  @override
  String get buildSaved => 'Build saved.';

  @override
  String get buildSaveFailed =>
      'Couldn\'t save your build. Your changes are still here.';

  @override
  String get buildDiscard => '丢弃';

  @override
  String get buildDiscardTitle => 'Discard changes?';

  @override
  String get buildDiscardBody =>
      'Your edited setup hasn\'t been saved. Discard it and go back to your saved build?';

  @override
  String get buildShare => '分享我的设置';

  @override
  String get shareEmpty => '计算我的货车离网能持续多久.';

  @override
  String shareFresh(String amount) {
    return '$amount新鲜';
  }

  @override
  String shareGrey(String amount) {
    return '$amount灰色';
  }

  @override
  String shareSolar(String watts) {
    return '$watts W太阳能';
  }

  @override
  String get buildOfflineMaps => '离线地图和存储';

  @override
  String get buildSubscription => '订阅';

  @override
  String get buildDiagnostics => '诊断';

  @override
  String get notifyHeading => '通知';

  @override
  String get notifyVanLabel => '你的货车';

  @override
  String get notifyVanDetail =>
      '油箱、电力和预报——仅当某些事情即将改变你能做的事情时。在这部手机上锻炼，所以他们到达时没有信号。';

  @override
  String get notifySilent => '关闭。我们不会通知您任何信息。';

  @override
  String notifyQuietHours(String from, String until, int cap) {
    return '在 $from:00 和 $until:00 之间不会发送任何内容，并且一周内不会超过 $cap。将两者都关闭，我们什么也不说。';
  }

  @override
  String get notifyOngoingLabel => '将号码放在阴影中';

  @override
  String get notifyOngoingDetail => '一个无声的永久通知，显示您还剩下多长时间。它永远不会发出声音，也不会计入每周上限。';

  @override
  String get notifyObserveLabel => '让应用程序注意到我在哪里';

  @override
  String get notifyObserveDetail =>
      '每次打开应用程序时都会修复一个位置，用于计算出您开车的日期。没有任何内容发送到任何地方。';

  @override
  String get notifyOffWhat => 'Vantera 的通知已关闭。';

  @override
  String get notifyOffKnown => '在您重新打开通知之前，什么都不会到达 - 应用程序中的其他所有内容均不受影响。';

  @override
  String get notifyOpenSettings => '打开通知设置';

  @override
  String get whatIfWouldBe => 'WOULD BE';

  @override
  String whatIfNoChange(String resource) {
    return '不移动它 - $resource 仍然先用完。';
  }

  @override
  String whatIfLimit(String resource, String days) {
    return '$resource是极限 · $days';
  }

  @override
  String get factCost => '成本';

  @override
  String get factAccess => '访问';

  @override
  String get factFitting => '配件';

  @override
  String get factWaterPressure => '水压';

  @override
  String get factOperator => '操作员';

  @override
  String get factHeightBarrier => '高度障碍';

  @override
  String get factNotKnown => '未知';

  @override
  String get disagreementTitle => '报告不同意';

  @override
  String disagreementCount(int count, String verdict) {
    return '$count ×$verdict';
  }

  @override
  String disagreementBodyNoConsensus(String counts) {
    return '$counts。这里什么都没有解决。';
  }

  @override
  String disagreementBody(String counts, String verdict) {
    return '$counts。这里什么都没有解决——最新的报告说$verdict.';
  }

  @override
  String get verdictWorking => 'working';

  @override
  String get verdictBlocked => '被封锁';

  @override
  String get verdictClosed => '永久关闭';

  @override
  String get verdictPriceChanged => '价格改变';

  @override
  String get verdictBarrierWrong => '障碍高度错误';

  @override
  String get verdictMoved => '移动';

  @override
  String get verdictBroken => '破碎';

  @override
  String get reportSheetTitle => '出了什么问题？';

  @override
  String get reportSheetNoteHint => '还有其他吗？（可选）';

  @override
  String get reportSheetTakePhoto => '拍照';

  @override
  String get reportSheetChoosePhoto => '从库中选择';

  @override
  String get photoDeniedTitle => '访问权限已关闭';

  @override
  String get photoDeniedBody =>
      'Vantera 需要访问权限才能将照片附加到您的报告中。您可以在此应用程序的手机设置中将其打开 - 照片仍保留在此手机上。';

  @override
  String get reportSheetPhotoAttached => '照片已附加·删除';

  @override
  String get reportSheetSubmit => '发送报告';

  @override
  String reportSheetPhotoRejected(String reason) {
    return '照片不可用：$reason';
  }

  @override
  String get reportSheetThanks => '已报告 - 谢谢';

  @override
  String get reportSheetRateLimited => '这是很多报告。请稍后再试。';

  @override
  String get detailOwnPhotoNote => '你的照片。存储在此手机上，不共享。';

  @override
  String get detailPhotoMissing =>
      'Your photo for this stop is no longer on this phone. Take a new one below to attach it again.';

  @override
  String get directions => '方向';

  @override
  String get details => '详细信息';

  @override
  String get detailConfirm => '确认';

  @override
  String get detailConfirmed => '已确认';

  @override
  String get detailReportProblem => '报告问题';

  @override
  String get detailConfirmThanks => '已确认-谢谢';

  @override
  String get detailConfirmFailed => '没有保存。再试一次。';

  @override
  String get detailLoadFailedTitle => '无法加载此站点';

  @override
  String get detailLoadFailedBody => '读取失败 - 该站点可能仍在这部手机上。返回并重试.';

  @override
  String get detailConfirmRateLimited => '这是很多确认。请稍后重试。';

  @override
  String noMapsApp(String coordinate) {
    return '没有地图应用程序 — $coordinate';
  }

  @override
  String noMapsAppCopied(String coordinate) {
    return '没有地图应用程序 — $coordinate 已复制';
  }

  @override
  String get detailAttribution => '数据 © OpenStreetMap 贡献者，ODbL。社区报告来自站在这里的人。';

  @override
  String get detailMissingTitle => '未下载站点';

  @override
  String get detailMissingBody => '此站点不在这部手机的任何区域中。下载它所在的区域，它就在这里，没有信号。';

  @override
  String get nearestWater => '最近的淡水';

  @override
  String get nearestGrey => '最近的灰色垃圾场';

  @override
  String get nearestPropane => '最近的丙烷';

  @override
  String get nearestHookup => '最近的连接';

  @override
  String get nearestNoLocation => '添加您的位置以查看您附近的站点';

  @override
  String get nearestNoStops => '尚未为该区域缓存站点';

  @override
  String nearestBest(String name, int minutes) {
    return '$name ·$minutes 分钟绕道';
  }

  @override
  String get listEmptyNoLocationTitle => '尚无位置';

  @override
  String get listEmptyNoLocationBody => '停靠点按照带您偏离路线的距离进行排名，因此需要知道您所在的位置。';

  @override
  String get listEmptyNoTilesTitle => '此版本中没有地图';

  @override
  String get listEmptyNoTilesBody => '此版本没有配置图块源，因此可以列出停靠点但不能绘制。排名仍然有效。';

  @override
  String get listEmptyNoDataTitle => '此处未下载任何内容';

  @override
  String get listEmptyNoDataBody => 'No stops saved for this area yet.';

  @override
  String listSemanticDetour(int minutes) {
    return '$minutes 分钟绕行';
  }

  @override
  String get listSemanticEstimated => '估计';

  @override
  String listSemanticKilometres(int km) {
    return '$km 公里远';
  }

  @override
  String listSemanticDistance(String distance) {
    return '$distance 远';
  }

  @override
  String get listSemanticBlocked => '报告阻塞';

  @override
  String minutesShort(int minutes) {
    return '$minutes 分钟';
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
    return '报告堵塞 $ago';
  }

  @override
  String freshnessVans(int count, String ago) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '由 $count 面包车确认·最后 $ago',
      one: '由 1 辆面包车确认·$ago',
    );
    return '$_temp0';
  }

  @override
  String freshnessConfirmed(String ago) {
    return '最后确认$ago';
  }

  @override
  String agoMonths(int count) {
    return '$count 个月前';
  }

  @override
  String agoWeeks(int count) {
    return '$count 周前';
  }

  @override
  String agoDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 天前',
      one: '1 天前',
    );
    return '$_temp0';
  }

  @override
  String agoHours(int count) {
    return '$count 小时前';
  }

  @override
  String get agoJustNow => '刚刚';

  @override
  String cardDetour(int minutes) {
    return '$minutes 分钟绕行';
  }

  @override
  String cardDetourEstimated(int minutes) {
    return '~$minutes 分钟绕行，估计';
  }

  @override
  String get chipPotableWater => '饮用水';

  @override
  String get chipBlack => '黑色';

  @override
  String get chipLpg => 'LPG';

  @override
  String get chipShorePower => '岸电';

  @override
  String chipHeightLimit(String height) {
    return '$height限制';
  }

  @override
  String get chipHeightUnknown => '高度未知';

  @override
  String get back => '返回';

  @override
  String get forecastTitle => '接下来7天';

  @override
  String get forecastPlanEyebrow => '计划';

  @override
  String get forecastEmpty => '还没有计划可以绘制 - 记录一两个级别然后回来。';

  @override
  String get forecastRefreshFailed =>
      'Couldn\'t refresh the forecast. Showing the last saved plan.';

  @override
  String get forecastLive => '实时预测。';

  @override
  String forecastLiveKnown(String age) {
    return '更新$age.';
  }

  @override
  String get forecastCached => '已缓存预测.';

  @override
  String forecastCachedKnown(String age) {
    return '上次更新$age — 自此后无连接。';
  }

  @override
  String get forecastClimatology => '本周部分时间没有预测。';

  @override
  String get forecastClimatologyKnown => '使用您所在位置的季节性平均值。';

  @override
  String get today => '今天';

  @override
  String get tomorrow => '明天';

  @override
  String forecastDaySemantic(
    String when,
    String limitedBy,
    String remaining,
    String weather,
  ) {
    return '$when，受限于$limitedBy，左$remaining，$weather';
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
  String get weatherTypicalSun => '典型太阳_';

  @override
  String weatherSunHours(String value) {
    return '${value}sun-h';
  }

  @override
  String weatherCelsius(String value) {
    return '$value °C';
  }

  @override
  String get rungForecast => '预测';

  @override
  String get rungCached => '缓存';

  @override
  String get rungSeasonal => '季节性';

  @override
  String get rungNoData => '无数据';

  @override
  String get spokenFreshWater => '淡水';

  @override
  String get spokenGreyWater => '灰水';

  @override
  String get spokenPower => '电力';

  @override
  String get spokenPropane => '丙烷';

  @override
  String get spokenBattery => 'the电池';

  @override
  String whyRunsOutFirst(String resource) {
    return '$resource 在这一天首先耗尽。';
  }

  @override
  String whyRange(String low, String high, String basis) {
    return '在 $low 和 $high 之间按此速度 — $basis.';
  }

  @override
  String get whyBasisToday => '今天的天气是最出名的';

  @override
  String whyBasisDay(int day) {
    return '预计 $day 天';
  }

  @override
  String caveatAssumingFull(String resources) {
    return '假设油箱已满 — $resources 尚未记录任何信息。记录一个级别，此计划将成为测量结果而不是假设。';
  }

  @override
  String caveatList(String items, String last) {
    return '$items 和 $last';
  }

  @override
  String get diagnosticsTitle => '诊断';

  @override
  String get clockSkewWhat => '您手机的时钟已移动。';

  @override
  String clockSkewKnown(String duration) {
    return '您的某些日志的日期为未来的 $duration，因此应用程序中的时间可能会出现错误，直到它赶上。您的级别和总计不受影响。';
  }

  @override
  String durationDays(int count) {
    return '$count 天';
  }

  @override
  String durationHours(int count) {
    return '$count 小时';
  }

  @override
  String get diagnosticsRecentErrors => '最近的错误';

  @override
  String get diagnosticsNoErrors => '本次会话没有出现任何问题。';

  @override
  String get diagnosticsBreadcrumbs => 'BREADCRUMBS';

  @override
  String get diagnosticsNoBreadcrumbs => '尚未记录任何内容。';

  @override
  String get diagnosticsExport => '导出支持包';

  @override
  String get diagnosticsExportHint => '打开带有报告文件的共享表。它不包含位置数据。';

  @override
  String get diagnosticsExportNoDb => '没有可导出的内容 — 此次启动时无法打开数据库。';

  @override
  String get diagnosticsExportFailed => '无法构建捆绑包。再试一次.';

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
      '捆绑包列出了计数、版本和错误消息。它绝不包含您的职位、您的日志内容或您的电子邮件。';

  @override
  String get recent => '最近';

  @override
  String get last14Days => '最近 14 天';

  @override
  String get yourLog => '您的日志';

  @override
  String get worksOffline => '离线工作·稍后同步';

  @override
  String get opensAmountEntry => '打开金额条目';

  @override
  String get filterAll => '全部';

  @override
  String get filterFresh => '新鲜';

  @override
  String get logEmptyFilteredTitle => '这里还没有';

  @override
  String get logEmptyTitle => '还没有条目';

  @override
  String get logEmptyFilteredBody => '没有为此资源记录任何内容。其他资源可能有条目。';

  @override
  String get logEmptyBody => '您的数字是根据您的设置进行的估计，直到您记录填充或转储。第一个是最能教授模型的。';

  @override
  String get logLoadFailedWhat => '您的日志无法加载。';

  @override
  String get logLoadFailedKnown => '您的条目仍保存在此手机上 - 重新启动应用程序再试一次。';

  @override
  String logReads(String amount) {
    return '读取 $amount';
  }

  @override
  String get logWaitingToSync => '等待同步';

  @override
  String get logRowFresh => '淡水';

  @override
  String get logRowGrey => '灰色水';

  @override
  String get logRowPropane => '丙烷';

  @override
  String get logRowPower => 'Power';

  @override
  String get undoFailed => '无法恢复该条目.';

  @override
  String get recentUnavailable => '无法加载最近的条目。它们仍保存在此手机上。';

  @override
  String get resourceNoEntries => '尚无此资源的条目。';

  @override
  String get resourceMissingTitle => '未安装';

  @override
  String resourceMissingBody(Object resource) {
    return '该货车没有设置 $resource 系统，因此这里没有任何可测量的内容。';
  }

  @override
  String percentAccurate(int percent) {
    return '$percent% 准确度';
  }

  @override
  String modelAccurateSemantic(int percent) {
    return '型号 $percent 准确度';
  }

  @override
  String vsEstimate(String delta) {
    return '$delta% 与 est.';
  }

  @override
  String get chartCaptionMeasured => 'Bars 是您使用的。虚线是我们的估计值。';

  @override
  String get chartCaptionEstimated => '此窗口中尚未记录任何内容 - 虚线是我们对您的设置的估计值。';

  @override
  String get confidenceEstimated => '根据您的设置估计';

  @override
  String get confidenceLearning => '从您的日志中学习';

  @override
  String get confidenceMeasured => '根据您的测量结果原木';

  @override
  String get unitSpokenLitres => '升';

  @override
  String get unitSpokenGallons => '加仑';

  @override
  String get unitSpokenKilograms => '公斤';

  @override
  String get unitSpokenPounds => '磅';

  @override
  String get unitSpokenWattHours => '瓦时';

  @override
  String get breakdownShowers => '淋浴';

  @override
  String get breakdownDishes => '餐具';

  @override
  String get breakdownDrinkingCooking => '饮用+烹饪';

  @override
  String get breakdownHygiene => '卫生';

  @override
  String get breakdownDog => '狗';

  @override
  String get breakdownShowerDishesHygiene => '淋浴+餐具+卫生';

  @override
  String get breakdownCaptured => '捕获';

  @override
  String get breakdownGenerated => '生成';

  @override
  String get breakdownLoad => '负载';

  @override
  String get breakdownSolar => '太阳能';

  @override
  String get breakdownAlternator => '交流发电机';

  @override
  String get breakdownFridge => '冰箱';

  @override
  String get breakdownDevices => '设备';

  @override
  String get breakdownWaterPump => '水泵';

  @override
  String get breakdownHeaterFan => '暖风机';

  @override
  String get breakdownInverterIdle => '逆变器idle';

  @override
  String get breakdownParasitic => 'parasitic';

  @override
  String get breakdownCooking => 'cooking';

  @override
  String get breakdownHeating => 'heating';

  @override
  String get downloadsLoadFailedWhat => '无法列出您的下载。';

  @override
  String get downloadsLoadFailedKnown => '地图本身仍在这部手机上。';

  @override
  String get deleteRegionFailed => '无法删除该下载。它仍在这部手机上。';

  @override
  String get nearestUnavailable => '无法检查附近的车站';

  @override
  String get stopsLoadFailed => '无法加载车站。您的下载内容仍在这部手机上。';

  @override
  String get reportSheetFailed => '无法发送报告。您的笔记和照片仍然在这里 - 再试一次。';

  @override
  String get reportSheetPhotoFailed => '无法附加照片。';

  @override
  String get verdictOther => '更改';

  @override
  String get photoConsent =>
      '照片仅存储在此手机上。在保存照片之前，位置和相机信息将被删除，并且不会上传或向其他任何人显示任何内容。';

  @override
  String get dwellPromptArrived => '安顿下来。现在快速检查坦克可以使接下来的几天更加准确。';

  @override
  String get dwellPromptDeparted => '再次移动。您停车时使用的内容是您可以告诉我们的最有用的信息。';

  @override
  String get dwellPromptLogLevels => '日志级别';

  @override
  String get dwellPromptLogFillDump => '记录填充或转储';

  @override
  String get dwellPromptNotNow => '现在不';

  @override
  String get dwellPromptStopAsking => '停止询问';

  @override
  String get dwellStopTitle => '停止这些签到？';

  @override
  String get dwellStopBody =>
      '当您停车时，应用程序将停止通知，并且不会建议再次记录。您可以随时从“构建”选项卡的通知设置中将其重新打开。';

  @override
  String get dwellStopCancel => '保留它们';

  @override
  String get dwellStopDone => '签入已关闭。随时从“构建”选项卡重新打开它们。';

  @override
  String get dwellStopFailed => '无法保存。签到仍在进行中。';

  @override
  String verdictCloseCall(String list) {
    return '$list 一起用完。';
  }

  @override
  String get verdictCloseCallDetail => '它们在此估计的范围内 - 记录一些填充，我们可以区分它们。';

  @override
  String get verdictGrey => '灰水先用完。';

  @override
  String get verdictWater => '淡水先用完。';

  @override
  String get verdictPower => '电力先用完。';

  @override
  String get verdictPropane => '丙烷用完首先.';

  @override
  String get verdictNotPower => '不是电源。大多数人都误解了这一点。';

  @override
  String verdictPowerHeadroom(int days) {
    return '您的灰色水箱有 $days 天的净空空间未使用。';
  }

  @override
  String get verdictPowerNoHeadroom => '没有其他因素阻碍您。';

  @override
  String get verdictPropaneDetail => '不是水 - 您的水箱比瓶子更耐用。';

  @override
  String get stripNow => '现在';

  @override
  String stripDaySemantic(String when, String resource) {
    return '$when，受 $resource';
  }

  @override
  String stripFlipTail(String resource) {
    return '限制。$resource 成为您的极限。';
  }

  @override
  String stripFlipTailBecause(String because, String resource) {
    return '— $because。$resource 成为您的限制。';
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
  String get listEmptyFilteredTitle => '没有符合您的过滤器的站点';

  @override
  String listEmptyFilteredBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个站点在此处下载，但您的过滤器隐藏了所有这些站点。',
      one: '这里下载了 1 个站点，但您的过滤器隐藏了它。',
    );
    return '$_temp0';
  }

  @override
  String get listClearFilters => '清除过滤器';

  @override
  String get mapRecentre => '我的货车中心';

  @override
  String get gateDiagnostics => '诊断和支持';

  @override
  String resourceLogCta(String resource) {
    return '日志$resource';
  }

  @override
  String get logActionDumpBlack => '倾倒黑色';

  @override
  String get logConfirmDumpBlack => '黑色转储已记录。';

  @override
  String get logFullHintBlack => '完全清空';

  @override
  String get logRowBlack => '黑水';

  @override
  String get logWhenEyebrow => '何时';

  @override
  String get logWhenNow => '刚刚';

  @override
  String get logWhenHint => '发生时更改';

  @override
  String get logWhenFuture => '选择过去的时间 - 条目不能晚于现在发生。';

  @override
  String logWhenSemantic(String when) {
    return '发生$when';
  }

  @override
  String get recoveryVaultTitle => '开始fresh';

  @override
  String get recoveryVaultBody =>
      '此设备无法解锁以前的数据库，因此启动了一个新数据库。没有删除任何内容：旧文件作为 vantera.sqlite.orphaned 保存在应用程序的存储中，并且支持人员可以指导您恢复它。';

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
  String get explainListSeparator => '、';

  @override
  String get mapSemantic =>
      'Map of nearby stops. The stop list beside the map has the same stops as text.';
}
