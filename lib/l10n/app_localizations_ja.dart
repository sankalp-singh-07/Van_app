// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Japanese (`ja`).
class LJa extends L {
  LJa([String locale = 'ja']) : super(locale);

  @override
  String get appTitle => 'Vantera';

  @override
  String get autonomyEyebrow => 'オフグリッド';

  @override
  String lastUpdated(String date) {
    return '一時停止 · 最終更新日 $date';
  }

  @override
  String get notUpdating => '一時停止';

  @override
  String get logCtaEmpty => 'まだ何も記録されていません。充填を記録するまでの推定。';

  @override
  String logCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 個のエントリが記録されました · モデルの精度が向上しました',
      one: '1 件のエントリが記録されました · モデルの精度が向上しました',
    );
    return '$_temp0';
  }

  @override
  String get logAFillOrDump => '充填またはダンプを記録しました';

  @override
  String get sevenDayPlan => '7 日間の計画';

  @override
  String get sevenDayPlanHint => '完全な計画を開きます';

  @override
  String get solarUnavailable => '太陽予報利用できません。';

  @override
  String get solarUnavailableKnown => 'セットアップの通常の収量を使用します。';

  @override
  String get syncedNoForecast => '同期しました。太陽予報はまだ利用できません。';

  @override
  String failureOffline(String feature) {
    return '$feature オフラインでは利用できません。';
  }

  @override
  String failureStorageFull(String feature) {
    return '携帯電話の容量が不足しているため、$feature を保存できません。';
  }

  @override
  String failureClockSkew(String feature) {
    return '携帯電話の時計が変更されたため、$feature が再計算されました。';
  }

  @override
  String failurePermissionRevoked(String feature) {
    return '$feature にはオフになっている権限が必要です。';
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
    return '$feature利用できません。';
  }

  @override
  String get retry => '再試行';

  @override
  String get online => 'オンライン';

  @override
  String offlineWith(String detail) {
    return 'オフライン。$detail';
  }

  @override
  String get allSynced => 'すべて同期済み';

  @override
  String toSync(int count) {
    return '$count TO SYNC';
  }

  @override
  String paywallSetUp(String rig) {
    return '$rig — セットアップ';
  }

  @override
  String paywallWelcomeBack(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'おかえり — $count ログとモデルは、出発した場所にあります',
      one: 'おかえりなさい — あなたの 1 ログとモデルは、出発した場所にあります。',
    );
    return '$_temp0';
  }

  @override
  String paywallHeadline(String duration) {
    return 'あなたは今日 $duration にいます。';
  }

  @override
  String get paywallPromise =>
      'それは天気や記録するたびに変化します。Vantera はそれを正しく保ち、空になる前に立ち寄るべき場所に名前を付けます。';

  @override
  String get gateEyebrow => '購読者限定';

  @override
  String get gateUnlock => 'See plans →';

  @override
  String get gateKeepsYourData =>
      '新規購読者は無料でお試しいただけます。いつでもキャンセルできます。どちらの場合でも、ログはこの携帯電話に残ります。';

  @override
  String get gateLogTitle => 'ここで、その番号があなたのものになります。';

  @override
  String get gateLogBody =>
      'ログに記入したりダンプしたりするたびに、このバンのモデル、つまりシャワーや冷蔵庫がわかります。それらがなければ、他の人の平均値を使用することになります。';

  @override
  String get gateMapTitle => '水、ダンプ、プロパン、すでに走行している道路上。';

  @override
  String get gateMapBody =>
      '停留所はバンが実際に通過するルートにフィルタリングされ、迂回路ごとにランク付けされ、携帯電話に保存されます。そのため、地図は信号のない谷でも機能します。';

  @override
  String get gateBuildTitle => 'お金を使う前にバンを交換してください。';

  @override
  String get gateBuildBody =>
      'タンク、バッテリー、またはタンクを移動してください。配列を計算して、その日の答えを見てください。実際の数字と同じ算術です。ワークショップで探すよりも、ここで見つけたほうが安いです。';

  @override
  String get gateForecastTitle => '在庫がなくなる日がわかります。事前に。';

  @override
  String get gateForecastBody =>
      '7 日間の太陽、天気、自分の使用状況を時間ごとにシミュレートします。それは、その日、なくなったもの、最初に立ち寄るべき停留所の名前を示します。';

  @override
  String get gateHomeTitle => 'あなたの番号、ライブです。';

  @override
  String get gateHomeBody =>
      'それは、ぼやけた後ろにあるあなたのバンです - あなたの戦車、バッテリー、あなたがいる場所の天気は毎日再計算されます。それは本当です。まだ動いていないだけです。';

  @override
  String get gateResourceTitle => '1 台の戦車に関するすべての物語。';

  @override
  String get gateResourceBody => '内容、実際に使用しているもの、当社の確信度、およびログに記録したすべての充填の傾向。';

  @override
  String get gateServiceTitle => 'この停留所についてわかっていることすべて。';

  @override
  String get gateServiceBody =>
      '必要なもの、費用、最後に誰かが機能していることを発見したのはいつなのか、実際にルートからどのくらい離れているか。';

  @override
  String get gateRegionsTitle => '信号のない場所で地図を取得します。';

  @override
  String get gateRegionsBody =>
      '地域 (タイル、停留所、予測) をダウンロードすると、すべての画面が維持されます。フェリーの上とトラックの端で作業中。保存するものを選択し、その料金を確認します。';

  @override
  String get gateMyData => '私のデータをエクスポートまたは削除';

  @override
  String get accountTitle => 'あなたのデータ';

  @override
  String get paywallClose => '閉じる';

  @override
  String get paywallCloseHint =>
      'オファーを拒否します。アプリはユーザーに代わって処理を停止します。何も削除されず、引き続きすべてをエクスポートできます。';

  @override
  String guessGapTitle(String delta) {
    return 'あなたは $delta でした。';
  }

  @override
  String guessGap(String guess, String actual) {
    return 'あなたは $guess と推測しました。あなたは$actualにいます。充填を記録するたびに、その差は縮まります。';
  }

  @override
  String get tuneDiscoveryTitle => 'これは自分で解決しました。';

  @override
  String tuneDiscovery(String control, String value, String duration) {
    return '$control、$value で $duration に移動します。';
  }

  @override
  String get variantPersonal => 'これはあなたのバンの番号であり、経験則ではありません。';

  @override
  String get variantLoss =>
      'サブスクリプションがなければ、それはスクリーンショットであり、停止した日に凍結されます。どちらの方法でも、ログは自分のもののままです。';

  @override
  String get variantSocial => 'フィルを記録するたびに鮮明になります。当社の平均は決して変わりません。';

  @override
  String calibrationFills(int count, String resource) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count さらにフィルすると、$resource レートは推定ではなく測定できます',
      one: 'もう 1 回フィルすると、$resource レートは推定ではなく測定できます',
    );
    return '$_temp0';
  }

  @override
  String get paywallSeePlans => '価格を見る→';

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
  String get trialTimelineEyebrow => '無料トライアルの仕組み';

  @override
  String get trialTodayWhen => '今日';

  @override
  String trialTodayWhat(String offer) {
    return '$offer が始まります。すべてのロックが解除され、料金はかかりません。';
  }

  @override
  String get trialEndsWhen => 'その後';

  @override
  String get trialEndsWhat => 'キャンセルしない限り、上記の価格で更新されます — 設定を 2 回タップするだけです。';

  @override
  String get benefitsEyebrow => '得られるもの';

  @override
  String get benefitLearnsTitle => '平均的なものではなく、あなたのバンになります';

  @override
  String get benefitLearnsBody =>
      '最初の入力は、他のどの入力よりも番号を動かします。シャワー、冷蔵庫、冬の見積もりを交換した後の満水のたび';

  @override
  String get benefitLiveTitle => '常に続く数値';

  @override
  String get benefitLiveBody => '出発地ではなく、実際にいる場所の天気に基づいて毎日再計算';

  @override
  String get benefitPlanTitle => 'それが起こるまでの1週間';

  @override
  String get benefitPlanBody => '7日間を時間ごとにシミュレーション:どの日が空になり、何が最初になくなる';

  @override
  String get benefitWaterTitle => '水、ゴミ捨て場、プロパンガスルート上';

  @override
  String get benefitWaterBody => '停留所がバンの所要時間にフィルタリングされ、迂回路別にランク付けされ、電話機に保存';

  @override
  String get benefitOfflineTitle => '信号なしでも動作';

  @override
  String get benefitOfflineBody => '地域をダウンロードすると、すべての画面がオフラインでもこの電話機で計算されます';

  @override
  String get planAnnual => '年次';

  @override
  String get planMonthly => '月次';

  @override
  String get bestValue => '最高VALUE';

  @override
  String get periodYear => '年';

  @override
  String get periodMonth => '月';

  @override
  String planPerYear(String price) {
    return '$price / 年';
  }

  @override
  String planPerMonth(String price) {
    return '$price / 月';
  }

  @override
  String planIntroThen(String offer, String price) {
    return '$offer、その後は$price';
  }

  @override
  String planPerMonthBilledYearly(String perMonth) {
    return '$perMonth/月、年単位で請求';
  }

  @override
  String planPerMonthSaving(String perMonth, int percent) {
    return '$perMonth/月、年単位で請求 — 月単位';
  }

  @override
  String autoRenewIntro(String offer, String price) {
    return '$offer、その後は$priceよりも$price%少ない。キャンセルされるまで自動的に更新されます。更新の少なくとも 24 時間前までに、[設定] でいつでもキャンセルできます。';
  }

  @override
  String autoRenew(String price) {
    return '$price。キャンセルされるまで自動的に更新されます。更新の少なくとも 24 時間前までに、[設定] でいつでもキャンセルできます。';
  }

  @override
  String get checkingPrices => 'ストアに価格を確認しています…';

  @override
  String get priceUnreachable =>
      'ストアにアクセスできないため、請求される価格を表示できません。信号があるときにもう一度お試しください。';

  @override
  String get buying => 'しばらくお待ちください…';

  @override
  String get checkingPrice => '価格を確認中です...';

  @override
  String get priceUnavailable => '価格が利用できません';

  @override
  String get priceUnavailableHint => 'ストアが価格を確認するまで利用できません';

  @override
  String startFree(String offer) {
    return '開始 $offer';
  }

  @override
  String subscribeFor(String price) {
    return '購読 — $price';
  }

  @override
  String get noChargeToday => '今日は無料です。設定でいつでもキャンセルできます。';

  @override
  String get restorePurchases => '購入内容を復元';

  @override
  String get restoring => 'ストアに確認中…';

  @override
  String get terms => '利用規約';

  @override
  String get privacy => 'プライバシー';

  @override
  String couldNotOpen(String url) {
    return '$urlを開けませんでした';
  }

  @override
  String get storeNoConnectionPurchase => '店舗とはつながりません。何も請求されませんでした。';

  @override
  String get storeFailedPurchase => 'ストアはそれを完了できませんでした。何も請求されませんでした。';

  @override
  String get storePurchasePending => '購入は承認を待っています。承認されると、すべてのロックが自動的に解除されます。';

  @override
  String get restored => '復元されました。これで準備は完了です。';

  @override
  String get nothingToRestore => 'このストア アカウントには復元するものはありません。';

  @override
  String get storeNoConnectionRestore => 'ストアに接続されていません。信号があるときにもう一度お試しください。';

  @override
  String get storeFailedRestore => 'ストアでは確認できませんでした。すぐにもう一度お試しください。';

  @override
  String trialEndsOn(String date) {
    return 'トライアルは終了します$date。';
  }

  @override
  String get sinceYouStarted => '開始以来';

  @override
  String fillsLogged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'フィルとダンプが記録されました',
      one: 'フィルまたはダンプが記録されました',
    );
    return '$_temp0';
  }

  @override
  String yourRealUse(String resource, String confidence) {
    return '$resource — 実際の用途、$confidence';
  }

  @override
  String perDay(String amount) {
    return '$amount/日';
  }

  @override
  String get modelAccuracy => 'モデルの精度、自分のログと比較して測定';

  @override
  String get nothingToDo => '続行する場合は何もする必要はありません。';

  @override
  String planStartsOn(String date) {
    return '$date に計画が開始されます。続行する場合は何もする必要はありません。';
  }

  @override
  String get soundsGood => '良いですね';

  @override
  String get managePlan => '計画の管理';

  @override
  String get recoveryEyebrow => '何かが間違っています';

  @override
  String recoveryTitle(String app) {
    return '$app を開始できませんでした。';
  }

  @override
  String get recoveryBody =>
      'ログはまだこの携帯電話にあります。アプリは現在開くことができません。以下のレポートを送信するのが最も早く返却される方法です。レポートには位置情報や駐車した場所に関する情報は含まれません。';

  @override
  String get recoverySend => 'レポートを送信';

  @override
  String get recoverySendFailed =>
      'Couldn\'t open the share sheet. Try again, or contact support.';

  @override
  String get recoveryStartOver => '最初からやり直す';

  @override
  String get recoveryStartOverWarning =>
      '最初からやり直すと、すべてのログ、すべてのダウンロードされたリージョン、およびバンのセットアップが削除されます。元に戻すことはできず、サブスクリプションは影響を受けません。後でペイウォールから復元してください。';

  @override
  String get recoveryDeleting => '削除中…';

  @override
  String get recoveryConfirmDelete => 'はい、すべてを削除して再起動してください';

  @override
  String get cancel => 'キャンセル';

  @override
  String get recoveryDoneTitle => '完了';

  @override
  String recoveryDoneBody(String app) {
    return '$appを完全に閉じて、再度開いてセットアップを完了してください。';
  }

  @override
  String get ok => 'OK';

  @override
  String gaugeOpensDetail(String resource) {
    return '開く$resource 詳細';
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
    return '$weekday $date: 何も記録されません';
  }

  @override
  String chartEstimatePerDay(String amount, String unit) {
    return '1 日あたりの推定 $amount $unit';
  }

  @override
  String chartEmpty(int days) {
    return '毎日の使用グラフ。過去 $days 日間は何も記録されていません。';
  }

  @override
  String chartSummary(int days, int measured) {
    return '毎日使用するグラフ、$days 日、そのうち $measured が測定されました。';
  }

  @override
  String get quickLog => 'クイック ログ';

  @override
  String get backToActions => 'アクション リストに戻る';

  @override
  String get undo => '元に戻す';

  @override
  String get logNotSaved => '保存されませんでした。何も記録されませんでした。もう一度お試しください。';

  @override
  String get entryDeleted => 'エントリが削除されました。';

  @override
  String get deleteFailed => 'それを削除できませんでした。それはまだログに残っています。';

  @override
  String get delete => '削除';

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
  String get deleted => '削除しました。';

  @override
  String get routeNotFoundTitle => 'そのリンクは機能しませんでした';

  @override
  String get routeNotFoundBody => 'このバージョンのアプリにはない場所を指します。データには何も問題はありません。';

  @override
  String get routeNotFoundAction => '私のバンに行ってください';

  @override
  String get genericErrorTitle => '何か問題が発生しました';

  @override
  String get genericErrorBody => 'アプリのこの部分は動作を停止しました。通常、アプリを再起動すると問題は解決します。';

  @override
  String get storeManageUnavailable =>
      'ストアを開けませんでした。デバイスのアカウント設定からサブスクリプションを管理します。';

  @override
  String get mapLayersFailed => '地図は読み込まれましたが、停留所は読み込まれませんでした。';

  @override
  String get stopsNearYou => '近くの停留所';

  @override
  String get rankedByDetour => '距離ではなく、迂回路によってランク付けされました。';

  @override
  String get showMap => '地図を表示';

  @override
  String get showList => 'リストを表示';

  @override
  String get downloadThisArea => 'このエリアをダウンロード';

  @override
  String get water => '水';

  @override
  String get grey => 'グレー';

  @override
  String get propane => 'プロパン';

  @override
  String get power => '電力';

  @override
  String get filterOnRoute => 'ルート上';

  @override
  String get filterFree => '無料';

  @override
  String get filterHideBlocked => 'ブロックを非表示';

  @override
  String get downloadAreaTitle => 'このエリアをダウンロード';

  @override
  String get downloadEstimating => 'これにかかる費用を調べます。';

  @override
  String downloadSize(String size) {
    return '$sizeについて、このエリアの停留所と予測。';
  }

  @override
  String get downloadNoPointSource =>
      'このビルドにはストップ ソースが構成されていません。マップ タイルのみが保存され、予測が保存されます。';

  @override
  String get downloadKeepOpen =>
      'この画面を開いたままにしてください。キャンセルすると、これまでに作成した内容が削除されます。';

  @override
  String get downloadStart => 'ダウンロード';

  @override
  String get downloadCancel => 'ダウンロードをキャンセル';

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
  String get downloadStageTiles => 'マップ タイル…';

  @override
  String get downloadStagePoints => '停止…';

  @override
  String get downloadStageForecast => '予測…';

  @override
  String get downloadStageDone => '終了中…';

  @override
  String downloadDone(String size, int stops) {
    return 'ダウンロードしました。$stops の $size は停止します。このエリアは信号がなくても動作します。';
  }

  @override
  String get downloadFailed =>
      'そのダウンロードは完了しませんでした。落ちたものはすべてストレージ画面に表示され、削除できます。';

  @override
  String get downloadsTitle => 'ダウンロード';

  @override
  String get downloadsEmpty =>
      'まだ何もダウンロードされていません。地図から地域をダウンロードすると、信号がなくても機能します。タイル、停留所、予測が一緒に表示されます。';

  @override
  String get onThisPhone => 'この電話では';

  @override
  String get interrupted => '中断';

  @override
  String regionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 地域',
      one: '1地域',
    );
    return '$_temp0';
  }

  @override
  String stopCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 停留所',
      one: '1 停留所',
    );
    return '$_temp0';
  }

  @override
  String estimatedSize(String size) {
    return '$size 推定';
  }

  @override
  String deleteRegion(String name) {
    return '$name';
  }

  @override
  String deleteRegionTitle(String name) {
    return '$name を削除しますか?';
  }

  @override
  String deleteRegionBody(String size) {
    return '$size を解放します。このエリアでは、マップとそのストップがオフラインで機能しなくなります。';
  }

  @override
  String calibrationWithin(String percent) {
    return 'サイズの見積もりは実際の $percent% 以内です。';
  }

  @override
  String calibrationUnder(String percent) {
    return 'サイズの見積もりは $percent% 外れています (過小評価)。';
  }

  @override
  String calibrationOver(String percent) {
    return 'サイズの見積もりは $percent% 外れています(過大評価)。';
  }

  @override
  String get accountHeading => 'ACCOUNT';

  @override
  String get accountChecking => 'アカウントを確認しています…';

  @override
  String get accountSignedIn => 'サインインしました。ログは他のデバイスと同期しています。';

  @override
  String get accountNone =>
      'アカウントがありません。すべてが機能し、すべてがこの携帯電話に残ります。2 台目のデバイスが必要な場合、またはこのデバイスを紛失した後に元に戻す場合にのみ、アカウントを追加します。';

  @override
  String get accountCreate => 'アカウントを作成します';

  @override
  String get accountCreateDetail =>
      'パスキー、Apple、Google、または電子メール リンク。パスワードはありません。';

  @override
  String get accountCreateUnavailable =>
      'このバージョンではまだ利用できません。何もなくてもすべてが機能します。データはこの電話に保存されます。';

  @override
  String get accountSignOut => 'サインアウト';

  @override
  String get accountSignOutDetail => 'この電話にすべてのログが保存されます。';

  @override
  String get accountExport => 'データをエクスポート';

  @override
  String get accountExportDetail => 'このアプリが保持するすべての行が JSON として保持されます。';

  @override
  String get accountManage => 'サブスクリプションを管理';

  @override
  String get accountManageDetail => 'ストアを開きます。キャンセルはここではなくそこで行われます。';

  @override
  String get accountDelete => 'すべて削除';

  @override
  String get accountDeleteDetail =>
      'アカウントとすべてのローカル データ。最初にエクスポートします — これが最終です。';

  @override
  String get accountSignedInToast => 'サインインしました。何も移動されませんでした。';

  @override
  String get accountOffline => '接続がありません。その間、データはここで安全に保たれており、何も変更されていません。';

  @override
  String get accountFailed => '完了しませんでした。何も変更されませんでした。';

  @override
  String get deleteAllTitle => 'すべて削除しますか?';

  @override
  String get deleteAllBody =>
      'すべてのログ、バンのプロフィール、アカウント。これを元に戻すことはできません。私たちの側で完了するまでに最大 30 日かかります。';

  @override
  String get coldTitle => '引っ越しまであと何日かかりますか?';

  @override
  String get coldBody => 'ほとんどのバン居住者はそう推測します。もうすぐわかります。';

  @override
  String get coldCta => 'バンをセットアップ';

  @override
  String get coldCtaHint => '3 つの質問、その後にあなたの番号';

  @override
  String get coldFootnote => '約 1 分 · アカウントなし、カードなし';

  @override
  String get onboardingContinue => '続行';

  @override
  String get onboardingBack => '戻る';

  @override
  String get onboardingReviewEyebrow => 'レビュー';

  @override
  String onboardingStepEyebrow(int step, int total) {
    return 'ステップ $step / $total';
  }

  @override
  String get onboardingReviewSpoken => '回答を確認してください';

  @override
  String onboardingStepSpoken(int step, int total) {
    return '$total のステップ $step';
  }

  @override
  String onboardingAnnouncement(String step, String title) {
    return '$step。$title';
  }

  @override
  String get rigTitle => 'どのバンですか？';

  @override
  String get rigSubtitle => 'ベースとなる車両を選択してください。仕様はすでにわかっています。';

  @override
  String get rigSearchLabel => 'メーカーまたはモデルでバンを検索';

  @override
  String get rigSearchHint => '検索バン';

  @override
  String get rigNoMatches =>
      'その名前のバンはありません。以下に仕様を手動で入力します。ドア プレートに記載されている 4 つの数字は、工場出荷時のデータとして扱われます。';

  @override
  String rigRowSemantic(String name, String sub, int position, int total) {
    return '$name、$sub。$position/$total';
  }

  @override
  String get rigManualFigures => 'あなたの数字 — V5C またはタイトルと照らし合わせて確認してください';

  @override
  String get rigFactoryData => '工場出荷時のデータから確認済み';

  @override
  String rigPayloadLine(String payload, String gvwr) {
    return 'ペイロードの $payload · GVWR $gvwr';
  }

  @override
  String get rigContinueHintDisabled => 'まずバンを選択してください';

  @override
  String get rigContinueHint => 'システムにアクセスします';

  @override
  String get rigFieldWheelbase => 'ホイールベース(mm)';

  @override
  String get rigFieldRoof => '屋根高さ(mm)';

  @override
  String get rigFieldKerb => '車両重量 (kg)';

  @override
  String get rigFieldGvwr => '総重量(kg)';

  @override
  String get rigManualName => '私のバン';

  @override
  String get rigManualSub => '手動で入力した';

  @override
  String get rigUseTheseSpecs => 'この仕様を使用してください';

  @override
  String get rigSpecsSaved => '仕様が保存されました。これ以降は工場出荷時のデータとして扱われます。';

  @override
  String rigErrorMissing(String field) {
    return '$field を入力してください。';
  }

  @override
  String rigErrorRange(String field, int min, int max, String unit) {
    return '$field は $min から $max $unit の間にある必要があります。';
  }

  @override
  String get rigErrorPayload =>
      'GVWR は車両重量を超える必要があります。そうでない場合、ペイロードはゼロまたはマイナスになります。';

  @override
  String get rigFieldNameWheelbase => 'ホイールベース';

  @override
  String get rigFieldNameRoof => '屋根の高さ';

  @override
  String get rigFieldNameKerb => '縁石重量';

  @override
  String get rigFieldNameGvwr => 'GVWR';

  @override
  String get systemsTitle => 'あなたのシステム';

  @override
  String systemsSubtitle(String rig) {
    return 'デフォルトは $rig ビルドの一般的なものです。あなたに合わせて調整してください。';
  }

  @override
  String get systemsContinueHint => '誰が乗っているかに行きます';

  @override
  String systemsUnitsLabel(String units) {
    return '$units 単位';
  }

  @override
  String get systemsWeightTitle => '重量、すべてがいっぱい';

  @override
  String systemsWeightValue(String total, String limit) {
    return '$total/$limit';
  }

  @override
  String get systemsWeightNote => '数値と一般的な換算値から推定されます。構築を妨げるものは何もありません。';

  @override
  String get systemsFreshWater => '淡水';

  @override
  String get systemsFreshWaterSemantic => '淡水容量';

  @override
  String get systemsGreyTank => 'グレータンク';

  @override
  String get systemsGreyTankSemantic => 'グレータンク容量';

  @override
  String get systemsGreyCassette => 'カセット';

  @override
  String get systemsGreyBlack => '黒タンク';

  @override
  String get systemsGreyNone => 'なし';

  @override
  String get systemsBattery => 'レジャーバッテリー';

  @override
  String get systemsBatterySemantic => 'レジャーバッテリー容量';

  @override
  String systemsBatteryAh(String ah) {
    return '$ah Ah';
  }

  @override
  String systemsBatteryAmpHours(String ah) {
    return '$ahアンペア時間';
  }

  @override
  String get systemsChemLifepo4 => 'LiFePO₄';

  @override
  String get systemsChemAgm => 'AGM';

  @override
  String get systemsChemLead => '鉛酸';

  @override
  String systemsChemNoteLifepo4(String usable) {
    return 'LiFePO₄はその約90%を提供します — $usable ああ、使用可能です。';
  }

  @override
  String systemsChemNoteAgm(String usable) {
    return 'AGMはその約50%を提供します — $usable ああ、使用可能です。';
  }

  @override
  String get systemsChemNoteLead => '鉛酸はあなたに提供します~50%、深いサイクルを嫌います。';

  @override
  String get systemsSolar => '太陽電池アレイ';

  @override
  String get systemsSolarSemantic => '太陽電池アレイのサイズ';

  @override
  String systemsSolarW(String watts) {
    return '$watts W';
  }

  @override
  String systemsSolarWatts(String watts) {
    return '$watts ワット';
  }

  @override
  String systemsBottleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ボトル',
      one: '1 ボトル',
    );
    return '$_temp0';
  }

  @override
  String get systemsHeaterLabel => 'ヒーター燃料';

  @override
  String get systemsHeaterDiesel => 'ディーゼル';

  @override
  String get systemsHeaterPropane => 'プロパン';

  @override
  String get systemsHeaterNote => 'ディーゼルヒーターはファンのために電力を消費しますが、ボトルに触れることはありません。';

  @override
  String get widgetPromptEyebrow => 'YOUR NUMBER, OUTSIDE THE APP';

  @override
  String get widgetPromptTitle => 'Put it on your home screen.';

  @override
  String get widgetPromptIos =>
      'ホーム画面を長押しし、「編集」、「ウィジェットの追加」の順にタップして、「Vantera」を検索します。';

  @override
  String get widgetPromptAndroid => 'ホーム画面を長押しし、「ウィジェット」をタップして、Vantera を見つけます。';

  @override
  String get widgetPromptDismiss => 'わかった';

  @override
  String get payoffEyebrow => 'あなたの本当のレベル';

  @override
  String payoffChange(String from, String to) {
    return '$from → $to';
  }

  @override
  String get payoffBody =>
      'それが、満タンではなく、先ほど記録したレベルでの今日の計画です。残りはログに記録するまではまだいっぱいであるとみなされます。';

  @override
  String get heroDeltaYesterday => '昨日から';

  @override
  String heroDeltaDaysAgo(int days) {
    return '$days日前から';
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
    return '$resource が今日の決め手です。';
  }

  @override
  String get heroDeltaHint => '7日間のプランを開きます';

  @override
  String get crewTitle => '誰が乗っていますか？';

  @override
  String get crewSubtitle => '水と電力は人々と比例します。';

  @override
  String get crewSolo => '私だけ';

  @override
  String get crewDuo => '2人';

  @override
  String get crewKids => '2人+子供';

  @override
  String get crewDog => '+犬';

  @override
  String get crewDogLabel => '犬と旅行';

  @override
  String get crewContinueHint => '回答に進み、確認します';

  @override
  String get summaryTitle => 'これを確認してください。';

  @override
  String get summarySubtitle => '変更するには何かをタップします。数値はこれくらいです。';

  @override
  String get summaryVan => 'バン';

  @override
  String get summaryNotChosen => '選択されません';

  @override
  String summaryGreyValue(String size, String type) {
    return '$size · $type';
  }

  @override
  String get summaryBattery => 'バッテリー';

  @override
  String summaryBatteryValue(String ah, String chem) {
    return '$ah ああ · $chem';
  }

  @override
  String get summarySolar => 'ソーラー';

  @override
  String summaryPropaneValue(String bottles, String size) {
    return '$bottles ×$size';
  }

  @override
  String get summaryCrew => '乗組員';

  @override
  String get summaryWeightNote => '体重によって停電日数は変わりません。合法かどうかが変わります。';

  @override
  String summaryRowSemantic(String label, String value) {
    return '$label: $value';
  }

  @override
  String summaryRowSemanticDetail(String label, String value, String detail) {
    return '$label: $value、$detail';
  }

  @override
  String get summaryEdit => '編集';

  @override
  String get summaryGuessEyebrow => 'お知らせする前に';

  @override
  String get summaryGuessQuestion => '余命は何日だと思いますか?';

  @override
  String get summaryGuessNote => '間違った答えはありません。まずはあなたの直感を知りたいだけです。';

  @override
  String get summaryGuessTwoDays => '2日';

  @override
  String get summaryGuessFourDays => '4日';

  @override
  String get summaryGuessWeek => '1週間';

  @override
  String get summaryGuessWeekOrMore => '1週間以上';

  @override
  String get summaryGuessWeekLabel => 'A週';

  @override
  String get summaryGuessLongerLabel => '長い';

  @override
  String get summaryCtaDisabled => '上記の推測を選択してください';

  @override
  String get summaryCta => '番号を見せてください';

  @override
  String get summaryCompleteFailed => '保存されませんでした。もう一度お試しください。';

  @override
  String get locationBackTooltip => '番号に戻る';

  @override
  String get locationPrivacy => '何もアップロードされていません。あなたの位置が携帯電話から離れることはありません。';

  @override
  String get locationOpenDeviceSettings => 'デバイス設定を開く';

  @override
  String get locationOpenAppSettings => 'アプリ設定を開く';

  @override
  String get locationFinding => 'あなたを探しています…';

  @override
  String get locationAllow => '位置情報を許可';

  @override
  String get locationTryAgain => 'もう一度お試しください';

  @override
  String get locationNotNow => '今はだめ';

  @override
  String get locationContinueWithout => 'そのまま続行';

  @override
  String get locationAskTitle => '太陽光発電のためにあなたの位置情報が必要です。';

  @override
  String get locationAskBody =>
      '太陽光発電量は緯度と季節によって大きく変化します。それがなければ、私たちはあなたの電力を推測することになります。';

  @override
  String get locationGrantedTitle => 'わかりました。';

  @override
  String get locationGrantedBody => 'あなたの太陽の数値は、あなたが実際にいる場所の太陽を使用するようになりました。';

  @override
  String get locationApproximateDetail =>
      'あなたの携帯電話は、太陽モデルが必要とするおおよその位置を私たちに教えてくれました。これは、太陽モデルが必要とするすべてです - 最も近い数キロメートルまでの緯度は、予報自体よりもはるかに細かいです。';

  @override
  String get locationDeniedTitle => '問題ありません - すべてはまだ機能しています。';

  @override
  String get locationDeniedBody => '太陽は通常の状態に戻ります一年のほとんどがほぼ平年で、冬は控えめです。';

  @override
  String get locationDeniedDetail => '後で設定から位置情報をオンにできます。オンにした瞬間に数値が鮮明になります。';

  @override
  String get locationBlockedTitle => 'このアプリでは位置情報がブロックされています。';

  @override
  String get locationBlockedBody =>
      '携帯電話には許可ダイアログが再度表示されません。許可ダイアログは設定で変更する必要があります。';

  @override
  String get locationBlockedDetail =>
      '必要に応じて、許可ダイアログなしで続行してください。太陽光発電は典型的な肩の季節の一日に戻り、他のすべては影響を受けません。';

  @override
  String get locationServiceOffTitle => '位置情報サービスはオフです。';

  @override
  String get locationServiceOffBody =>
      'これはデバイス全体の切り替えであり、アプリの許可ではありません。オンに戻るまで、どのアプリもあなたの位置を確認できません。';

  @override
  String get locationServiceOffDetail =>
      '必要に応じて、許可なしで続行してください。太陽光発電は、典型的な肩の季節に戻ります。';

  @override
  String get locationNoFixTitle => '修正できませんでした。';

  @override
  String get locationNoFixBody =>
      '許可は得られましたが、現在、携帯電話の位置がありません。通常は屋内、地下、またはコールド スタートです。';

  @override
  String get locationNoFixDetail =>
      'もう一度試すか、続行してください。次に空の見える場所でアプリを開いたときに取得します。';

  @override
  String get keepMyNumberLive => '無料トライアルを開始する';

  @override
  String get explainTitle => '算術';

  @override
  String get explainSubtitle => '私たちの仕事を紹介します。とにかく確認してください。';

  @override
  String get explainEstimates =>
      'これらはセットアップからの推定値です。充填量を記録すると、これがあなたに特有のものになります。10 台中 6 台のバンは 5 回目の充填までに 8% 以内にあり、6 週間後には 6 台中 5 台になります。';

  @override
  String get explainWhyThisOne => 'なぜこれなのか';

  @override
  String explainBinding(String binding) {
    return 'これらはそれぞれ、容量をレートで割ったものです。$binding は最小の答えを与えるため、それが限界となります。';
  }

  @override
  String explainCloseCall(String names) {
    return 'これらはそれぞれ、容量をレートで割ったものです。$names はお互いのマージン内に着地するため、どちらが先に着地したかはわかりません。Logging a few fills separates them.';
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
    return '$label, $days, $confidence.$cap。$rate';
  }

  @override
  String explainBetween(String low, String high) {
    return 'between $low and $high';
  }

  @override
  String get revealYourAutonomy => 'YOU CAN STAY OUT';

  @override
  String revealYouSaid(String guess) {
    return 'YOU SAID $guess';
  }

  @override
  String revealHeroSemantic(String duration) {
    return 'You can stay out $duration';
  }

  @override
  String revealGapMore(String delta) {
    return 'That\'s $delta more than you thought.';
  }

  @override
  String revealGapLess(String delta) {
    return 'That\'s$delta は思ったより少ないです。';
  }

  @override
  String revealGapAtLeastMore(String delta) {
    return 'それは、思っていたより少なくとも $delta 多いです。';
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
    return 'それは、思っていたより少なくとも $delta 少ないです。';
  }

  @override
  String horizonUntil(String weekday) {
    return '$weekday までは大丈夫です。';
  }

  @override
  String get horizonTodayMorning => '今朝は乾いています。';

  @override
  String get horizonTodayAfternoon => '今日の午後は乾いています。';

  @override
  String get horizonTodayEvening => '今晩は水がなくなりました。';

  @override
  String get horizonTodayNight => '今夜は水がなくなりました。';

  @override
  String get horizonTomorrowMorning => '明日の朝は水がなくなりました。';

  @override
  String get horizonTomorrowAfternoon => '明日の午後は水がなくなりました。';

  @override
  String get horizonTomorrowEvening => '明日の夕方には水がなくなりました。';

  @override
  String get horizonTomorrowNight => '明日の夜は水がなくなりました。';

  @override
  String get horizonBeyond => '1 週間以上の外出です。予測が入ったら絞り込みます。';

  @override
  String get revealSharpenSolar => 'ソーラーをシャープにします';

  @override
  String get revealSkip => '結果にスキップ';

  @override
  String get revealWhatWouldFixIt => 'より長くできるものは何ですか?';

  @override
  String get revealWhatWouldFixItHint => 'ビルドを移動して、数字が続くのを見てください';

  @override
  String get tuneTitle => 'より長くできるものは何ですか?';

  @override
  String get tuneSubtitle => '何でも移動してください。番号が続きます。';

  @override
  String get tuneDisclaimer =>
      'ここではビルドを変更するものは何もありません。これは、あなたが持っているかもしれないバンに対する同じ算術実行です。';

  @override
  String get tuneHowWeGotThis => 'これを入手した方法';

  @override
  String get tuneFreshWater => '淡水';

  @override
  String get tuneGreyWater => '灰色の水';

  @override
  String get tuneGreyTank => '灰色のタンク';

  @override
  String get tunePropaneBottles => 'プロパンボトル';

  @override
  String get tuneSolar => 'ソーラー';

  @override
  String get tuneBattery => 'バッテリー';

  @override
  String tuneWatts(String value) {
    return '$value W';
  }

  @override
  String tuneAmpHours(String value) {
    return '$value ああ';
  }

  @override
  String get confirmedTitle => 'もう参加中です。トライアルが開始されました。';

  @override
  String get confirmedTrialEndsPrefix => 'トライアルは';

  @override
  String get confirmedRemindSuffix => 'に終了します。ストアのサブスクリプション設定でいつでもキャンセルできます。';

  @override
  String get confirmedLogFirstPrefix =>
      '最初に行うべきことの 1 つは、現在の水位を記録することです。これにより、推定値が';

  @override
  String get confirmedYour => 'あなたの';

  @override
  String get confirmedNumberSuffix => '数値に変わります。';

  @override
  String get confirmedLogMyLevels => 'レベルを記録';

  @override
  String get confirmedLater => '後で行います';

  @override
  String get logActionFillWater => '満水の淡水';

  @override
  String get logActionDumpGrey => '廃棄された灰色';

  @override
  String get logActionFillPropane => '補充されたプロパン';

  @override
  String get logActionShorePower => '陸上電源';

  @override
  String get logConfirmFillWater => '淡水記録されました。';

  @override
  String get logConfirmDumpGrey => '灰色のダンプが記録されました。';

  @override
  String get logConfirmFillPropane => 'プロパンが記録されました。';

  @override
  String get logConfirmShorePower => '陸上電力が記録されました。';

  @override
  String get logFullHintWater => '先頭まで満たされました';

  @override
  String get logFullHintGrey => '完全に空になりました';

  @override
  String get logFullHintPropane => 'ボトルが満杯';

  @override
  String get logFullHintPower => 'バッテリーが満杯に戻りました';

  @override
  String get logModeFilledUp => '満タン';

  @override
  String get logModeEmptied => '空になった';

  @override
  String get logModeAdded => '追加';

  @override
  String get logModeDumped => '廃棄';

  @override
  String get logModeTankReads => 'タンクの読み取り';

  @override
  String get logIt => 'ログit';

  @override
  String get logStepLess => '少ない';

  @override
  String get logStepMore => 'もっと';

  @override
  String get logExactTitle => '正確な金額';

  @override
  String get logExactHint => '正確な金額を入力してください';

  @override
  String logExactRange(String min, String max) {
    return '$minから$max';
  }

  @override
  String logLevelSemantic(String action) {
    return '$actionレベル';
  }

  @override
  String logPercentSemantic(int percent) {
    return '$percentパーセント';
  }

  @override
  String logAmountSemantic(String action, String amount) {
    return '$action、$amount';
  }

  @override
  String get modelShiftEyebrow => '成熟したモデル';

  @override
  String modelShiftLead(String noun) {
    return '実際の$nounは';
  }

  @override
  String modelShiftRate(String rate) {
    return '$rate/日です';
  }

  @override
  String modelShiftMiddle(String prior) {
    return '、私たちが想定していた$priorではありません。あなたの電話番号';
  }

  @override
  String modelShiftGain(String days, String direction) {
    return 'は $days 日かかりました $direction';
  }

  @override
  String get modelShiftLonger => '長い';

  @override
  String get modelShiftShorter => '短い';

  @override
  String get modelShiftBody => '十分なデータがあります。推定値から実際の消費量に切り替えます。';

  @override
  String get modelShiftNounWater => '水の使用';

  @override
  String get modelShiftNounGrey => '雑排水の生産';

  @override
  String get modelShiftNounPower => '消費電力';

  @override
  String get modelShiftNounPropane => 'プロパンの使用';

  @override
  String get analyticsTitle => 'アプリの改善にご協力ください';

  @override
  String get analyticsBody =>
      'デフォルトではオフ。これをオンにすると、どの画面に到達したか、およびセットアップでおおよそどのくらいの距離まで到達したかが、正確な数値ではなく帯で送信されます。あなたの位置、ログ、あなたやあなたのバンを特定するものは決してありません。いつでも再度オフにすることができます。';

  @override
  String get buildTitle => 'ビルド';

  @override
  String get buildSubtitle => '何でも移動してください。番号が続きます。';

  @override
  String get buildFreshWater => '淡水';

  @override
  String get buildGreyWater => '灰色の水';

  @override
  String get buildBattery => 'バッテリー';

  @override
  String get buildSolar => 'ソーラー';

  @override
  String buildAmpHours(String value) {
    return '$value Ah';
  }

  @override
  String buildWatts(String value) {
    return '$value W';
  }

  @override
  String get buildCrew => '乗組員';

  @override
  String get buildCrewSolo => 'ソロ';

  @override
  String get buildCrewTwo => '二人';

  @override
  String get buildCrewTwoKids => '二人+子供';

  @override
  String get buildSave => 'ビルドに保存';

  @override
  String get buildSaved => 'Build saved.';

  @override
  String get buildSaveFailed =>
      'Couldn\'t save your build. Your changes are still here.';

  @override
  String get buildDiscard => '破棄';

  @override
  String get buildDiscardTitle => 'Discard changes?';

  @override
  String get buildDiscardBody =>
      'Your edited setup hasn\'t been saved. Discard it and go back to your saved build?';

  @override
  String get buildShare => 'セットアップを共有';

  @override
  String get shareEmpty => '私のバンがオフグリッドでどれくらい持続するかを調べています。';

  @override
  String shareFresh(String amount) {
    return '$amount新鮮';
  }

  @override
  String shareGrey(String amount) {
    return '$amountグレー';
  }

  @override
  String shareSolar(String watts) {
    return '$watts W ソーラー';
  }

  @override
  String get buildOfflineMaps => 'オフライン マップとストレージ';

  @override
  String get buildSubscription => 'サブスクリプション';

  @override
  String get buildDiagnostics => '診断';

  @override
  String get notifyHeading => '通知';

  @override
  String get notifyVanLabel => 'あなたのバン';

  @override
  String get notifyVanDetail =>
      'タンク、電力、予報 — 何かができることを変えようとしているときのみ。この電話で動作したため、電波が届かない状態で到着しました。';

  @override
  String get notifySilent => 'オフ。何も通知されません。';

  @override
  String notifyQuietHours(String from, String until, int cap) {
    return '$from:00 から $until:00 までは何も送信されず、1 週間に $cap を超えることはありません。両方をオフにすると、何も表示されません。';
  }

  @override
  String get notifyOngoingLabel => '番号を目立たないようにしてください';

  @override
  String get notifyOngoingDetail =>
      '残り時間を示すサイレントで永続的な通知。音も鳴らず、週の上限にカウントされることもありません。';

  @override
  String get notifyObserveLabel => 'アプリに私がどこにいるかを通知させます';

  @override
  String get notifyObserveDetail =>
      'アプリを開くたびに 1 つの位置が修正され、運転した日を計算するために使用されます。どこにも何も送信されません。';

  @override
  String get notifyOffWhat => 'Vantera の通知はオフになっています。';

  @override
  String get notifyOffKnown => 'オンに戻すまで何も届きません — アプリ内の他のすべては影響を受けません。';

  @override
  String get notifyOpenSettings => '通知設定を開きます';

  @override
  String get whatIfWouldBe => 'WOULD BE';

  @override
  String whatIfNoChange(String resource) {
    return '移動しません — $resource はまだ不足していますまず。';
  }

  @override
  String whatIfLimit(String resource, String days) {
    return '$resource が限界です · $days';
  }

  @override
  String get factCost => 'コスト';

  @override
  String get factAccess => 'アクセス';

  @override
  String get factFitting => 'フィッティング';

  @override
  String get factWaterPressure => '水圧';

  @override
  String get factOperator => 'オペレーター';

  @override
  String get factHeightBarrier => '高さの壁';

  @override
  String get factNotKnown => '不明';

  @override
  String get disagreementTitle => 'レポート同意しません';

  @override
  String disagreementCount(int count, String verdict) {
    return '$count × $verdict';
  }

  @override
  String disagreementBodyNoConsensus(String counts) {
    return '$counts。ここでは何も解決されていません。';
  }

  @override
  String disagreementBody(String counts, String verdict) {
    return '$counts。ここでは何も解決されていません。最新のレポートでは、$verdict.';
  }

  @override
  String get verdictWorking => '__作業中と書かれています。';

  @override
  String get verdictBlocked => 'ブロックされています';

  @override
  String get verdictClosed => '永久閉鎖';

  @override
  String get verdictPriceChanged => '価格が変更されました';

  @override
  String get verdictBarrierWrong => 'バリアの高さが間違っています';

  @override
  String get verdictMoved => '移動';

  @override
  String get verdictBroken => '破損';

  @override
  String get reportSheetTitle => '何か問題がありますか?';

  @override
  String get reportSheetNoteHint => '他に何かありますか?(オプション)';

  @override
  String get reportSheetTakePhoto => '写真を撮る';

  @override
  String get reportSheetChoosePhoto => 'ライブラリから選択';

  @override
  String get photoDeniedTitle => 'アクセスがオフになっています';

  @override
  String get photoDeniedBody =>
      'Vantera はレポートに写真を添付するためにアクセスする必要があります。このアプリの携帯電話の設定でオンにすることができます — 写真はこの携帯電話に残ります。';

  @override
  String get reportSheetPhotoAttached => '写真が添付されました · 削除';

  @override
  String get reportSheetSubmit => 'レポートを送信';

  @override
  String reportSheetPhotoRejected(String reason) {
    return '写真は使用できません: $reason';
  }

  @override
  String get reportSheetThanks => '報告されました — ありがとうございます';

  @override
  String get reportSheetRateLimited => 'これはたくさんの報告です。しばらくしてからもう一度お試しください。';

  @override
  String get detailOwnPhotoNote => 'あなたの写真。この電話に保存されており、共有されません。';

  @override
  String get detailPhotoMissing =>
      'Your photo for this stop is no longer on this phone. Take a new one below to attach it again.';

  @override
  String get directions => '道順';

  @override
  String get details => '詳細';

  @override
  String get detailConfirm => '確認';

  @override
  String get detailConfirmed => '確認済み';

  @override
  String get detailReportProblem => '問題を報告';

  @override
  String get detailConfirmThanks => '確認済み — ありがとうございます';

  @override
  String get detailConfirmFailed => '保存されませんでした。もう一度お試しください。';

  @override
  String get detailLoadFailedTitle => 'このストップを読み込めませんでした';

  @override
  String get detailLoadFailedBody =>
      '読み取りに失敗しました — ストップはまだこの電話上にある可能性があります。戻ってもう一度お試しください。';

  @override
  String get detailConfirmRateLimited => 'これは多くの確認事項です。しばらくしてからもう一度お試しください。';

  @override
  String noMapsApp(String coordinate) {
    return '地図アプリなし — $coordinate';
  }

  @override
  String noMapsAppCopied(String coordinate) {
    return '地図アプリなし — $coordinate コピーされました';
  }

  @override
  String get detailAttribution =>
      'データ © OpenStreetMap 貢献者、ODbL。コミュニティ レポートは、ここに立った人々からのものです。';

  @override
  String get detailMissingTitle => '停留所はダウンロードされていません';

  @override
  String get detailMissingBody =>
      'この停留所は、この電話のどの地域にもありません。該当する地域をダウンロードすると、信号なしでここに表示されます。';

  @override
  String get nearestWater => '最寄りの淡水';

  @override
  String get nearestGrey => '最寄りのグレーダンプ';

  @override
  String get nearestPropane => '最寄りのプロパン';

  @override
  String get nearestHookup => '最寄りのフックアップ';

  @override
  String get nearestNoLocation => '現在地を追加して近くの停留所を表示';

  @override
  String get nearestNoStops => 'このエリアにはまだ停留所がキャッシュされていません';

  @override
  String nearestBest(String name, int minutes) {
    return '$name ·$minutes分迂回';
  }

  @override
  String get listEmptyNoLocationTitle => '位置情報がまだありません';

  @override
  String get listEmptyNoLocationBody =>
      'ストップはルートからどれだけ離れているかによってランク付けされるため、現在地を知る必要があります。';

  @override
  String get listEmptyNoTilesTitle => 'このビルドにはマップがありません';

  @override
  String get listEmptyNoTilesBody =>
      'このビルドにはタイル ソースが構成されていないため、ストップはリスト表示できますが、描画できません。ランキングはまだ機能しています。';

  @override
  String get listEmptyNoDataTitle => 'ここには何もダウンロードされていません';

  @override
  String get listEmptyNoDataBody => 'No stops saved for this area yet.';

  @override
  String listSemanticDetour(int minutes) {
    return '$minutes 分の迂回路';
  }

  @override
  String get listSemanticEstimated => '推定';

  @override
  String listSemanticKilometres(int km) {
    return '$km キロメートル離れた';
  }

  @override
  String listSemanticDistance(String distance) {
    return '$distance 離れた';
  }

  @override
  String get listSemanticBlocked => 'ブロック報告';

  @override
  String minutesShort(int minutes) {
    return '$minutes 分';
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
    return 'ブロックされたことを報告 $ago';
  }

  @override
  String freshnessVans(int count, String ago) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 台のバンで確認 · 最後 $ago',
      one: '1 台のバンで確認 · $ago',
    );
    return '$_temp0';
  }

  @override
  String freshnessConfirmed(String ago) {
    return '最後に確認$ago';
  }

  @override
  String agoMonths(int count) {
    return '$count か月前';
  }

  @override
  String agoWeeks(int count) {
    return '$count 週間前';
  }

  @override
  String agoDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 日前',
      one: '1 日前',
    );
    return '$_temp0';
  }

  @override
  String agoHours(int count) {
    return '$count 時間前';
  }

  @override
  String get agoJustNow => '今';

  @override
  String cardDetour(int minutes) {
    return '$minutes 分迂回';
  }

  @override
  String cardDetourEstimated(int minutes) {
    return '~$minutes 分迂回、推定';
  }

  @override
  String get chipPotableWater => '飲料水';

  @override
  String get chipBlack => '黒';

  @override
  String get chipLpg => 'LPG';

  @override
  String get chipShorePower => '陸上電力';

  @override
  String chipHeightLimit(String height) {
    return '$height制限';
  }

  @override
  String get chipHeightUnknown => '身長不明';

  @override
  String get back => '戻る';

  @override
  String get forecastTitle => '次の7日間';

  @override
  String get forecastPlanEyebrow => '計画';

  @override
  String get forecastEmpty => '計画はまだ作成できません — 1、2レベルを記録してから戻ってください。';

  @override
  String get forecastRefreshFailed =>
      'Couldn\'t refresh the forecast. Showing the last saved plan.';

  @override
  String get forecastLive => 'ライブ予測.';

  @override
  String forecastLiveKnown(String age) {
    return '更新$age.';
  }

  @override
  String get forecastCached => 'キャッシュされた予測.';

  @override
  String forecastCachedKnown(String age) {
    return '最終更新$age — それ以来接続がありません。';
  }

  @override
  String get forecastClimatology => '今週の一部の天気予報はありません。';

  @override
  String get forecastClimatologyKnown => '現在地の季節平均を使用しています。';

  @override
  String get today => '今日';

  @override
  String get tomorrow => '明日';

  @override
  String forecastDaySemantic(
    String when,
    String limitedBy,
    String remaining,
    String weather,
  ) {
    return '$when、制限付き$limitedBy、残り$remaining、$weather';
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
  String get weatherTypicalSun => '典型的な太陽';

  @override
  String weatherSunHours(String value) {
    return '${value}sun-h';
  }

  @override
  String weatherCelsius(String value) {
    return '$value °C';
  }

  @override
  String get rungForecast => '予測';

  @override
  String get rungCached => 'キャッシュ';

  @override
  String get rungSeasonal => '季節';

  @override
  String get rungNoData => 'データなし';

  @override
  String get spokenFreshWater => '淡水';

  @override
  String get spokenGreyWater => '雑水';

  @override
  String get spokenPower => '電力';

  @override
  String get spokenPropane => 'プロパン';

  @override
  String get spokenBattery => 'この日はバッテリー';

  @override
  String whyRunsOutFirst(String resource) {
    return '$resource が最初に切れます。';
  }

  @override
  String whyRange(String low, String high, String basis) {
    return 'このままでは $low と $high の間 — $basis.';
  }

  @override
  String get whyBasisToday => '今日の天気が最もよく知られています';

  @override
  String whyBasisDay(int day) {
    return '予報の$day日';
  }

  @override
  String caveatAssumingFull(String resources) {
    return 'タンクが満タンであると仮定すると、$resourcesにはまだ何も記録されていません。レベルをログに記録すると、この計画は仮定ではなく測定値になります。';
  }

  @override
  String caveatList(String items, String last) {
    return '$items および $last';
  }

  @override
  String get diagnosticsTitle => '診断';

  @override
  String get clockSkewWhat => '携帯電話の時計が移動しました。';

  @override
  String clockSkewKnown(String duration) {
    return 'ログの一部は将来 $duration の日付になっているため、それに追いつくまでアプリ内の時刻が間違っている可能性があります。レベルと合計は影響を受けません。';
  }

  @override
  String durationDays(int count) {
    return '$count 日';
  }

  @override
  String durationHours(int count) {
    return '$count 時間';
  }

  @override
  String get diagnosticsRecentErrors => '最近のエラー';

  @override
  String get diagnosticsNoErrors => 'このセッションでは何も問題は発生していません。';

  @override
  String get diagnosticsBreadcrumbs => 'BREADCRUMBS';

  @override
  String get diagnosticsNoBreadcrumbs => 'まだ何も記録されていません。';

  @override
  String get diagnosticsExport => 'エクスポートのサポートBundle';

  @override
  String get diagnosticsExportHint => 'レポート ファイルを含む共有シートを開きます。位置データが含まれていません。';

  @override
  String get diagnosticsExportNoDb =>
      'エクスポートするものはありません — この起動時にデータベースを開けませんでした。';

  @override
  String get diagnosticsExportFailed => 'バンドルを構築できませんでした。もう一度お試しください。';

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
      'このバンドルには、数、バージョン、エラー メッセージがリストされています。これには、あなたの位置、ログの内容、または電子メールが含まれることはありません。';

  @override
  String get recent => 'RECENT';

  @override
  String get last14Days => '過去 14 日間';

  @override
  String get yourLog => 'あなたのログ';

  @override
  String get worksOffline => 'オフラインで動作します · 後で同期します';

  @override
  String get opensAmountEntry => '金額エントリを開きます';

  @override
  String get filterAll => 'すべて';

  @override
  String get filterFresh => '新鮮';

  @override
  String get logEmptyFilteredTitle => 'ここにはまだ何もありません';

  @override
  String get logEmptyTitle => 'エントリはまだありません';

  @override
  String get logEmptyFilteredBody =>
      'このリソースについては何も記録されていません。他のリソースにはエントリがある場合があります。';

  @override
  String get logEmptyBody =>
      'この数値は、セットアップからフィルまたはダンプを記録するまでの推定値です。最初の 1 つは、モデルに最も多くのことを教えるものです。';

  @override
  String get logLoadFailedWhat => 'ログを読み込むことができませんでした。';

  @override
  String get logLoadFailedKnown =>
      'エントリはまだこの電話に保存されています — アプリを再起動して、もう一度試してください。';

  @override
  String logReads(String amount) {
    return 'reads $amount';
  }

  @override
  String get logWaitingToSync => '同期を待っています';

  @override
  String get logRowFresh => '淡水';

  @override
  String get logRowGrey => 'グレー水';

  @override
  String get logRowPropane => 'プロパン';

  @override
  String get logRowPower => '電源';

  @override
  String get undoFailed => 'そのエントリを復元できませんでした。';

  @override
  String get recentUnavailable => '最近のエントリをロードできませんでした。これらはまだこの電話に保存されています。';

  @override
  String get resourceNoEntries => 'このリソースにはまだエントリがありません。';

  @override
  String get resourceMissingTitle => '適合していません';

  @override
  String resourceMissingBody(Object resource) {
    return 'このバンには $resource システムがセットアップされていないため、ここで測定できるものはありません。';
  }

  @override
  String percentAccurate(int percent) {
    return '$percent% の精度';
  }

  @override
  String modelAccurateSemantic(int percent) {
    return 'モデルの精度は$percentパーセントです';
  }

  @override
  String vsEstimate(String delta) {
    return '$delta% 対推定';
  }

  @override
  String get chartCaptionMeasured => 'バーはあなたが使ったものです。破線は私たちが推定したものです。';

  @override
  String get chartCaptionEstimated => 'このウィンドウにはまだ何も記録されていません。点線はセットアップの推定値です。';

  @override
  String get confidenceEstimated => '設定から推定';

  @override
  String get confidenceLearning => 'ログから学ぶ';

  @override
  String get confidenceMeasured => 'ログから測定';

  @override
  String get unitSpokenLitres => 'リットル';

  @override
  String get unitSpokenGallons => 'ガロン';

  @override
  String get unitSpokenKilograms => 'キログラム';

  @override
  String get unitSpokenPounds => 'ポンド';

  @override
  String get unitSpokenWattHours => 'ワット時';

  @override
  String get breakdownShowers => 'シャワー';

  @override
  String get breakdownDishes => '食器';

  @override
  String get breakdownDrinkingCooking => '飲むこと＋料理すること';

  @override
  String get breakdownHygiene => '衛生';

  @override
  String get breakdownDog => '犬';

  @override
  String get breakdownShowerDishesHygiene => 'シャワー + 食器 + 衛生';

  @override
  String get breakdownCaptured => 'キャプチャ';

  @override
  String get breakdownGenerated => '生成';

  @override
  String get breakdownLoad => 'ロード';

  @override
  String get breakdownSolar => 'ソーラー';

  @override
  String get breakdownAlternator => 'オルタネーター';

  @override
  String get breakdownFridge => '冷蔵庫';

  @override
  String get breakdownDevices => 'デバイス';

  @override
  String get breakdownWaterPump => 'ウォーターポンプ';

  @override
  String get breakdownHeaterFan => 'ヒーターファン';

  @override
  String get breakdownInverterIdle => 'インバーターidle';

  @override
  String get breakdownParasitic => 'parasitic';

  @override
  String get breakdownCooking => 'cooking';

  @override
  String get breakdownHeating => 'heating';

  @override
  String get downloadsLoadFailedWhat => 'ダウンロードをリストに表示できませんでした。';

  @override
  String get downloadsLoadFailedKnown => 'マップ自体はまだこの電話にあります。';

  @override
  String get deleteRegionFailed => 'そのダウンロードを削除できませんでした。この電話にはまだ残っています。';

  @override
  String get nearestUnavailable => '近くの停留所を確認できませんでした';

  @override
  String get stopsLoadFailed => '停留所を読み込めませんでした。ダウンロードはまだこの携帯電話にあります。';

  @override
  String get reportSheetFailed =>
      'レポートを送信できませんでした。メモと写真はまだここにあります。もう一度お試しください。';

  @override
  String get reportSheetPhotoFailed => '写真を添付できませんでした。';

  @override
  String get verdictOther => '変更';

  @override
  String get photoConsent =>
      '写真はこの携帯電話にのみ保存されます。位置情報とカメラ情報は写真が保存される前に削除され、アップロードされたり他の人に表示されたりすることはありません。';

  @override
  String get dwellPromptArrived => '落ち着きました。タンクの簡単なチェックにより、今後数日間の正確性が向上しました。';

  @override
  String get dwellPromptDeparted =>
      '再び移動中。駐車中に使用した内容が、私たちに教えていただける中で最も役立つ情報です。';

  @override
  String get dwellPromptLogLevels => 'ログ レベル';

  @override
  String get dwellPromptLogFillDump => 'フィルまたはダンプをログに記録';

  @override
  String get dwellPromptNotNow => '今は不要';

  @override
  String get dwellPromptStopAsking => '質問をやめてください';

  @override
  String get dwellStopTitle => 'これらのチェックインを停止しますか?';

  @override
  String get dwellStopBody =>
      'アプリは、駐車したことを認識しなくなり、再度ログを記録することを提案しなくなります。[ビルド] タブの通知設定からいつでもオンに戻すことができます。';

  @override
  String get dwellStopCancel => 'そのままにしておきます';

  @override
  String get dwellStopDone => 'チェックインはオフになっています。[ビルド] タブでいつでもオンに戻すことができます。';

  @override
  String get dwellStopFailed => '保存できませんでした。チェックインはまだ続いています。';

  @override
  String verdictCloseCall(String list) {
    return '$list は一緒になくなります。';
  }

  @override
  String get verdictCloseCallDetail =>
      'これらはこの推定値の範囲内です — いくつかの充填を記録すると、それらを区別できます。';

  @override
  String get verdictGrey => '灰色の水が最初になくなります。';

  @override
  String get verdictWater => '真水が最初になくなります。';

  @override
  String get verdictPower => '電力が最初になくなります。';

  @override
  String get verdictPropane => 'プロパンがなくなりますまず。';

  @override
  String get verdictNotPower => '電源ではありません。ほとんどの人はこれを誤解します。';

  @override
  String verdictPowerHeadroom(int days) {
    return '灰色のタンクには、使用していない$days日分の余裕があります。';
  }

  @override
  String get verdictPowerNoHeadroom => '他に妨げるものはありません。';

  @override
  String get verdictPropaneDetail => '水ではありません。タンクはボトルよりも長持ちします。';

  @override
  String get stripNow => '現在';

  @override
  String stripDaySemantic(String when, String resource) {
    return '$when、$resource';
  }

  @override
  String stripFlipTail(String resource) {
    return 'によって制限されています。代わりに、$resource が制限になります。';
  }

  @override
  String stripFlipTailBecause(String because, String resource) {
    return '— $because。代わりに、$resource が制限になります。';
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
  String get listEmptyFilteredTitle => 'フィルターに一致するストップはありません';

  @override
  String listEmptyFilteredBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 個のストップがここにダウンロードされていますが、フィルターによりすべてが非表示になります。',
      one: 'この付近で 1 ストップがダウンロードされていますが、フィルターは非表示になります',
    );
    return '$_temp0';
  }

  @override
  String get listClearFilters => 'フィルターをクリア';

  @override
  String get mapRecentre => '私のバンの中心';

  @override
  String get gateDiagnostics => '診断とサポート';

  @override
  String resourceLogCta(String resource) {
    return 'ログ $resource';
  }

  @override
  String get logActionDumpBlack => '黒でダンプ';

  @override
  String get logConfirmDumpBlack => '黒いダンプが記録されました。';

  @override
  String get logFullHintBlack => '完全に空になりました';

  @override
  String get logRowBlack => '黒い水';

  @override
  String get logWhenEyebrow => 'いつ';

  @override
  String get logWhenNow => '今';

  @override
  String get logWhenHint => 'これが起こった時期を変更してください';

  @override
  String get logWhenFuture => '過去の時刻を選択してください — エントリは今より遅く発生することはできません。';

  @override
  String logWhenSemantic(String when) {
    return '発生$when';
  }

  @override
  String get recoveryVaultTitle => '開始fresh';

  @override
  String get recoveryVaultBody =>
      'このデバイスは以前のデータベースのロックを解除できなかったため、新しいデータベースが開始されました。何も削除されませんでした。古いファイルは vantera.sqlite.orphaned としてアプリのストレージ内に保存されており、サポートはそれを回復する方法について相談できます。';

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
