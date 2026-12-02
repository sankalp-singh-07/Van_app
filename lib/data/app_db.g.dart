// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_db.dart';

// ignore_for_file: type=lint
class $VanProfilesTable extends VanProfiles
    with TableInfo<$VanProfilesTable, VanProfileRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $VanProfilesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _rigIdxMeta = const VerificationMeta('rigIdx');
  @override
  late final GeneratedColumn<int> rigIdx = GeneratedColumn<int>(
    'rig_idx',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(-1),
  );
  static const VerificationMeta _unitsMeta = const VerificationMeta('units');
  @override
  late final GeneratedColumn<String> units = GeneratedColumn<String>(
    'units',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('L'),
  );
  static const VerificationMeta _freshLitresMeta = const VerificationMeta(
    'freshLitres',
  );
  @override
  late final GeneratedColumn<int> freshLitres = GeneratedColumn<int>(
    'fresh_litres',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _greyLitresMeta = const VerificationMeta(
    'greyLitres',
  );
  @override
  late final GeneratedColumn<int> greyLitres = GeneratedColumn<int>(
    'grey_litres',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<GreyKind, String> greyType =
      GeneratedColumn<String>(
        'grey_type',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<GreyKind>($VanProfilesTable.$convertergreyType);
  static const VerificationMeta _batteryAhMeta = const VerificationMeta(
    'batteryAh',
  );
  @override
  late final GeneratedColumn<int> batteryAh = GeneratedColumn<int>(
    'battery_ah',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<Chemistry, String> chemistry =
      GeneratedColumn<String>(
        'chemistry',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<Chemistry>($VanProfilesTable.$converterchemistry);
  static const VerificationMeta _solarWMeta = const VerificationMeta('solarW');
  @override
  late final GeneratedColumn<int> solarW = GeneratedColumn<int>(
    'solar_w',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bottleKgMeta = const VerificationMeta(
    'bottleKg',
  );
  @override
  late final GeneratedColumn<int> bottleKg = GeneratedColumn<int>(
    'bottle_kg',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bottleCountMeta = const VerificationMeta(
    'bottleCount',
  );
  @override
  late final GeneratedColumn<int> bottleCount = GeneratedColumn<int>(
    'bottle_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<CrewKind, String> crew =
      GeneratedColumn<String>(
        'crew',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<CrewKind>($VanProfilesTable.$convertercrew);
  static const VerificationMeta _hasDogMeta = const VerificationMeta('hasDog');
  @override
  late final GeneratedColumn<bool> hasDog = GeneratedColumn<bool>(
    'has_dog',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("has_dog" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _latitudeMeta = const VerificationMeta(
    'latitude',
  );
  @override
  late final GeneratedColumn<double> latitude = GeneratedColumn<double>(
    'latitude',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _longitudeMeta = const VerificationMeta(
    'longitude',
  );
  @override
  late final GeneratedColumn<double> longitude = GeneratedColumn<double>(
    'longitude',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _onboardingStepMeta = const VerificationMeta(
    'onboardingStep',
  );
  @override
  late final GeneratedColumn<String> onboardingStep = GeneratedColumn<String>(
    'onboarding_step',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _passiveObservationMeta =
      const VerificationMeta('passiveObservation');
  @override
  late final GeneratedColumn<bool> passiveObservation = GeneratedColumn<bool>(
    'passive_observation',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("passive_observation" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _notifyOperationalMeta = const VerificationMeta(
    'notifyOperational',
  );
  @override
  late final GeneratedColumn<bool> notifyOperational = GeneratedColumn<bool>(
    'notify_operational',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("notify_operational" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _notifyLifecycleMeta = const VerificationMeta(
    'notifyLifecycle',
  );
  @override
  late final GeneratedColumn<bool> notifyLifecycle = GeneratedColumn<bool>(
    'notify_lifecycle',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("notify_lifecycle" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _notifyPermissionAskedMeta =
      const VerificationMeta('notifyPermissionAsked');
  @override
  late final GeneratedColumn<bool> notifyPermissionAsked =
      GeneratedColumn<bool>(
        'notify_permission_asked',
        aliasedName,
        false,
        type: DriftSqlType.bool,
        requiredDuringInsert: false,
        defaultConstraints: GeneratedColumn.constraintIsAlways(
          'CHECK ("notify_permission_asked" IN (0, 1))',
        ),
        defaultValue: const Constant(false),
      );
  static const VerificationMeta _trialStartedAtMeta = const VerificationMeta(
    'trialStartedAt',
  );
  @override
  late final GeneratedColumn<DateTime> trialStartedAt =
      GeneratedColumn<DateTime>(
        'trial_started_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _analyticsConsentMeta = const VerificationMeta(
    'analyticsConsent',
  );
  @override
  late final GeneratedColumn<String> analyticsConsent = GeneratedColumn<String>(
    'analytics_consent',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _heaterBurnsPropaneMeta =
      const VerificationMeta('heaterBurnsPropane');
  @override
  late final GeneratedColumn<bool> heaterBurnsPropane = GeneratedColumn<bool>(
    'heater_burns_propane',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("heater_burns_propane" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _lastHeroHoursMeta = const VerificationMeta(
    'lastHeroHours',
  );
  @override
  late final GeneratedColumn<int> lastHeroHours = GeneratedColumn<int>(
    'last_hero_hours',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastHeroAtMeta = const VerificationMeta(
    'lastHeroAt',
  );
  @override
  late final GeneratedColumn<DateTime> lastHeroAt = GeneratedColumn<DateTime>(
    'last_hero_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _widgetPromptDismissedAtMeta =
      const VerificationMeta('widgetPromptDismissedAt');
  @override
  late final GeneratedColumn<DateTime> widgetPromptDismissedAt =
      GeneratedColumn<DateTime>(
        'widget_prompt_dismissed_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _trialLapsedReportedAtMeta =
      const VerificationMeta('trialLapsedReportedAt');
  @override
  late final GeneratedColumn<DateTime> trialLapsedReportedAt =
      GeneratedColumn<DateTime>(
        'trial_lapsed_reported_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _syncedAtMeta = const VerificationMeta(
    'syncedAt',
  );
  @override
  late final GeneratedColumn<DateTime> syncedAt = GeneratedColumn<DateTime>(
    'synced_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    rigIdx,
    units,
    freshLitres,
    greyLitres,
    greyType,
    batteryAh,
    chemistry,
    solarW,
    bottleKg,
    bottleCount,
    crew,
    hasDog,
    latitude,
    longitude,
    onboardingStep,
    passiveObservation,
    notifyOperational,
    notifyLifecycle,
    notifyPermissionAsked,
    trialStartedAt,
    analyticsConsent,
    heaterBurnsPropane,
    lastHeroHours,
    lastHeroAt,
    widgetPromptDismissedAt,
    trialLapsedReportedAt,
    updatedAt,
    syncedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'van_profiles';
  @override
  VerificationContext validateIntegrity(
    Insertable<VanProfileRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('rig_idx')) {
      context.handle(
        _rigIdxMeta,
        rigIdx.isAcceptableOrUnknown(data['rig_idx']!, _rigIdxMeta),
      );
    }
    if (data.containsKey('units')) {
      context.handle(
        _unitsMeta,
        units.isAcceptableOrUnknown(data['units']!, _unitsMeta),
      );
    }
    if (data.containsKey('fresh_litres')) {
      context.handle(
        _freshLitresMeta,
        freshLitres.isAcceptableOrUnknown(
          data['fresh_litres']!,
          _freshLitresMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_freshLitresMeta);
    }
    if (data.containsKey('grey_litres')) {
      context.handle(
        _greyLitresMeta,
        greyLitres.isAcceptableOrUnknown(data['grey_litres']!, _greyLitresMeta),
      );
    } else if (isInserting) {
      context.missing(_greyLitresMeta);
    }
    if (data.containsKey('battery_ah')) {
      context.handle(
        _batteryAhMeta,
        batteryAh.isAcceptableOrUnknown(data['battery_ah']!, _batteryAhMeta),
      );
    } else if (isInserting) {
      context.missing(_batteryAhMeta);
    }
    if (data.containsKey('solar_w')) {
      context.handle(
        _solarWMeta,
        solarW.isAcceptableOrUnknown(data['solar_w']!, _solarWMeta),
      );
    } else if (isInserting) {
      context.missing(_solarWMeta);
    }
    if (data.containsKey('bottle_kg')) {
      context.handle(
        _bottleKgMeta,
        bottleKg.isAcceptableOrUnknown(data['bottle_kg']!, _bottleKgMeta),
      );
    } else if (isInserting) {
      context.missing(_bottleKgMeta);
    }
    if (data.containsKey('bottle_count')) {
      context.handle(
        _bottleCountMeta,
        bottleCount.isAcceptableOrUnknown(
          data['bottle_count']!,
          _bottleCountMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_bottleCountMeta);
    }
    if (data.containsKey('has_dog')) {
      context.handle(
        _hasDogMeta,
        hasDog.isAcceptableOrUnknown(data['has_dog']!, _hasDogMeta),
      );
    }
    if (data.containsKey('latitude')) {
      context.handle(
        _latitudeMeta,
        latitude.isAcceptableOrUnknown(data['latitude']!, _latitudeMeta),
      );
    }
    if (data.containsKey('longitude')) {
      context.handle(
        _longitudeMeta,
        longitude.isAcceptableOrUnknown(data['longitude']!, _longitudeMeta),
      );
    }
    if (data.containsKey('onboarding_step')) {
      context.handle(
        _onboardingStepMeta,
        onboardingStep.isAcceptableOrUnknown(
          data['onboarding_step']!,
          _onboardingStepMeta,
        ),
      );
    }
    if (data.containsKey('passive_observation')) {
      context.handle(
        _passiveObservationMeta,
        passiveObservation.isAcceptableOrUnknown(
          data['passive_observation']!,
          _passiveObservationMeta,
        ),
      );
    }
    if (data.containsKey('notify_operational')) {
      context.handle(
        _notifyOperationalMeta,
        notifyOperational.isAcceptableOrUnknown(
          data['notify_operational']!,
          _notifyOperationalMeta,
        ),
      );
    }
    if (data.containsKey('notify_lifecycle')) {
      context.handle(
        _notifyLifecycleMeta,
        notifyLifecycle.isAcceptableOrUnknown(
          data['notify_lifecycle']!,
          _notifyLifecycleMeta,
        ),
      );
    }
    if (data.containsKey('notify_permission_asked')) {
      context.handle(
        _notifyPermissionAskedMeta,
        notifyPermissionAsked.isAcceptableOrUnknown(
          data['notify_permission_asked']!,
          _notifyPermissionAskedMeta,
        ),
      );
    }
    if (data.containsKey('trial_started_at')) {
      context.handle(
        _trialStartedAtMeta,
        trialStartedAt.isAcceptableOrUnknown(
          data['trial_started_at']!,
          _trialStartedAtMeta,
        ),
      );
    }
    if (data.containsKey('analytics_consent')) {
      context.handle(
        _analyticsConsentMeta,
        analyticsConsent.isAcceptableOrUnknown(
          data['analytics_consent']!,
          _analyticsConsentMeta,
        ),
      );
    }
    if (data.containsKey('heater_burns_propane')) {
      context.handle(
        _heaterBurnsPropaneMeta,
        heaterBurnsPropane.isAcceptableOrUnknown(
          data['heater_burns_propane']!,
          _heaterBurnsPropaneMeta,
        ),
      );
    }
    if (data.containsKey('last_hero_hours')) {
      context.handle(
        _lastHeroHoursMeta,
        lastHeroHours.isAcceptableOrUnknown(
          data['last_hero_hours']!,
          _lastHeroHoursMeta,
        ),
      );
    }
    if (data.containsKey('last_hero_at')) {
      context.handle(
        _lastHeroAtMeta,
        lastHeroAt.isAcceptableOrUnknown(
          data['last_hero_at']!,
          _lastHeroAtMeta,
        ),
      );
    }
    if (data.containsKey('widget_prompt_dismissed_at')) {
      context.handle(
        _widgetPromptDismissedAtMeta,
        widgetPromptDismissedAt.isAcceptableOrUnknown(
          data['widget_prompt_dismissed_at']!,
          _widgetPromptDismissedAtMeta,
        ),
      );
    }
    if (data.containsKey('trial_lapsed_reported_at')) {
      context.handle(
        _trialLapsedReportedAtMeta,
        trialLapsedReportedAt.isAcceptableOrUnknown(
          data['trial_lapsed_reported_at']!,
          _trialLapsedReportedAtMeta,
        ),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('synced_at')) {
      context.handle(
        _syncedAtMeta,
        syncedAt.isAcceptableOrUnknown(data['synced_at']!, _syncedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  VanProfileRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return VanProfileRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      rigIdx: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}rig_idx'],
      )!,
      units: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}units'],
      )!,
      freshLitres: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}fresh_litres'],
      )!,
      greyLitres: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}grey_litres'],
      )!,
      greyType: $VanProfilesTable.$convertergreyType.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}grey_type'],
        )!,
      ),
      batteryAh: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}battery_ah'],
      )!,
      chemistry: $VanProfilesTable.$converterchemistry.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}chemistry'],
        )!,
      ),
      solarW: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}solar_w'],
      )!,
      bottleKg: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}bottle_kg'],
      )!,
      bottleCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}bottle_count'],
      )!,
      crew: $VanProfilesTable.$convertercrew.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}crew'],
        )!,
      ),
      hasDog: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}has_dog'],
      )!,
      latitude: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}latitude'],
      ),
      longitude: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}longitude'],
      ),
      onboardingStep: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}onboarding_step'],
      ),
      passiveObservation: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}passive_observation'],
      )!,
      notifyOperational: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}notify_operational'],
      )!,
      notifyLifecycle: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}notify_lifecycle'],
      )!,
      notifyPermissionAsked: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}notify_permission_asked'],
      )!,
      trialStartedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}trial_started_at'],
      ),
      analyticsConsent: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}analytics_consent'],
      ),
      heaterBurnsPropane: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}heater_burns_propane'],
      )!,
      lastHeroHours: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_hero_hours'],
      ),
      lastHeroAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_hero_at'],
      ),
      widgetPromptDismissedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}widget_prompt_dismissed_at'],
      ),
      trialLapsedReportedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}trial_lapsed_reported_at'],
      ),
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      syncedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}synced_at'],
      ),
    );
  }

  @override
  $VanProfilesTable createAlias(String alias) {
    return $VanProfilesTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<GreyKind, String, String> $convertergreyType =
      const EnumNameConverter<GreyKind>(GreyKind.values);
  static JsonTypeConverter2<Chemistry, String, String> $converterchemistry =
      const EnumNameConverter<Chemistry>(Chemistry.values);
  static JsonTypeConverter2<CrewKind, String, String> $convertercrew =
      const EnumNameConverter<CrewKind>(CrewKind.values);
}

class VanProfileRow extends DataClass implements Insertable<VanProfileRow> {
  final int id;
  final int rigIdx;
  final String units;
  final int freshLitres;
  final int greyLitres;
  final GreyKind greyType;
  final int batteryAh;
  final Chemistry chemistry;
  final int solarW;
  final int bottleKg;
  final int bottleCount;
  final CrewKind crew;
  final bool hasDog;

  /// Where the van is, if the user granted location during onboarding. Null is
  /// the normal, fully-supported state — see `VanState.latitude`.
  ///
  /// This is the one genuinely private column in the table, and the reason
  /// `DbKeyStore` encrypts the whole file rather than a single table.
  final double? latitude;
  final double? longitude;

  /// The onboarding route the user is part-way through, or null once they have
  /// finished. This is what survives process death: the answers live in the
  /// columns above, the position in the flow lives here, and relaunching reads
  /// both before the first frame.
  ///
  /// A route path rather than a step number because the router already owns
  /// the ordering, and a number would silently point at the wrong screen the
  /// first time a step is inserted.
  final String? onboardingStep;

  /// P12's one switch. Off means: sample no positions, classify no days, prompt
  /// nobody. On is the default because the feature costs the user nothing they
  /// have not already granted — it runs only on `whenInUse` permission the app
  /// already has, and with location denied it is off regardless.
  ///
  /// One flag for both halves on purpose. A user turning this off is saying
  /// "stop watching where I am", and a version that kept inferring but stopped
  /// asking would be answering a different question.
  final bool passiveObservation;

  /// P18's two switches. Both default on, but neither can deliver anything
  /// until the OS permission is granted — and that is only asked for after the
  /// first logged fill, never on launch. Defaulting them on therefore grants
  /// nothing: it decides what happens *after* the user says yes, not whether
  /// they are asked.
  ///
  /// Both off is the global "no notifications", and it is honoured by
  /// construction rather than by a third flag — see `NotifySettings.silent`.
  final bool notifyOperational;
  final bool notifyLifecycle;

  /// Whether the permission prompt has been shown. One ask, ever: iOS gives an
  /// app exactly one, and re-asking on Android is how an app gets "don't ask
  /// again" tapped.
  final bool notifyPermissionAsked;

  /// When the trial clock started, or null if it never did.
  ///
  /// ponytail: written by the paywall's own button, not by a receipt. P23 makes
  /// this the store's start date; until then it is the only honest source of
  /// "your trial ends on the 15th", and it is better than the `DateTime.now()`
  /// the confirmation screen used to render, which moved every time the screen
  /// was rebuilt.
  final DateTime? trialStartedAt;

  /// P29 · whether the user has agreed to analytics, as
  /// `Consent.name` — 'unknown', 'granted' or 'denied'.
  ///
  /// **Nullable, and null means unknown.** Consent has three states, not two,
  /// and collapsing "has not answered" into "no" would be convenient right up
  /// to the moment it matters: an opt-in that cannot tell silence from refusal
  /// cannot re-ask when the wording changes, and cannot prove it never
  /// collected before the answer.
  ///
  /// Local to the device and never synced, like the notification switches
  /// beside it — what one phone agreed to is not a fact about the van.
  final String? analyticsConsent;

  /// Whether the heater burns propane. False means diesel.
  ///
  /// `Conditions.heaterBurnsPropane` has always existed and the app has always
  /// hardcoded it true, so a diesel-heater van was shown a propane constraint
  /// built entirely from heating it does not do — and propane binds first in
  /// cold weather, so that was frequently the headline number. Defaults true
  /// because that is what every existing install has been computing.
  final bool heaterBurnsPropane;

  /// The hero figure this install last saw, and when.
  ///
  /// The baseline for the day-over-day line. Nullable because "we have not
  /// shown you a number yet" is a real state and the only honest first
  /// reading — a zero baseline would make the first render claim a change of
  /// the entire autonomy.
  final int? lastHeroHours;
  final DateTime? lastHeroAt;

  /// Say-once markers. Null means "not yet"; the timestamp is kept rather than
  /// a bool because "when" is the only version of this that is useful later,
  /// and it costs the same.
  final DateTime? widgetPromptDismissedAt;

  /// P29 · guards `Event.trialLapsed` against firing on every entitlement
  /// refresh. The event answers "how many trials end without a decision", which
  /// is a per-install count — an install that refreshes twice an hour while
  /// expired would otherwise report a hundred lapses a week.
  final DateTime? trialLapsedReportedAt;

  /// Last-writer-wins clock for sync.
  final DateTime updatedAt;
  final DateTime? syncedAt;
  const VanProfileRow({
    required this.id,
    required this.rigIdx,
    required this.units,
    required this.freshLitres,
    required this.greyLitres,
    required this.greyType,
    required this.batteryAh,
    required this.chemistry,
    required this.solarW,
    required this.bottleKg,
    required this.bottleCount,
    required this.crew,
    required this.hasDog,
    this.latitude,
    this.longitude,
    this.onboardingStep,
    required this.passiveObservation,
    required this.notifyOperational,
    required this.notifyLifecycle,
    required this.notifyPermissionAsked,
    this.trialStartedAt,
    this.analyticsConsent,
    required this.heaterBurnsPropane,
    this.lastHeroHours,
    this.lastHeroAt,
    this.widgetPromptDismissedAt,
    this.trialLapsedReportedAt,
    required this.updatedAt,
    this.syncedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['rig_idx'] = Variable<int>(rigIdx);
    map['units'] = Variable<String>(units);
    map['fresh_litres'] = Variable<int>(freshLitres);
    map['grey_litres'] = Variable<int>(greyLitres);
    {
      map['grey_type'] = Variable<String>(
        $VanProfilesTable.$convertergreyType.toSql(greyType),
      );
    }
    map['battery_ah'] = Variable<int>(batteryAh);
    {
      map['chemistry'] = Variable<String>(
        $VanProfilesTable.$converterchemistry.toSql(chemistry),
      );
    }
    map['solar_w'] = Variable<int>(solarW);
    map['bottle_kg'] = Variable<int>(bottleKg);
    map['bottle_count'] = Variable<int>(bottleCount);
    {
      map['crew'] = Variable<String>(
        $VanProfilesTable.$convertercrew.toSql(crew),
      );
    }
    map['has_dog'] = Variable<bool>(hasDog);
    if (!nullToAbsent || latitude != null) {
      map['latitude'] = Variable<double>(latitude);
    }
    if (!nullToAbsent || longitude != null) {
      map['longitude'] = Variable<double>(longitude);
    }
    if (!nullToAbsent || onboardingStep != null) {
      map['onboarding_step'] = Variable<String>(onboardingStep);
    }
    map['passive_observation'] = Variable<bool>(passiveObservation);
    map['notify_operational'] = Variable<bool>(notifyOperational);
    map['notify_lifecycle'] = Variable<bool>(notifyLifecycle);
    map['notify_permission_asked'] = Variable<bool>(notifyPermissionAsked);
    if (!nullToAbsent || trialStartedAt != null) {
      map['trial_started_at'] = Variable<DateTime>(trialStartedAt);
    }
    if (!nullToAbsent || analyticsConsent != null) {
      map['analytics_consent'] = Variable<String>(analyticsConsent);
    }
    map['heater_burns_propane'] = Variable<bool>(heaterBurnsPropane);
    if (!nullToAbsent || lastHeroHours != null) {
      map['last_hero_hours'] = Variable<int>(lastHeroHours);
    }
    if (!nullToAbsent || lastHeroAt != null) {
      map['last_hero_at'] = Variable<DateTime>(lastHeroAt);
    }
    if (!nullToAbsent || widgetPromptDismissedAt != null) {
      map['widget_prompt_dismissed_at'] = Variable<DateTime>(
        widgetPromptDismissedAt,
      );
    }
    if (!nullToAbsent || trialLapsedReportedAt != null) {
      map['trial_lapsed_reported_at'] = Variable<DateTime>(
        trialLapsedReportedAt,
      );
    }
    map['updated_at'] = Variable<DateTime>(updatedAt);
    if (!nullToAbsent || syncedAt != null) {
      map['synced_at'] = Variable<DateTime>(syncedAt);
    }
    return map;
  }

  VanProfilesCompanion toCompanion(bool nullToAbsent) {
    return VanProfilesCompanion(
      id: Value(id),
      rigIdx: Value(rigIdx),
      units: Value(units),
      freshLitres: Value(freshLitres),
      greyLitres: Value(greyLitres),
      greyType: Value(greyType),
      batteryAh: Value(batteryAh),
      chemistry: Value(chemistry),
      solarW: Value(solarW),
      bottleKg: Value(bottleKg),
      bottleCount: Value(bottleCount),
      crew: Value(crew),
      hasDog: Value(hasDog),
      latitude: latitude == null && nullToAbsent
          ? const Value.absent()
          : Value(latitude),
      longitude: longitude == null && nullToAbsent
          ? const Value.absent()
          : Value(longitude),
      onboardingStep: onboardingStep == null && nullToAbsent
          ? const Value.absent()
          : Value(onboardingStep),
      passiveObservation: Value(passiveObservation),
      notifyOperational: Value(notifyOperational),
      notifyLifecycle: Value(notifyLifecycle),
      notifyPermissionAsked: Value(notifyPermissionAsked),
      trialStartedAt: trialStartedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(trialStartedAt),
      analyticsConsent: analyticsConsent == null && nullToAbsent
          ? const Value.absent()
          : Value(analyticsConsent),
      heaterBurnsPropane: Value(heaterBurnsPropane),
      lastHeroHours: lastHeroHours == null && nullToAbsent
          ? const Value.absent()
          : Value(lastHeroHours),
      lastHeroAt: lastHeroAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastHeroAt),
      widgetPromptDismissedAt: widgetPromptDismissedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(widgetPromptDismissedAt),
      trialLapsedReportedAt: trialLapsedReportedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(trialLapsedReportedAt),
      updatedAt: Value(updatedAt),
      syncedAt: syncedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(syncedAt),
    );
  }

  factory VanProfileRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return VanProfileRow(
      id: serializer.fromJson<int>(json['id']),
      rigIdx: serializer.fromJson<int>(json['rigIdx']),
      units: serializer.fromJson<String>(json['units']),
      freshLitres: serializer.fromJson<int>(json['freshLitres']),
      greyLitres: serializer.fromJson<int>(json['greyLitres']),
      greyType: $VanProfilesTable.$convertergreyType.fromJson(
        serializer.fromJson<String>(json['greyType']),
      ),
      batteryAh: serializer.fromJson<int>(json['batteryAh']),
      chemistry: $VanProfilesTable.$converterchemistry.fromJson(
        serializer.fromJson<String>(json['chemistry']),
      ),
      solarW: serializer.fromJson<int>(json['solarW']),
      bottleKg: serializer.fromJson<int>(json['bottleKg']),
      bottleCount: serializer.fromJson<int>(json['bottleCount']),
      crew: $VanProfilesTable.$convertercrew.fromJson(
        serializer.fromJson<String>(json['crew']),
      ),
      hasDog: serializer.fromJson<bool>(json['hasDog']),
      latitude: serializer.fromJson<double?>(json['latitude']),
      longitude: serializer.fromJson<double?>(json['longitude']),
      onboardingStep: serializer.fromJson<String?>(json['onboardingStep']),
      passiveObservation: serializer.fromJson<bool>(json['passiveObservation']),
      notifyOperational: serializer.fromJson<bool>(json['notifyOperational']),
      notifyLifecycle: serializer.fromJson<bool>(json['notifyLifecycle']),
      notifyPermissionAsked: serializer.fromJson<bool>(
        json['notifyPermissionAsked'],
      ),
      trialStartedAt: serializer.fromJson<DateTime?>(json['trialStartedAt']),
      analyticsConsent: serializer.fromJson<String?>(json['analyticsConsent']),
      heaterBurnsPropane: serializer.fromJson<bool>(json['heaterBurnsPropane']),
      lastHeroHours: serializer.fromJson<int?>(json['lastHeroHours']),
      lastHeroAt: serializer.fromJson<DateTime?>(json['lastHeroAt']),
      widgetPromptDismissedAt: serializer.fromJson<DateTime?>(
        json['widgetPromptDismissedAt'],
      ),
      trialLapsedReportedAt: serializer.fromJson<DateTime?>(
        json['trialLapsedReportedAt'],
      ),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      syncedAt: serializer.fromJson<DateTime?>(json['syncedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'rigIdx': serializer.toJson<int>(rigIdx),
      'units': serializer.toJson<String>(units),
      'freshLitres': serializer.toJson<int>(freshLitres),
      'greyLitres': serializer.toJson<int>(greyLitres),
      'greyType': serializer.toJson<String>(
        $VanProfilesTable.$convertergreyType.toJson(greyType),
      ),
      'batteryAh': serializer.toJson<int>(batteryAh),
      'chemistry': serializer.toJson<String>(
        $VanProfilesTable.$converterchemistry.toJson(chemistry),
      ),
      'solarW': serializer.toJson<int>(solarW),
      'bottleKg': serializer.toJson<int>(bottleKg),
      'bottleCount': serializer.toJson<int>(bottleCount),
      'crew': serializer.toJson<String>(
        $VanProfilesTable.$convertercrew.toJson(crew),
      ),
      'hasDog': serializer.toJson<bool>(hasDog),
      'latitude': serializer.toJson<double?>(latitude),
      'longitude': serializer.toJson<double?>(longitude),
      'onboardingStep': serializer.toJson<String?>(onboardingStep),
      'passiveObservation': serializer.toJson<bool>(passiveObservation),
      'notifyOperational': serializer.toJson<bool>(notifyOperational),
      'notifyLifecycle': serializer.toJson<bool>(notifyLifecycle),
      'notifyPermissionAsked': serializer.toJson<bool>(notifyPermissionAsked),
      'trialStartedAt': serializer.toJson<DateTime?>(trialStartedAt),
      'analyticsConsent': serializer.toJson<String?>(analyticsConsent),
      'heaterBurnsPropane': serializer.toJson<bool>(heaterBurnsPropane),
      'lastHeroHours': serializer.toJson<int?>(lastHeroHours),
      'lastHeroAt': serializer.toJson<DateTime?>(lastHeroAt),
      'widgetPromptDismissedAt': serializer.toJson<DateTime?>(
        widgetPromptDismissedAt,
      ),
      'trialLapsedReportedAt': serializer.toJson<DateTime?>(
        trialLapsedReportedAt,
      ),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'syncedAt': serializer.toJson<DateTime?>(syncedAt),
    };
  }

  VanProfileRow copyWith({
    int? id,
    int? rigIdx,
    String? units,
    int? freshLitres,
    int? greyLitres,
    GreyKind? greyType,
    int? batteryAh,
    Chemistry? chemistry,
    int? solarW,
    int? bottleKg,
    int? bottleCount,
    CrewKind? crew,
    bool? hasDog,
    Value<double?> latitude = const Value.absent(),
    Value<double?> longitude = const Value.absent(),
    Value<String?> onboardingStep = const Value.absent(),
    bool? passiveObservation,
    bool? notifyOperational,
    bool? notifyLifecycle,
    bool? notifyPermissionAsked,
    Value<DateTime?> trialStartedAt = const Value.absent(),
    Value<String?> analyticsConsent = const Value.absent(),
    bool? heaterBurnsPropane,
    Value<int?> lastHeroHours = const Value.absent(),
    Value<DateTime?> lastHeroAt = const Value.absent(),
    Value<DateTime?> widgetPromptDismissedAt = const Value.absent(),
    Value<DateTime?> trialLapsedReportedAt = const Value.absent(),
    DateTime? updatedAt,
    Value<DateTime?> syncedAt = const Value.absent(),
  }) => VanProfileRow(
    id: id ?? this.id,
    rigIdx: rigIdx ?? this.rigIdx,
    units: units ?? this.units,
    freshLitres: freshLitres ?? this.freshLitres,
    greyLitres: greyLitres ?? this.greyLitres,
    greyType: greyType ?? this.greyType,
    batteryAh: batteryAh ?? this.batteryAh,
    chemistry: chemistry ?? this.chemistry,
    solarW: solarW ?? this.solarW,
    bottleKg: bottleKg ?? this.bottleKg,
    bottleCount: bottleCount ?? this.bottleCount,
    crew: crew ?? this.crew,
    hasDog: hasDog ?? this.hasDog,
    latitude: latitude.present ? latitude.value : this.latitude,
    longitude: longitude.present ? longitude.value : this.longitude,
    onboardingStep: onboardingStep.present
        ? onboardingStep.value
        : this.onboardingStep,
    passiveObservation: passiveObservation ?? this.passiveObservation,
    notifyOperational: notifyOperational ?? this.notifyOperational,
    notifyLifecycle: notifyLifecycle ?? this.notifyLifecycle,
    notifyPermissionAsked: notifyPermissionAsked ?? this.notifyPermissionAsked,
    trialStartedAt: trialStartedAt.present
        ? trialStartedAt.value
        : this.trialStartedAt,
    analyticsConsent: analyticsConsent.present
        ? analyticsConsent.value
        : this.analyticsConsent,
    heaterBurnsPropane: heaterBurnsPropane ?? this.heaterBurnsPropane,
    lastHeroHours: lastHeroHours.present
        ? lastHeroHours.value
        : this.lastHeroHours,
    lastHeroAt: lastHeroAt.present ? lastHeroAt.value : this.lastHeroAt,
    widgetPromptDismissedAt: widgetPromptDismissedAt.present
        ? widgetPromptDismissedAt.value
        : this.widgetPromptDismissedAt,
    trialLapsedReportedAt: trialLapsedReportedAt.present
        ? trialLapsedReportedAt.value
        : this.trialLapsedReportedAt,
    updatedAt: updatedAt ?? this.updatedAt,
    syncedAt: syncedAt.present ? syncedAt.value : this.syncedAt,
  );
  VanProfileRow copyWithCompanion(VanProfilesCompanion data) {
    return VanProfileRow(
      id: data.id.present ? data.id.value : this.id,
      rigIdx: data.rigIdx.present ? data.rigIdx.value : this.rigIdx,
      units: data.units.present ? data.units.value : this.units,
      freshLitres: data.freshLitres.present
          ? data.freshLitres.value
          : this.freshLitres,
      greyLitres: data.greyLitres.present
          ? data.greyLitres.value
          : this.greyLitres,
      greyType: data.greyType.present ? data.greyType.value : this.greyType,
      batteryAh: data.batteryAh.present ? data.batteryAh.value : this.batteryAh,
      chemistry: data.chemistry.present ? data.chemistry.value : this.chemistry,
      solarW: data.solarW.present ? data.solarW.value : this.solarW,
      bottleKg: data.bottleKg.present ? data.bottleKg.value : this.bottleKg,
      bottleCount: data.bottleCount.present
          ? data.bottleCount.value
          : this.bottleCount,
      crew: data.crew.present ? data.crew.value : this.crew,
      hasDog: data.hasDog.present ? data.hasDog.value : this.hasDog,
      latitude: data.latitude.present ? data.latitude.value : this.latitude,
      longitude: data.longitude.present ? data.longitude.value : this.longitude,
      onboardingStep: data.onboardingStep.present
          ? data.onboardingStep.value
          : this.onboardingStep,
      passiveObservation: data.passiveObservation.present
          ? data.passiveObservation.value
          : this.passiveObservation,
      notifyOperational: data.notifyOperational.present
          ? data.notifyOperational.value
          : this.notifyOperational,
      notifyLifecycle: data.notifyLifecycle.present
          ? data.notifyLifecycle.value
          : this.notifyLifecycle,
      notifyPermissionAsked: data.notifyPermissionAsked.present
          ? data.notifyPermissionAsked.value
          : this.notifyPermissionAsked,
      trialStartedAt: data.trialStartedAt.present
          ? data.trialStartedAt.value
          : this.trialStartedAt,
      analyticsConsent: data.analyticsConsent.present
          ? data.analyticsConsent.value
          : this.analyticsConsent,
      heaterBurnsPropane: data.heaterBurnsPropane.present
          ? data.heaterBurnsPropane.value
          : this.heaterBurnsPropane,
      lastHeroHours: data.lastHeroHours.present
          ? data.lastHeroHours.value
          : this.lastHeroHours,
      lastHeroAt: data.lastHeroAt.present
          ? data.lastHeroAt.value
          : this.lastHeroAt,
      widgetPromptDismissedAt: data.widgetPromptDismissedAt.present
          ? data.widgetPromptDismissedAt.value
          : this.widgetPromptDismissedAt,
      trialLapsedReportedAt: data.trialLapsedReportedAt.present
          ? data.trialLapsedReportedAt.value
          : this.trialLapsedReportedAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      syncedAt: data.syncedAt.present ? data.syncedAt.value : this.syncedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('VanProfileRow(')
          ..write('id: $id, ')
          ..write('rigIdx: $rigIdx, ')
          ..write('units: $units, ')
          ..write('freshLitres: $freshLitres, ')
          ..write('greyLitres: $greyLitres, ')
          ..write('greyType: $greyType, ')
          ..write('batteryAh: $batteryAh, ')
          ..write('chemistry: $chemistry, ')
          ..write('solarW: $solarW, ')
          ..write('bottleKg: $bottleKg, ')
          ..write('bottleCount: $bottleCount, ')
          ..write('crew: $crew, ')
          ..write('hasDog: $hasDog, ')
          ..write('latitude: $latitude, ')
          ..write('longitude: $longitude, ')
          ..write('onboardingStep: $onboardingStep, ')
          ..write('passiveObservation: $passiveObservation, ')
          ..write('notifyOperational: $notifyOperational, ')
          ..write('notifyLifecycle: $notifyLifecycle, ')
          ..write('notifyPermissionAsked: $notifyPermissionAsked, ')
          ..write('trialStartedAt: $trialStartedAt, ')
          ..write('analyticsConsent: $analyticsConsent, ')
          ..write('heaterBurnsPropane: $heaterBurnsPropane, ')
          ..write('lastHeroHours: $lastHeroHours, ')
          ..write('lastHeroAt: $lastHeroAt, ')
          ..write('widgetPromptDismissedAt: $widgetPromptDismissedAt, ')
          ..write('trialLapsedReportedAt: $trialLapsedReportedAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('syncedAt: $syncedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    rigIdx,
    units,
    freshLitres,
    greyLitres,
    greyType,
    batteryAh,
    chemistry,
    solarW,
    bottleKg,
    bottleCount,
    crew,
    hasDog,
    latitude,
    longitude,
    onboardingStep,
    passiveObservation,
    notifyOperational,
    notifyLifecycle,
    notifyPermissionAsked,
    trialStartedAt,
    analyticsConsent,
    heaterBurnsPropane,
    lastHeroHours,
    lastHeroAt,
    widgetPromptDismissedAt,
    trialLapsedReportedAt,
    updatedAt,
    syncedAt,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is VanProfileRow &&
          other.id == this.id &&
          other.rigIdx == this.rigIdx &&
          other.units == this.units &&
          other.freshLitres == this.freshLitres &&
          other.greyLitres == this.greyLitres &&
          other.greyType == this.greyType &&
          other.batteryAh == this.batteryAh &&
          other.chemistry == this.chemistry &&
          other.solarW == this.solarW &&
          other.bottleKg == this.bottleKg &&
          other.bottleCount == this.bottleCount &&
          other.crew == this.crew &&
          other.hasDog == this.hasDog &&
          other.latitude == this.latitude &&
          other.longitude == this.longitude &&
          other.onboardingStep == this.onboardingStep &&
          other.passiveObservation == this.passiveObservation &&
          other.notifyOperational == this.notifyOperational &&
          other.notifyLifecycle == this.notifyLifecycle &&
          other.notifyPermissionAsked == this.notifyPermissionAsked &&
          other.trialStartedAt == this.trialStartedAt &&
          other.analyticsConsent == this.analyticsConsent &&
          other.heaterBurnsPropane == this.heaterBurnsPropane &&
          other.lastHeroHours == this.lastHeroHours &&
          other.lastHeroAt == this.lastHeroAt &&
          other.widgetPromptDismissedAt == this.widgetPromptDismissedAt &&
          other.trialLapsedReportedAt == this.trialLapsedReportedAt &&
          other.updatedAt == this.updatedAt &&
          other.syncedAt == this.syncedAt);
}

class VanProfilesCompanion extends UpdateCompanion<VanProfileRow> {
  final Value<int> id;
  final Value<int> rigIdx;
  final Value<String> units;
  final Value<int> freshLitres;
  final Value<int> greyLitres;
  final Value<GreyKind> greyType;
  final Value<int> batteryAh;
  final Value<Chemistry> chemistry;
  final Value<int> solarW;
  final Value<int> bottleKg;
  final Value<int> bottleCount;
  final Value<CrewKind> crew;
  final Value<bool> hasDog;
  final Value<double?> latitude;
  final Value<double?> longitude;
  final Value<String?> onboardingStep;
  final Value<bool> passiveObservation;
  final Value<bool> notifyOperational;
  final Value<bool> notifyLifecycle;
  final Value<bool> notifyPermissionAsked;
  final Value<DateTime?> trialStartedAt;
  final Value<String?> analyticsConsent;
  final Value<bool> heaterBurnsPropane;
  final Value<int?> lastHeroHours;
  final Value<DateTime?> lastHeroAt;
  final Value<DateTime?> widgetPromptDismissedAt;
  final Value<DateTime?> trialLapsedReportedAt;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> syncedAt;
  const VanProfilesCompanion({
    this.id = const Value.absent(),
    this.rigIdx = const Value.absent(),
    this.units = const Value.absent(),
    this.freshLitres = const Value.absent(),
    this.greyLitres = const Value.absent(),
    this.greyType = const Value.absent(),
    this.batteryAh = const Value.absent(),
    this.chemistry = const Value.absent(),
    this.solarW = const Value.absent(),
    this.bottleKg = const Value.absent(),
    this.bottleCount = const Value.absent(),
    this.crew = const Value.absent(),
    this.hasDog = const Value.absent(),
    this.latitude = const Value.absent(),
    this.longitude = const Value.absent(),
    this.onboardingStep = const Value.absent(),
    this.passiveObservation = const Value.absent(),
    this.notifyOperational = const Value.absent(),
    this.notifyLifecycle = const Value.absent(),
    this.notifyPermissionAsked = const Value.absent(),
    this.trialStartedAt = const Value.absent(),
    this.analyticsConsent = const Value.absent(),
    this.heaterBurnsPropane = const Value.absent(),
    this.lastHeroHours = const Value.absent(),
    this.lastHeroAt = const Value.absent(),
    this.widgetPromptDismissedAt = const Value.absent(),
    this.trialLapsedReportedAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.syncedAt = const Value.absent(),
  });
  VanProfilesCompanion.insert({
    this.id = const Value.absent(),
    this.rigIdx = const Value.absent(),
    this.units = const Value.absent(),
    required int freshLitres,
    required int greyLitres,
    required GreyKind greyType,
    required int batteryAh,
    required Chemistry chemistry,
    required int solarW,
    required int bottleKg,
    required int bottleCount,
    required CrewKind crew,
    this.hasDog = const Value.absent(),
    this.latitude = const Value.absent(),
    this.longitude = const Value.absent(),
    this.onboardingStep = const Value.absent(),
    this.passiveObservation = const Value.absent(),
    this.notifyOperational = const Value.absent(),
    this.notifyLifecycle = const Value.absent(),
    this.notifyPermissionAsked = const Value.absent(),
    this.trialStartedAt = const Value.absent(),
    this.analyticsConsent = const Value.absent(),
    this.heaterBurnsPropane = const Value.absent(),
    this.lastHeroHours = const Value.absent(),
    this.lastHeroAt = const Value.absent(),
    this.widgetPromptDismissedAt = const Value.absent(),
    this.trialLapsedReportedAt = const Value.absent(),
    required DateTime updatedAt,
    this.syncedAt = const Value.absent(),
  }) : freshLitres = Value(freshLitres),
       greyLitres = Value(greyLitres),
       greyType = Value(greyType),
       batteryAh = Value(batteryAh),
       chemistry = Value(chemistry),
       solarW = Value(solarW),
       bottleKg = Value(bottleKg),
       bottleCount = Value(bottleCount),
       crew = Value(crew),
       updatedAt = Value(updatedAt);
  static Insertable<VanProfileRow> custom({
    Expression<int>? id,
    Expression<int>? rigIdx,
    Expression<String>? units,
    Expression<int>? freshLitres,
    Expression<int>? greyLitres,
    Expression<String>? greyType,
    Expression<int>? batteryAh,
    Expression<String>? chemistry,
    Expression<int>? solarW,
    Expression<int>? bottleKg,
    Expression<int>? bottleCount,
    Expression<String>? crew,
    Expression<bool>? hasDog,
    Expression<double>? latitude,
    Expression<double>? longitude,
    Expression<String>? onboardingStep,
    Expression<bool>? passiveObservation,
    Expression<bool>? notifyOperational,
    Expression<bool>? notifyLifecycle,
    Expression<bool>? notifyPermissionAsked,
    Expression<DateTime>? trialStartedAt,
    Expression<String>? analyticsConsent,
    Expression<bool>? heaterBurnsPropane,
    Expression<int>? lastHeroHours,
    Expression<DateTime>? lastHeroAt,
    Expression<DateTime>? widgetPromptDismissedAt,
    Expression<DateTime>? trialLapsedReportedAt,
    Expression<DateTime>? updatedAt,
    Expression<DateTime>? syncedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (rigIdx != null) 'rig_idx': rigIdx,
      if (units != null) 'units': units,
      if (freshLitres != null) 'fresh_litres': freshLitres,
      if (greyLitres != null) 'grey_litres': greyLitres,
      if (greyType != null) 'grey_type': greyType,
      if (batteryAh != null) 'battery_ah': batteryAh,
      if (chemistry != null) 'chemistry': chemistry,
      if (solarW != null) 'solar_w': solarW,
      if (bottleKg != null) 'bottle_kg': bottleKg,
      if (bottleCount != null) 'bottle_count': bottleCount,
      if (crew != null) 'crew': crew,
      if (hasDog != null) 'has_dog': hasDog,
      if (latitude != null) 'latitude': latitude,
      if (longitude != null) 'longitude': longitude,
      if (onboardingStep != null) 'onboarding_step': onboardingStep,
      if (passiveObservation != null) 'passive_observation': passiveObservation,
      if (notifyOperational != null) 'notify_operational': notifyOperational,
      if (notifyLifecycle != null) 'notify_lifecycle': notifyLifecycle,
      if (notifyPermissionAsked != null)
        'notify_permission_asked': notifyPermissionAsked,
      if (trialStartedAt != null) 'trial_started_at': trialStartedAt,
      if (analyticsConsent != null) 'analytics_consent': analyticsConsent,
      if (heaterBurnsPropane != null)
        'heater_burns_propane': heaterBurnsPropane,
      if (lastHeroHours != null) 'last_hero_hours': lastHeroHours,
      if (lastHeroAt != null) 'last_hero_at': lastHeroAt,
      if (widgetPromptDismissedAt != null)
        'widget_prompt_dismissed_at': widgetPromptDismissedAt,
      if (trialLapsedReportedAt != null)
        'trial_lapsed_reported_at': trialLapsedReportedAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (syncedAt != null) 'synced_at': syncedAt,
    });
  }

  VanProfilesCompanion copyWith({
    Value<int>? id,
    Value<int>? rigIdx,
    Value<String>? units,
    Value<int>? freshLitres,
    Value<int>? greyLitres,
    Value<GreyKind>? greyType,
    Value<int>? batteryAh,
    Value<Chemistry>? chemistry,
    Value<int>? solarW,
    Value<int>? bottleKg,
    Value<int>? bottleCount,
    Value<CrewKind>? crew,
    Value<bool>? hasDog,
    Value<double?>? latitude,
    Value<double?>? longitude,
    Value<String?>? onboardingStep,
    Value<bool>? passiveObservation,
    Value<bool>? notifyOperational,
    Value<bool>? notifyLifecycle,
    Value<bool>? notifyPermissionAsked,
    Value<DateTime?>? trialStartedAt,
    Value<String?>? analyticsConsent,
    Value<bool>? heaterBurnsPropane,
    Value<int?>? lastHeroHours,
    Value<DateTime?>? lastHeroAt,
    Value<DateTime?>? widgetPromptDismissedAt,
    Value<DateTime?>? trialLapsedReportedAt,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? syncedAt,
  }) {
    return VanProfilesCompanion(
      id: id ?? this.id,
      rigIdx: rigIdx ?? this.rigIdx,
      units: units ?? this.units,
      freshLitres: freshLitres ?? this.freshLitres,
      greyLitres: greyLitres ?? this.greyLitres,
      greyType: greyType ?? this.greyType,
      batteryAh: batteryAh ?? this.batteryAh,
      chemistry: chemistry ?? this.chemistry,
      solarW: solarW ?? this.solarW,
      bottleKg: bottleKg ?? this.bottleKg,
      bottleCount: bottleCount ?? this.bottleCount,
      crew: crew ?? this.crew,
      hasDog: hasDog ?? this.hasDog,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      onboardingStep: onboardingStep ?? this.onboardingStep,
      passiveObservation: passiveObservation ?? this.passiveObservation,
      notifyOperational: notifyOperational ?? this.notifyOperational,
      notifyLifecycle: notifyLifecycle ?? this.notifyLifecycle,
      notifyPermissionAsked:
          notifyPermissionAsked ?? this.notifyPermissionAsked,
      trialStartedAt: trialStartedAt ?? this.trialStartedAt,
      analyticsConsent: analyticsConsent ?? this.analyticsConsent,
      heaterBurnsPropane: heaterBurnsPropane ?? this.heaterBurnsPropane,
      lastHeroHours: lastHeroHours ?? this.lastHeroHours,
      lastHeroAt: lastHeroAt ?? this.lastHeroAt,
      widgetPromptDismissedAt:
          widgetPromptDismissedAt ?? this.widgetPromptDismissedAt,
      trialLapsedReportedAt:
          trialLapsedReportedAt ?? this.trialLapsedReportedAt,
      updatedAt: updatedAt ?? this.updatedAt,
      syncedAt: syncedAt ?? this.syncedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (rigIdx.present) {
      map['rig_idx'] = Variable<int>(rigIdx.value);
    }
    if (units.present) {
      map['units'] = Variable<String>(units.value);
    }
    if (freshLitres.present) {
      map['fresh_litres'] = Variable<int>(freshLitres.value);
    }
    if (greyLitres.present) {
      map['grey_litres'] = Variable<int>(greyLitres.value);
    }
    if (greyType.present) {
      map['grey_type'] = Variable<String>(
        $VanProfilesTable.$convertergreyType.toSql(greyType.value),
      );
    }
    if (batteryAh.present) {
      map['battery_ah'] = Variable<int>(batteryAh.value);
    }
    if (chemistry.present) {
      map['chemistry'] = Variable<String>(
        $VanProfilesTable.$converterchemistry.toSql(chemistry.value),
      );
    }
    if (solarW.present) {
      map['solar_w'] = Variable<int>(solarW.value);
    }
    if (bottleKg.present) {
      map['bottle_kg'] = Variable<int>(bottleKg.value);
    }
    if (bottleCount.present) {
      map['bottle_count'] = Variable<int>(bottleCount.value);
    }
    if (crew.present) {
      map['crew'] = Variable<String>(
        $VanProfilesTable.$convertercrew.toSql(crew.value),
      );
    }
    if (hasDog.present) {
      map['has_dog'] = Variable<bool>(hasDog.value);
    }
    if (latitude.present) {
      map['latitude'] = Variable<double>(latitude.value);
    }
    if (longitude.present) {
      map['longitude'] = Variable<double>(longitude.value);
    }
    if (onboardingStep.present) {
      map['onboarding_step'] = Variable<String>(onboardingStep.value);
    }
    if (passiveObservation.present) {
      map['passive_observation'] = Variable<bool>(passiveObservation.value);
    }
    if (notifyOperational.present) {
      map['notify_operational'] = Variable<bool>(notifyOperational.value);
    }
    if (notifyLifecycle.present) {
      map['notify_lifecycle'] = Variable<bool>(notifyLifecycle.value);
    }
    if (notifyPermissionAsked.present) {
      map['notify_permission_asked'] = Variable<bool>(
        notifyPermissionAsked.value,
      );
    }
    if (trialStartedAt.present) {
      map['trial_started_at'] = Variable<DateTime>(trialStartedAt.value);
    }
    if (analyticsConsent.present) {
      map['analytics_consent'] = Variable<String>(analyticsConsent.value);
    }
    if (heaterBurnsPropane.present) {
      map['heater_burns_propane'] = Variable<bool>(heaterBurnsPropane.value);
    }
    if (lastHeroHours.present) {
      map['last_hero_hours'] = Variable<int>(lastHeroHours.value);
    }
    if (lastHeroAt.present) {
      map['last_hero_at'] = Variable<DateTime>(lastHeroAt.value);
    }
    if (widgetPromptDismissedAt.present) {
      map['widget_prompt_dismissed_at'] = Variable<DateTime>(
        widgetPromptDismissedAt.value,
      );
    }
    if (trialLapsedReportedAt.present) {
      map['trial_lapsed_reported_at'] = Variable<DateTime>(
        trialLapsedReportedAt.value,
      );
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (syncedAt.present) {
      map['synced_at'] = Variable<DateTime>(syncedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('VanProfilesCompanion(')
          ..write('id: $id, ')
          ..write('rigIdx: $rigIdx, ')
          ..write('units: $units, ')
          ..write('freshLitres: $freshLitres, ')
          ..write('greyLitres: $greyLitres, ')
          ..write('greyType: $greyType, ')
          ..write('batteryAh: $batteryAh, ')
          ..write('chemistry: $chemistry, ')
          ..write('solarW: $solarW, ')
          ..write('bottleKg: $bottleKg, ')
          ..write('bottleCount: $bottleCount, ')
          ..write('crew: $crew, ')
          ..write('hasDog: $hasDog, ')
          ..write('latitude: $latitude, ')
          ..write('longitude: $longitude, ')
          ..write('onboardingStep: $onboardingStep, ')
          ..write('passiveObservation: $passiveObservation, ')
          ..write('notifyOperational: $notifyOperational, ')
          ..write('notifyLifecycle: $notifyLifecycle, ')
          ..write('notifyPermissionAsked: $notifyPermissionAsked, ')
          ..write('trialStartedAt: $trialStartedAt, ')
          ..write('analyticsConsent: $analyticsConsent, ')
          ..write('heaterBurnsPropane: $heaterBurnsPropane, ')
          ..write('lastHeroHours: $lastHeroHours, ')
          ..write('lastHeroAt: $lastHeroAt, ')
          ..write('widgetPromptDismissedAt: $widgetPromptDismissedAt, ')
          ..write('trialLapsedReportedAt: $trialLapsedReportedAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('syncedAt: $syncedAt')
          ..write(')'))
        .toString();
  }
}

class $LogEntriesTable extends LogEntries
    with TableInfo<$LogEntriesTable, LogEntryRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LogEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    clientDefault: newId,
  );
  @override
  late final GeneratedColumnWithTypeConverter<LogType, String> type =
      GeneratedColumn<String>(
        'type',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<LogType>($LogEntriesTable.$convertertype);
  @override
  late final GeneratedColumnWithTypeConverter<ResourceKind, String> resource =
      GeneratedColumn<String>(
        'resource',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<ResourceKind>($LogEntriesTable.$converterresource);
  static const VerificationMeta _amountMeta = const VerificationMeta('amount');
  @override
  late final GeneratedColumn<double> amount = GeneratedColumn<double>(
    'amount',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isAbsoluteMeta = const VerificationMeta(
    'isAbsolute',
  );
  @override
  late final GeneratedColumn<bool> isAbsolute = GeneratedColumn<bool>(
    'is_absolute',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_absolute" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _occurredAtMeta = const VerificationMeta(
    'occurredAt',
  );
  @override
  late final GeneratedColumn<DateTime> occurredAt = GeneratedColumn<DateTime>(
    'occurred_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _latMeta = const VerificationMeta('lat');
  @override
  late final GeneratedColumn<double> lat = GeneratedColumn<double>(
    'lat',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lonMeta = const VerificationMeta('lon');
  @override
  late final GeneratedColumn<double> lon = GeneratedColumn<double>(
    'lon',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<LogSource, String> source =
      GeneratedColumn<String>(
        'source',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<LogSource>($LogEntriesTable.$convertersource);
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _syncedAtMeta = const VerificationMeta(
    'syncedAt',
  );
  @override
  late final GeneratedColumn<DateTime> syncedAt = GeneratedColumn<DateTime>(
    'synced_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    type,
    resource,
    amount,
    isAbsolute,
    occurredAt,
    lat,
    lon,
    source,
    createdAt,
    syncedAt,
    deletedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'log_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<LogEntryRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('amount')) {
      context.handle(
        _amountMeta,
        amount.isAcceptableOrUnknown(data['amount']!, _amountMeta),
      );
    } else if (isInserting) {
      context.missing(_amountMeta);
    }
    if (data.containsKey('is_absolute')) {
      context.handle(
        _isAbsoluteMeta,
        isAbsolute.isAcceptableOrUnknown(data['is_absolute']!, _isAbsoluteMeta),
      );
    }
    if (data.containsKey('occurred_at')) {
      context.handle(
        _occurredAtMeta,
        occurredAt.isAcceptableOrUnknown(data['occurred_at']!, _occurredAtMeta),
      );
    } else if (isInserting) {
      context.missing(_occurredAtMeta);
    }
    if (data.containsKey('lat')) {
      context.handle(
        _latMeta,
        lat.isAcceptableOrUnknown(data['lat']!, _latMeta),
      );
    }
    if (data.containsKey('lon')) {
      context.handle(
        _lonMeta,
        lon.isAcceptableOrUnknown(data['lon']!, _lonMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('synced_at')) {
      context.handle(
        _syncedAtMeta,
        syncedAt.isAcceptableOrUnknown(data['synced_at']!, _syncedAtMeta),
      );
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LogEntryRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LogEntryRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      type: $LogEntriesTable.$convertertype.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}type'],
        )!,
      ),
      resource: $LogEntriesTable.$converterresource.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}resource'],
        )!,
      ),
      amount: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}amount'],
      )!,
      isAbsolute: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_absolute'],
      )!,
      occurredAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}occurred_at'],
      )!,
      lat: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}lat'],
      ),
      lon: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}lon'],
      ),
      source: $LogEntriesTable.$convertersource.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}source'],
        )!,
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      syncedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}synced_at'],
      ),
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}deleted_at'],
      ),
    );
  }

  @override
  $LogEntriesTable createAlias(String alias) {
    return $LogEntriesTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<LogType, String, String> $convertertype =
      const EnumNameConverter<LogType>(LogType.values);
  static JsonTypeConverter2<ResourceKind, String, String> $converterresource =
      const EnumNameConverter<ResourceKind>(ResourceKind.values);
  static JsonTypeConverter2<LogSource, String, String> $convertersource =
      const EnumNameConverter<LogSource>(LogSource.values);
}

class LogEntryRow extends DataClass implements Insertable<LogEntryRow> {
  final String id;
  final LogType type;
  final ResourceKind resource;

  /// "Delta or absolute" as one non-null magnitude plus one bit, rather than
  /// two nullable numbers that can both be set or both be null.
  ///
  /// `isAbsolute == false` → signed delta (fill positive, dump negative).
  /// `isAbsolute == true`  → measured level, always >= 0.
  final double amount;
  final bool isAbsolute;
  final DateTime occurredAt;

  /// Nullable pair — a reading with latitude but no longitude is impossible in
  /// practice and not worth a constraint.
  final double? lat;
  final double? lon;
  final LogSource source;
  final DateTime createdAt;
  final DateTime? syncedAt;
  final DateTime? deletedAt;
  const LogEntryRow({
    required this.id,
    required this.type,
    required this.resource,
    required this.amount,
    required this.isAbsolute,
    required this.occurredAt,
    this.lat,
    this.lon,
    required this.source,
    required this.createdAt,
    this.syncedAt,
    this.deletedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    {
      map['type'] = Variable<String>(
        $LogEntriesTable.$convertertype.toSql(type),
      );
    }
    {
      map['resource'] = Variable<String>(
        $LogEntriesTable.$converterresource.toSql(resource),
      );
    }
    map['amount'] = Variable<double>(amount);
    map['is_absolute'] = Variable<bool>(isAbsolute);
    map['occurred_at'] = Variable<DateTime>(occurredAt);
    if (!nullToAbsent || lat != null) {
      map['lat'] = Variable<double>(lat);
    }
    if (!nullToAbsent || lon != null) {
      map['lon'] = Variable<double>(lon);
    }
    {
      map['source'] = Variable<String>(
        $LogEntriesTable.$convertersource.toSql(source),
      );
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    if (!nullToAbsent || syncedAt != null) {
      map['synced_at'] = Variable<DateTime>(syncedAt);
    }
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    return map;
  }

  LogEntriesCompanion toCompanion(bool nullToAbsent) {
    return LogEntriesCompanion(
      id: Value(id),
      type: Value(type),
      resource: Value(resource),
      amount: Value(amount),
      isAbsolute: Value(isAbsolute),
      occurredAt: Value(occurredAt),
      lat: lat == null && nullToAbsent ? const Value.absent() : Value(lat),
      lon: lon == null && nullToAbsent ? const Value.absent() : Value(lon),
      source: Value(source),
      createdAt: Value(createdAt),
      syncedAt: syncedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(syncedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
    );
  }

  factory LogEntryRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LogEntryRow(
      id: serializer.fromJson<String>(json['id']),
      type: $LogEntriesTable.$convertertype.fromJson(
        serializer.fromJson<String>(json['type']),
      ),
      resource: $LogEntriesTable.$converterresource.fromJson(
        serializer.fromJson<String>(json['resource']),
      ),
      amount: serializer.fromJson<double>(json['amount']),
      isAbsolute: serializer.fromJson<bool>(json['isAbsolute']),
      occurredAt: serializer.fromJson<DateTime>(json['occurredAt']),
      lat: serializer.fromJson<double?>(json['lat']),
      lon: serializer.fromJson<double?>(json['lon']),
      source: $LogEntriesTable.$convertersource.fromJson(
        serializer.fromJson<String>(json['source']),
      ),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      syncedAt: serializer.fromJson<DateTime?>(json['syncedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'type': serializer.toJson<String>(
        $LogEntriesTable.$convertertype.toJson(type),
      ),
      'resource': serializer.toJson<String>(
        $LogEntriesTable.$converterresource.toJson(resource),
      ),
      'amount': serializer.toJson<double>(amount),
      'isAbsolute': serializer.toJson<bool>(isAbsolute),
      'occurredAt': serializer.toJson<DateTime>(occurredAt),
      'lat': serializer.toJson<double?>(lat),
      'lon': serializer.toJson<double?>(lon),
      'source': serializer.toJson<String>(
        $LogEntriesTable.$convertersource.toJson(source),
      ),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'syncedAt': serializer.toJson<DateTime?>(syncedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
    };
  }

  LogEntryRow copyWith({
    String? id,
    LogType? type,
    ResourceKind? resource,
    double? amount,
    bool? isAbsolute,
    DateTime? occurredAt,
    Value<double?> lat = const Value.absent(),
    Value<double?> lon = const Value.absent(),
    LogSource? source,
    DateTime? createdAt,
    Value<DateTime?> syncedAt = const Value.absent(),
    Value<DateTime?> deletedAt = const Value.absent(),
  }) => LogEntryRow(
    id: id ?? this.id,
    type: type ?? this.type,
    resource: resource ?? this.resource,
    amount: amount ?? this.amount,
    isAbsolute: isAbsolute ?? this.isAbsolute,
    occurredAt: occurredAt ?? this.occurredAt,
    lat: lat.present ? lat.value : this.lat,
    lon: lon.present ? lon.value : this.lon,
    source: source ?? this.source,
    createdAt: createdAt ?? this.createdAt,
    syncedAt: syncedAt.present ? syncedAt.value : this.syncedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
  );
  LogEntryRow copyWithCompanion(LogEntriesCompanion data) {
    return LogEntryRow(
      id: data.id.present ? data.id.value : this.id,
      type: data.type.present ? data.type.value : this.type,
      resource: data.resource.present ? data.resource.value : this.resource,
      amount: data.amount.present ? data.amount.value : this.amount,
      isAbsolute: data.isAbsolute.present
          ? data.isAbsolute.value
          : this.isAbsolute,
      occurredAt: data.occurredAt.present
          ? data.occurredAt.value
          : this.occurredAt,
      lat: data.lat.present ? data.lat.value : this.lat,
      lon: data.lon.present ? data.lon.value : this.lon,
      source: data.source.present ? data.source.value : this.source,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      syncedAt: data.syncedAt.present ? data.syncedAt.value : this.syncedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LogEntryRow(')
          ..write('id: $id, ')
          ..write('type: $type, ')
          ..write('resource: $resource, ')
          ..write('amount: $amount, ')
          ..write('isAbsolute: $isAbsolute, ')
          ..write('occurredAt: $occurredAt, ')
          ..write('lat: $lat, ')
          ..write('lon: $lon, ')
          ..write('source: $source, ')
          ..write('createdAt: $createdAt, ')
          ..write('syncedAt: $syncedAt, ')
          ..write('deletedAt: $deletedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    type,
    resource,
    amount,
    isAbsolute,
    occurredAt,
    lat,
    lon,
    source,
    createdAt,
    syncedAt,
    deletedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LogEntryRow &&
          other.id == this.id &&
          other.type == this.type &&
          other.resource == this.resource &&
          other.amount == this.amount &&
          other.isAbsolute == this.isAbsolute &&
          other.occurredAt == this.occurredAt &&
          other.lat == this.lat &&
          other.lon == this.lon &&
          other.source == this.source &&
          other.createdAt == this.createdAt &&
          other.syncedAt == this.syncedAt &&
          other.deletedAt == this.deletedAt);
}

class LogEntriesCompanion extends UpdateCompanion<LogEntryRow> {
  final Value<String> id;
  final Value<LogType> type;
  final Value<ResourceKind> resource;
  final Value<double> amount;
  final Value<bool> isAbsolute;
  final Value<DateTime> occurredAt;
  final Value<double?> lat;
  final Value<double?> lon;
  final Value<LogSource> source;
  final Value<DateTime> createdAt;
  final Value<DateTime?> syncedAt;
  final Value<DateTime?> deletedAt;
  final Value<int> rowid;
  const LogEntriesCompanion({
    this.id = const Value.absent(),
    this.type = const Value.absent(),
    this.resource = const Value.absent(),
    this.amount = const Value.absent(),
    this.isAbsolute = const Value.absent(),
    this.occurredAt = const Value.absent(),
    this.lat = const Value.absent(),
    this.lon = const Value.absent(),
    this.source = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.syncedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LogEntriesCompanion.insert({
    this.id = const Value.absent(),
    required LogType type,
    required ResourceKind resource,
    required double amount,
    this.isAbsolute = const Value.absent(),
    required DateTime occurredAt,
    this.lat = const Value.absent(),
    this.lon = const Value.absent(),
    required LogSource source,
    required DateTime createdAt,
    this.syncedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : type = Value(type),
       resource = Value(resource),
       amount = Value(amount),
       occurredAt = Value(occurredAt),
       source = Value(source),
       createdAt = Value(createdAt);
  static Insertable<LogEntryRow> custom({
    Expression<String>? id,
    Expression<String>? type,
    Expression<String>? resource,
    Expression<double>? amount,
    Expression<bool>? isAbsolute,
    Expression<DateTime>? occurredAt,
    Expression<double>? lat,
    Expression<double>? lon,
    Expression<String>? source,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? syncedAt,
    Expression<DateTime>? deletedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (type != null) 'type': type,
      if (resource != null) 'resource': resource,
      if (amount != null) 'amount': amount,
      if (isAbsolute != null) 'is_absolute': isAbsolute,
      if (occurredAt != null) 'occurred_at': occurredAt,
      if (lat != null) 'lat': lat,
      if (lon != null) 'lon': lon,
      if (source != null) 'source': source,
      if (createdAt != null) 'created_at': createdAt,
      if (syncedAt != null) 'synced_at': syncedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LogEntriesCompanion copyWith({
    Value<String>? id,
    Value<LogType>? type,
    Value<ResourceKind>? resource,
    Value<double>? amount,
    Value<bool>? isAbsolute,
    Value<DateTime>? occurredAt,
    Value<double?>? lat,
    Value<double?>? lon,
    Value<LogSource>? source,
    Value<DateTime>? createdAt,
    Value<DateTime?>? syncedAt,
    Value<DateTime?>? deletedAt,
    Value<int>? rowid,
  }) {
    return LogEntriesCompanion(
      id: id ?? this.id,
      type: type ?? this.type,
      resource: resource ?? this.resource,
      amount: amount ?? this.amount,
      isAbsolute: isAbsolute ?? this.isAbsolute,
      occurredAt: occurredAt ?? this.occurredAt,
      lat: lat ?? this.lat,
      lon: lon ?? this.lon,
      source: source ?? this.source,
      createdAt: createdAt ?? this.createdAt,
      syncedAt: syncedAt ?? this.syncedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(
        $LogEntriesTable.$convertertype.toSql(type.value),
      );
    }
    if (resource.present) {
      map['resource'] = Variable<String>(
        $LogEntriesTable.$converterresource.toSql(resource.value),
      );
    }
    if (amount.present) {
      map['amount'] = Variable<double>(amount.value);
    }
    if (isAbsolute.present) {
      map['is_absolute'] = Variable<bool>(isAbsolute.value);
    }
    if (occurredAt.present) {
      map['occurred_at'] = Variable<DateTime>(occurredAt.value);
    }
    if (lat.present) {
      map['lat'] = Variable<double>(lat.value);
    }
    if (lon.present) {
      map['lon'] = Variable<double>(lon.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(
        $LogEntriesTable.$convertersource.toSql(source.value),
      );
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (syncedAt.present) {
      map['synced_at'] = Variable<DateTime>(syncedAt.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LogEntriesCompanion(')
          ..write('id: $id, ')
          ..write('type: $type, ')
          ..write('resource: $resource, ')
          ..write('amount: $amount, ')
          ..write('isAbsolute: $isAbsolute, ')
          ..write('occurredAt: $occurredAt, ')
          ..write('lat: $lat, ')
          ..write('lon: $lon, ')
          ..write('source: $source, ')
          ..write('createdAt: $createdAt, ')
          ..write('syncedAt: $syncedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ResourceLevelsTable extends ResourceLevels
    with TableInfo<$ResourceLevelsTable, ResourceLevelRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ResourceLevelsTable(this.attachedDatabase, [this._alias]);
  @override
  late final GeneratedColumnWithTypeConverter<ResourceKind, String> resource =
      GeneratedColumn<String>(
        'resource',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<ResourceKind>($ResourceLevelsTable.$converterresource);
  static const VerificationMeta _levelMeta = const VerificationMeta('level');
  @override
  late final GeneratedColumn<double> level = GeneratedColumn<double>(
    'level',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _asOfMeta = const VerificationMeta('asOf');
  @override
  late final GeneratedColumn<DateTime> asOf = GeneratedColumn<DateTime>(
    'as_of',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lastEntryIdMeta = const VerificationMeta(
    'lastEntryId',
  );
  @override
  late final GeneratedColumn<String> lastEntryId = GeneratedColumn<String>(
    'last_entry_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [resource, level, asOf, lastEntryId];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'resource_levels';
  @override
  VerificationContext validateIntegrity(
    Insertable<ResourceLevelRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('level')) {
      context.handle(
        _levelMeta,
        level.isAcceptableOrUnknown(data['level']!, _levelMeta),
      );
    } else if (isInserting) {
      context.missing(_levelMeta);
    }
    if (data.containsKey('as_of')) {
      context.handle(
        _asOfMeta,
        asOf.isAcceptableOrUnknown(data['as_of']!, _asOfMeta),
      );
    } else if (isInserting) {
      context.missing(_asOfMeta);
    }
    if (data.containsKey('last_entry_id')) {
      context.handle(
        _lastEntryIdMeta,
        lastEntryId.isAcceptableOrUnknown(
          data['last_entry_id']!,
          _lastEntryIdMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {resource};
  @override
  ResourceLevelRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ResourceLevelRow(
      resource: $ResourceLevelsTable.$converterresource.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}resource'],
        )!,
      ),
      level: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}level'],
      )!,
      asOf: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}as_of'],
      )!,
      lastEntryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_entry_id'],
      ),
    );
  }

  @override
  $ResourceLevelsTable createAlias(String alias) {
    return $ResourceLevelsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<ResourceKind, String, String> $converterresource =
      const EnumNameConverter<ResourceKind>(ResourceKind.values);
}

class ResourceLevelRow extends DataClass
    implements Insertable<ResourceLevelRow> {
  final ResourceKind resource;
  final double level;
  final DateTime asOf;
  final String? lastEntryId;
  const ResourceLevelRow({
    required this.resource,
    required this.level,
    required this.asOf,
    this.lastEntryId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    {
      map['resource'] = Variable<String>(
        $ResourceLevelsTable.$converterresource.toSql(resource),
      );
    }
    map['level'] = Variable<double>(level);
    map['as_of'] = Variable<DateTime>(asOf);
    if (!nullToAbsent || lastEntryId != null) {
      map['last_entry_id'] = Variable<String>(lastEntryId);
    }
    return map;
  }

  ResourceLevelsCompanion toCompanion(bool nullToAbsent) {
    return ResourceLevelsCompanion(
      resource: Value(resource),
      level: Value(level),
      asOf: Value(asOf),
      lastEntryId: lastEntryId == null && nullToAbsent
          ? const Value.absent()
          : Value(lastEntryId),
    );
  }

  factory ResourceLevelRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ResourceLevelRow(
      resource: $ResourceLevelsTable.$converterresource.fromJson(
        serializer.fromJson<String>(json['resource']),
      ),
      level: serializer.fromJson<double>(json['level']),
      asOf: serializer.fromJson<DateTime>(json['asOf']),
      lastEntryId: serializer.fromJson<String?>(json['lastEntryId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'resource': serializer.toJson<String>(
        $ResourceLevelsTable.$converterresource.toJson(resource),
      ),
      'level': serializer.toJson<double>(level),
      'asOf': serializer.toJson<DateTime>(asOf),
      'lastEntryId': serializer.toJson<String?>(lastEntryId),
    };
  }

  ResourceLevelRow copyWith({
    ResourceKind? resource,
    double? level,
    DateTime? asOf,
    Value<String?> lastEntryId = const Value.absent(),
  }) => ResourceLevelRow(
    resource: resource ?? this.resource,
    level: level ?? this.level,
    asOf: asOf ?? this.asOf,
    lastEntryId: lastEntryId.present ? lastEntryId.value : this.lastEntryId,
  );
  ResourceLevelRow copyWithCompanion(ResourceLevelsCompanion data) {
    return ResourceLevelRow(
      resource: data.resource.present ? data.resource.value : this.resource,
      level: data.level.present ? data.level.value : this.level,
      asOf: data.asOf.present ? data.asOf.value : this.asOf,
      lastEntryId: data.lastEntryId.present
          ? data.lastEntryId.value
          : this.lastEntryId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ResourceLevelRow(')
          ..write('resource: $resource, ')
          ..write('level: $level, ')
          ..write('asOf: $asOf, ')
          ..write('lastEntryId: $lastEntryId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(resource, level, asOf, lastEntryId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ResourceLevelRow &&
          other.resource == this.resource &&
          other.level == this.level &&
          other.asOf == this.asOf &&
          other.lastEntryId == this.lastEntryId);
}

class ResourceLevelsCompanion extends UpdateCompanion<ResourceLevelRow> {
  final Value<ResourceKind> resource;
  final Value<double> level;
  final Value<DateTime> asOf;
  final Value<String?> lastEntryId;
  final Value<int> rowid;
  const ResourceLevelsCompanion({
    this.resource = const Value.absent(),
    this.level = const Value.absent(),
    this.asOf = const Value.absent(),
    this.lastEntryId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ResourceLevelsCompanion.insert({
    required ResourceKind resource,
    required double level,
    required DateTime asOf,
    this.lastEntryId = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : resource = Value(resource),
       level = Value(level),
       asOf = Value(asOf);
  static Insertable<ResourceLevelRow> custom({
    Expression<String>? resource,
    Expression<double>? level,
    Expression<DateTime>? asOf,
    Expression<String>? lastEntryId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (resource != null) 'resource': resource,
      if (level != null) 'level': level,
      if (asOf != null) 'as_of': asOf,
      if (lastEntryId != null) 'last_entry_id': lastEntryId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ResourceLevelsCompanion copyWith({
    Value<ResourceKind>? resource,
    Value<double>? level,
    Value<DateTime>? asOf,
    Value<String?>? lastEntryId,
    Value<int>? rowid,
  }) {
    return ResourceLevelsCompanion(
      resource: resource ?? this.resource,
      level: level ?? this.level,
      asOf: asOf ?? this.asOf,
      lastEntryId: lastEntryId ?? this.lastEntryId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (resource.present) {
      map['resource'] = Variable<String>(
        $ResourceLevelsTable.$converterresource.toSql(resource.value),
      );
    }
    if (level.present) {
      map['level'] = Variable<double>(level.value);
    }
    if (asOf.present) {
      map['as_of'] = Variable<DateTime>(asOf.value);
    }
    if (lastEntryId.present) {
      map['last_entry_id'] = Variable<String>(lastEntryId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ResourceLevelsCompanion(')
          ..write('resource: $resource, ')
          ..write('level: $level, ')
          ..write('asOf: $asOf, ')
          ..write('lastEntryId: $lastEntryId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $OutboxTable extends Outbox with TableInfo<$OutboxTable, OutboxRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $OutboxTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    clientDefault: newId,
  );
  static const VerificationMeta _entityMeta = const VerificationMeta('entity');
  @override
  late final GeneratedColumn<String> entity = GeneratedColumn<String>(
    'entity',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _entityIdMeta = const VerificationMeta(
    'entityId',
  );
  @override
  late final GeneratedColumn<String> entityId = GeneratedColumn<String>(
    'entity_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payloadMeta = const VerificationMeta(
    'payload',
  );
  @override
  late final GeneratedColumn<String> payload = GeneratedColumn<String>(
    'payload',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _attemptsMeta = const VerificationMeta(
    'attempts',
  );
  @override
  late final GeneratedColumn<int> attempts = GeneratedColumn<int>(
    'attempts',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _nextRetryAtMeta = const VerificationMeta(
    'nextRetryAt',
  );
  @override
  late final GeneratedColumn<DateTime> nextRetryAt = GeneratedColumn<DateTime>(
    'next_retry_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _failureReasonMeta = const VerificationMeta(
    'failureReason',
  );
  @override
  late final GeneratedColumn<String> failureReason = GeneratedColumn<String>(
    'failure_reason',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    entity,
    entityId,
    payload,
    createdAt,
    attempts,
    nextRetryAt,
    failureReason,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'outbox';
  @override
  VerificationContext validateIntegrity(
    Insertable<OutboxRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('entity')) {
      context.handle(
        _entityMeta,
        entity.isAcceptableOrUnknown(data['entity']!, _entityMeta),
      );
    } else if (isInserting) {
      context.missing(_entityMeta);
    }
    if (data.containsKey('entity_id')) {
      context.handle(
        _entityIdMeta,
        entityId.isAcceptableOrUnknown(data['entity_id']!, _entityIdMeta),
      );
    } else if (isInserting) {
      context.missing(_entityIdMeta);
    }
    if (data.containsKey('payload')) {
      context.handle(
        _payloadMeta,
        payload.isAcceptableOrUnknown(data['payload']!, _payloadMeta),
      );
    } else if (isInserting) {
      context.missing(_payloadMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('attempts')) {
      context.handle(
        _attemptsMeta,
        attempts.isAcceptableOrUnknown(data['attempts']!, _attemptsMeta),
      );
    }
    if (data.containsKey('next_retry_at')) {
      context.handle(
        _nextRetryAtMeta,
        nextRetryAt.isAcceptableOrUnknown(
          data['next_retry_at']!,
          _nextRetryAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_nextRetryAtMeta);
    }
    if (data.containsKey('failure_reason')) {
      context.handle(
        _failureReasonMeta,
        failureReason.isAcceptableOrUnknown(
          data['failure_reason']!,
          _failureReasonMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  OutboxRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return OutboxRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      entity: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entity'],
      )!,
      entityId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entity_id'],
      )!,
      payload: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      attempts: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}attempts'],
      )!,
      nextRetryAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}next_retry_at'],
      )!,
      failureReason: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}failure_reason'],
      ),
    );
  }

  @override
  $OutboxTable createAlias(String alias) {
    return $OutboxTable(attachedDatabase, alias);
  }
}

class OutboxRow extends DataClass implements Insertable<OutboxRow> {
  final String id;

  /// 'van_profile' | 'log_entry'
  final String entity;
  final String entityId;

  /// JSON snapshot to send.
  final String payload;
  final DateTime createdAt;
  final int attempts;
  final DateTime nextRetryAt;

  /// Non-null means terminal: stop retrying, surface a passive indicator.
  final String? failureReason;
  const OutboxRow({
    required this.id,
    required this.entity,
    required this.entityId,
    required this.payload,
    required this.createdAt,
    required this.attempts,
    required this.nextRetryAt,
    this.failureReason,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['entity'] = Variable<String>(entity);
    map['entity_id'] = Variable<String>(entityId);
    map['payload'] = Variable<String>(payload);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['attempts'] = Variable<int>(attempts);
    map['next_retry_at'] = Variable<DateTime>(nextRetryAt);
    if (!nullToAbsent || failureReason != null) {
      map['failure_reason'] = Variable<String>(failureReason);
    }
    return map;
  }

  OutboxCompanion toCompanion(bool nullToAbsent) {
    return OutboxCompanion(
      id: Value(id),
      entity: Value(entity),
      entityId: Value(entityId),
      payload: Value(payload),
      createdAt: Value(createdAt),
      attempts: Value(attempts),
      nextRetryAt: Value(nextRetryAt),
      failureReason: failureReason == null && nullToAbsent
          ? const Value.absent()
          : Value(failureReason),
    );
  }

  factory OutboxRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return OutboxRow(
      id: serializer.fromJson<String>(json['id']),
      entity: serializer.fromJson<String>(json['entity']),
      entityId: serializer.fromJson<String>(json['entityId']),
      payload: serializer.fromJson<String>(json['payload']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      attempts: serializer.fromJson<int>(json['attempts']),
      nextRetryAt: serializer.fromJson<DateTime>(json['nextRetryAt']),
      failureReason: serializer.fromJson<String?>(json['failureReason']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'entity': serializer.toJson<String>(entity),
      'entityId': serializer.toJson<String>(entityId),
      'payload': serializer.toJson<String>(payload),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'attempts': serializer.toJson<int>(attempts),
      'nextRetryAt': serializer.toJson<DateTime>(nextRetryAt),
      'failureReason': serializer.toJson<String?>(failureReason),
    };
  }

  OutboxRow copyWith({
    String? id,
    String? entity,
    String? entityId,
    String? payload,
    DateTime? createdAt,
    int? attempts,
    DateTime? nextRetryAt,
    Value<String?> failureReason = const Value.absent(),
  }) => OutboxRow(
    id: id ?? this.id,
    entity: entity ?? this.entity,
    entityId: entityId ?? this.entityId,
    payload: payload ?? this.payload,
    createdAt: createdAt ?? this.createdAt,
    attempts: attempts ?? this.attempts,
    nextRetryAt: nextRetryAt ?? this.nextRetryAt,
    failureReason: failureReason.present
        ? failureReason.value
        : this.failureReason,
  );
  OutboxRow copyWithCompanion(OutboxCompanion data) {
    return OutboxRow(
      id: data.id.present ? data.id.value : this.id,
      entity: data.entity.present ? data.entity.value : this.entity,
      entityId: data.entityId.present ? data.entityId.value : this.entityId,
      payload: data.payload.present ? data.payload.value : this.payload,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      attempts: data.attempts.present ? data.attempts.value : this.attempts,
      nextRetryAt: data.nextRetryAt.present
          ? data.nextRetryAt.value
          : this.nextRetryAt,
      failureReason: data.failureReason.present
          ? data.failureReason.value
          : this.failureReason,
    );
  }

  @override
  String toString() {
    return (StringBuffer('OutboxRow(')
          ..write('id: $id, ')
          ..write('entity: $entity, ')
          ..write('entityId: $entityId, ')
          ..write('payload: $payload, ')
          ..write('createdAt: $createdAt, ')
          ..write('attempts: $attempts, ')
          ..write('nextRetryAt: $nextRetryAt, ')
          ..write('failureReason: $failureReason')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    entity,
    entityId,
    payload,
    createdAt,
    attempts,
    nextRetryAt,
    failureReason,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is OutboxRow &&
          other.id == this.id &&
          other.entity == this.entity &&
          other.entityId == this.entityId &&
          other.payload == this.payload &&
          other.createdAt == this.createdAt &&
          other.attempts == this.attempts &&
          other.nextRetryAt == this.nextRetryAt &&
          other.failureReason == this.failureReason);
}

class OutboxCompanion extends UpdateCompanion<OutboxRow> {
  final Value<String> id;
  final Value<String> entity;
  final Value<String> entityId;
  final Value<String> payload;
  final Value<DateTime> createdAt;
  final Value<int> attempts;
  final Value<DateTime> nextRetryAt;
  final Value<String?> failureReason;
  final Value<int> rowid;
  const OutboxCompanion({
    this.id = const Value.absent(),
    this.entity = const Value.absent(),
    this.entityId = const Value.absent(),
    this.payload = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.attempts = const Value.absent(),
    this.nextRetryAt = const Value.absent(),
    this.failureReason = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  OutboxCompanion.insert({
    this.id = const Value.absent(),
    required String entity,
    required String entityId,
    required String payload,
    required DateTime createdAt,
    this.attempts = const Value.absent(),
    required DateTime nextRetryAt,
    this.failureReason = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : entity = Value(entity),
       entityId = Value(entityId),
       payload = Value(payload),
       createdAt = Value(createdAt),
       nextRetryAt = Value(nextRetryAt);
  static Insertable<OutboxRow> custom({
    Expression<String>? id,
    Expression<String>? entity,
    Expression<String>? entityId,
    Expression<String>? payload,
    Expression<DateTime>? createdAt,
    Expression<int>? attempts,
    Expression<DateTime>? nextRetryAt,
    Expression<String>? failureReason,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (entity != null) 'entity': entity,
      if (entityId != null) 'entity_id': entityId,
      if (payload != null) 'payload': payload,
      if (createdAt != null) 'created_at': createdAt,
      if (attempts != null) 'attempts': attempts,
      if (nextRetryAt != null) 'next_retry_at': nextRetryAt,
      if (failureReason != null) 'failure_reason': failureReason,
      if (rowid != null) 'rowid': rowid,
    });
  }

  OutboxCompanion copyWith({
    Value<String>? id,
    Value<String>? entity,
    Value<String>? entityId,
    Value<String>? payload,
    Value<DateTime>? createdAt,
    Value<int>? attempts,
    Value<DateTime>? nextRetryAt,
    Value<String?>? failureReason,
    Value<int>? rowid,
  }) {
    return OutboxCompanion(
      id: id ?? this.id,
      entity: entity ?? this.entity,
      entityId: entityId ?? this.entityId,
      payload: payload ?? this.payload,
      createdAt: createdAt ?? this.createdAt,
      attempts: attempts ?? this.attempts,
      nextRetryAt: nextRetryAt ?? this.nextRetryAt,
      failureReason: failureReason ?? this.failureReason,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (entity.present) {
      map['entity'] = Variable<String>(entity.value);
    }
    if (entityId.present) {
      map['entity_id'] = Variable<String>(entityId.value);
    }
    if (payload.present) {
      map['payload'] = Variable<String>(payload.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (attempts.present) {
      map['attempts'] = Variable<int>(attempts.value);
    }
    if (nextRetryAt.present) {
      map['next_retry_at'] = Variable<DateTime>(nextRetryAt.value);
    }
    if (failureReason.present) {
      map['failure_reason'] = Variable<String>(failureReason.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('OutboxCompanion(')
          ..write('id: $id, ')
          ..write('entity: $entity, ')
          ..write('entityId: $entityId, ')
          ..write('payload: $payload, ')
          ..write('createdAt: $createdAt, ')
          ..write('attempts: $attempts, ')
          ..write('nextRetryAt: $nextRetryAt, ')
          ..write('failureReason: $failureReason, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ServicePointsTable extends ServicePoints
    with TableInfo<$ServicePointsTable, ServicePointRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ServicePointsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<ServiceKind, String> kind =
      GeneratedColumn<String>(
        'kind',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<ServiceKind>($ServicePointsTable.$converterkind);
  static const VerificationMeta _latMeta = const VerificationMeta('lat');
  @override
  late final GeneratedColumn<double> lat = GeneratedColumn<double>(
    'lat',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lonMeta = const VerificationMeta('lon');
  @override
  late final GeneratedColumn<double> lon = GeneratedColumn<double>(
    'lon',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _servicesMeta = const VerificationMeta(
    'services',
  );
  @override
  late final GeneratedColumn<String> services = GeneratedColumn<String>(
    'services',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _isFreeMeta = const VerificationMeta('isFree');
  @override
  late final GeneratedColumn<bool> isFree = GeneratedColumn<bool>(
    'is_free',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_free" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _heightBarrierCmMeta = const VerificationMeta(
    'heightBarrierCm',
  );
  @override
  late final GeneratedColumn<int> heightBarrierCm = GeneratedColumn<int>(
    'height_barrier_cm',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastConfirmedAtMeta = const VerificationMeta(
    'lastConfirmedAt',
  );
  @override
  late final GeneratedColumn<DateTime> lastConfirmedAt =
      GeneratedColumn<DateTime>(
        'last_confirmed_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _confirmationsMeta = const VerificationMeta(
    'confirmations',
  );
  @override
  late final GeneratedColumn<int> confirmations = GeneratedColumn<int>(
    'confirmations',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _blockedAtMeta = const VerificationMeta(
    'blockedAt',
  );
  @override
  late final GeneratedColumn<DateTime> blockedAt = GeneratedColumn<DateTime>(
    'blocked_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('osm'),
  );
  static const VerificationMeta _licenceMeta = const VerificationMeta(
    'licence',
  );
  @override
  late final GeneratedColumn<String> licence = GeneratedColumn<String>(
    'licence',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('ODbL-1.0'),
  );
  static const VerificationMeta _attributesMeta = const VerificationMeta(
    'attributes',
  );
  @override
  late final GeneratedColumn<String> attributes = GeneratedColumn<String>(
    'attributes',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('{}'),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    kind,
    lat,
    lon,
    services,
    isFree,
    heightBarrierCm,
    lastConfirmedAt,
    confirmations,
    blockedAt,
    source,
    licence,
    attributes,
    updatedAt,
    deletedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'service_points';
  @override
  VerificationContext validateIntegrity(
    Insertable<ServicePointRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('lat')) {
      context.handle(
        _latMeta,
        lat.isAcceptableOrUnknown(data['lat']!, _latMeta),
      );
    } else if (isInserting) {
      context.missing(_latMeta);
    }
    if (data.containsKey('lon')) {
      context.handle(
        _lonMeta,
        lon.isAcceptableOrUnknown(data['lon']!, _lonMeta),
      );
    } else if (isInserting) {
      context.missing(_lonMeta);
    }
    if (data.containsKey('services')) {
      context.handle(
        _servicesMeta,
        services.isAcceptableOrUnknown(data['services']!, _servicesMeta),
      );
    }
    if (data.containsKey('is_free')) {
      context.handle(
        _isFreeMeta,
        isFree.isAcceptableOrUnknown(data['is_free']!, _isFreeMeta),
      );
    }
    if (data.containsKey('height_barrier_cm')) {
      context.handle(
        _heightBarrierCmMeta,
        heightBarrierCm.isAcceptableOrUnknown(
          data['height_barrier_cm']!,
          _heightBarrierCmMeta,
        ),
      );
    }
    if (data.containsKey('last_confirmed_at')) {
      context.handle(
        _lastConfirmedAtMeta,
        lastConfirmedAt.isAcceptableOrUnknown(
          data['last_confirmed_at']!,
          _lastConfirmedAtMeta,
        ),
      );
    }
    if (data.containsKey('confirmations')) {
      context.handle(
        _confirmationsMeta,
        confirmations.isAcceptableOrUnknown(
          data['confirmations']!,
          _confirmationsMeta,
        ),
      );
    }
    if (data.containsKey('blocked_at')) {
      context.handle(
        _blockedAtMeta,
        blockedAt.isAcceptableOrUnknown(data['blocked_at']!, _blockedAtMeta),
      );
    }
    if (data.containsKey('source')) {
      context.handle(
        _sourceMeta,
        source.isAcceptableOrUnknown(data['source']!, _sourceMeta),
      );
    }
    if (data.containsKey('licence')) {
      context.handle(
        _licenceMeta,
        licence.isAcceptableOrUnknown(data['licence']!, _licenceMeta),
      );
    }
    if (data.containsKey('attributes')) {
      context.handle(
        _attributesMeta,
        attributes.isAcceptableOrUnknown(data['attributes']!, _attributesMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ServicePointRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ServicePointRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      kind: $ServicePointsTable.$converterkind.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}kind'],
        )!,
      ),
      lat: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}lat'],
      )!,
      lon: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}lon'],
      )!,
      services: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}services'],
      )!,
      isFree: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_free'],
      )!,
      heightBarrierCm: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}height_barrier_cm'],
      ),
      lastConfirmedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_confirmed_at'],
      ),
      confirmations: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}confirmations'],
      )!,
      blockedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}blocked_at'],
      ),
      source: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source'],
      )!,
      licence: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}licence'],
      )!,
      attributes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}attributes'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}deleted_at'],
      ),
    );
  }

  @override
  $ServicePointsTable createAlias(String alias) {
    return $ServicePointsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<ServiceKind, String, String> $converterkind =
      const EnumNameConverter<ServiceKind>(ServiceKind.values);
}

class ServicePointRow extends DataClass implements Insertable<ServicePointRow> {
  final String id;
  final String name;

  /// The dominant service, used for the marker colour and the legacy ranking
  /// path. [services] is the truth about what the stop offers.
  final ServiceKind kind;
  final double lat;
  final double lon;

  /// Every service offered, as `,water,greyDump,` — comma-*delimited on both
  /// ends* so `LIKE '%,water,%'` cannot match `waterPoint` or a substring of a
  /// neighbouring name. Not a join table: the set has five members, never
  /// changes shape, and a join would turn the bbox query into a group-by.
  final String services;

  /// Free at the point of use. A filter, so a column; the actual price is a
  /// string in [attributes] because "€4, €2 with ACSI card" is not a number.
  final bool isFree;

  /// Height limit in centimetres, or null for *unknown*. See the file header.
  final int? heightBarrierCm;

  /// When someone last stood here and said it worked, and how many said so in
  /// the trailing week. The pair is what renders "last confirmed: 3 vans this
  /// week"; the count is maintained by whoever owns the truth (the server, once
  /// it exists) and incremented optimistically by a local Confirm.
  final DateTime? lastConfirmedAt;
  final int confirmations;

  /// Set when reports agree this stop is unusable — "reported blocked 3 days
  /// ago". Not a delete: a blocked stop is still worth showing, greyed, because
  /// the alternative is the user driving to it again next month.
  final DateTime? blockedAt;

  /// 'osm' | 'community'. Drives what the attribution line says.
  final String source;

  /// SPDX-ish licence id for [source]'s data, e.g. 'ODbL-1.0'.
  final String licence;

  /// Everything the detail screen prints and nothing queries: `cost`,
  /// `hours`, `fitting`, `pressure`, `phone`, `operator`.
  final String attributes;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  const ServicePointRow({
    required this.id,
    required this.name,
    required this.kind,
    required this.lat,
    required this.lon,
    required this.services,
    required this.isFree,
    this.heightBarrierCm,
    this.lastConfirmedAt,
    required this.confirmations,
    this.blockedAt,
    required this.source,
    required this.licence,
    required this.attributes,
    required this.updatedAt,
    this.deletedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    {
      map['kind'] = Variable<String>(
        $ServicePointsTable.$converterkind.toSql(kind),
      );
    }
    map['lat'] = Variable<double>(lat);
    map['lon'] = Variable<double>(lon);
    map['services'] = Variable<String>(services);
    map['is_free'] = Variable<bool>(isFree);
    if (!nullToAbsent || heightBarrierCm != null) {
      map['height_barrier_cm'] = Variable<int>(heightBarrierCm);
    }
    if (!nullToAbsent || lastConfirmedAt != null) {
      map['last_confirmed_at'] = Variable<DateTime>(lastConfirmedAt);
    }
    map['confirmations'] = Variable<int>(confirmations);
    if (!nullToAbsent || blockedAt != null) {
      map['blocked_at'] = Variable<DateTime>(blockedAt);
    }
    map['source'] = Variable<String>(source);
    map['licence'] = Variable<String>(licence);
    map['attributes'] = Variable<String>(attributes);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    return map;
  }

  ServicePointsCompanion toCompanion(bool nullToAbsent) {
    return ServicePointsCompanion(
      id: Value(id),
      name: Value(name),
      kind: Value(kind),
      lat: Value(lat),
      lon: Value(lon),
      services: Value(services),
      isFree: Value(isFree),
      heightBarrierCm: heightBarrierCm == null && nullToAbsent
          ? const Value.absent()
          : Value(heightBarrierCm),
      lastConfirmedAt: lastConfirmedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastConfirmedAt),
      confirmations: Value(confirmations),
      blockedAt: blockedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(blockedAt),
      source: Value(source),
      licence: Value(licence),
      attributes: Value(attributes),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
    );
  }

  factory ServicePointRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ServicePointRow(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      kind: $ServicePointsTable.$converterkind.fromJson(
        serializer.fromJson<String>(json['kind']),
      ),
      lat: serializer.fromJson<double>(json['lat']),
      lon: serializer.fromJson<double>(json['lon']),
      services: serializer.fromJson<String>(json['services']),
      isFree: serializer.fromJson<bool>(json['isFree']),
      heightBarrierCm: serializer.fromJson<int?>(json['heightBarrierCm']),
      lastConfirmedAt: serializer.fromJson<DateTime?>(json['lastConfirmedAt']),
      confirmations: serializer.fromJson<int>(json['confirmations']),
      blockedAt: serializer.fromJson<DateTime?>(json['blockedAt']),
      source: serializer.fromJson<String>(json['source']),
      licence: serializer.fromJson<String>(json['licence']),
      attributes: serializer.fromJson<String>(json['attributes']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'kind': serializer.toJson<String>(
        $ServicePointsTable.$converterkind.toJson(kind),
      ),
      'lat': serializer.toJson<double>(lat),
      'lon': serializer.toJson<double>(lon),
      'services': serializer.toJson<String>(services),
      'isFree': serializer.toJson<bool>(isFree),
      'heightBarrierCm': serializer.toJson<int?>(heightBarrierCm),
      'lastConfirmedAt': serializer.toJson<DateTime?>(lastConfirmedAt),
      'confirmations': serializer.toJson<int>(confirmations),
      'blockedAt': serializer.toJson<DateTime?>(blockedAt),
      'source': serializer.toJson<String>(source),
      'licence': serializer.toJson<String>(licence),
      'attributes': serializer.toJson<String>(attributes),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
    };
  }

  ServicePointRow copyWith({
    String? id,
    String? name,
    ServiceKind? kind,
    double? lat,
    double? lon,
    String? services,
    bool? isFree,
    Value<int?> heightBarrierCm = const Value.absent(),
    Value<DateTime?> lastConfirmedAt = const Value.absent(),
    int? confirmations,
    Value<DateTime?> blockedAt = const Value.absent(),
    String? source,
    String? licence,
    String? attributes,
    DateTime? updatedAt,
    Value<DateTime?> deletedAt = const Value.absent(),
  }) => ServicePointRow(
    id: id ?? this.id,
    name: name ?? this.name,
    kind: kind ?? this.kind,
    lat: lat ?? this.lat,
    lon: lon ?? this.lon,
    services: services ?? this.services,
    isFree: isFree ?? this.isFree,
    heightBarrierCm: heightBarrierCm.present
        ? heightBarrierCm.value
        : this.heightBarrierCm,
    lastConfirmedAt: lastConfirmedAt.present
        ? lastConfirmedAt.value
        : this.lastConfirmedAt,
    confirmations: confirmations ?? this.confirmations,
    blockedAt: blockedAt.present ? blockedAt.value : this.blockedAt,
    source: source ?? this.source,
    licence: licence ?? this.licence,
    attributes: attributes ?? this.attributes,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
  );
  ServicePointRow copyWithCompanion(ServicePointsCompanion data) {
    return ServicePointRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      kind: data.kind.present ? data.kind.value : this.kind,
      lat: data.lat.present ? data.lat.value : this.lat,
      lon: data.lon.present ? data.lon.value : this.lon,
      services: data.services.present ? data.services.value : this.services,
      isFree: data.isFree.present ? data.isFree.value : this.isFree,
      heightBarrierCm: data.heightBarrierCm.present
          ? data.heightBarrierCm.value
          : this.heightBarrierCm,
      lastConfirmedAt: data.lastConfirmedAt.present
          ? data.lastConfirmedAt.value
          : this.lastConfirmedAt,
      confirmations: data.confirmations.present
          ? data.confirmations.value
          : this.confirmations,
      blockedAt: data.blockedAt.present ? data.blockedAt.value : this.blockedAt,
      source: data.source.present ? data.source.value : this.source,
      licence: data.licence.present ? data.licence.value : this.licence,
      attributes: data.attributes.present
          ? data.attributes.value
          : this.attributes,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ServicePointRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('kind: $kind, ')
          ..write('lat: $lat, ')
          ..write('lon: $lon, ')
          ..write('services: $services, ')
          ..write('isFree: $isFree, ')
          ..write('heightBarrierCm: $heightBarrierCm, ')
          ..write('lastConfirmedAt: $lastConfirmedAt, ')
          ..write('confirmations: $confirmations, ')
          ..write('blockedAt: $blockedAt, ')
          ..write('source: $source, ')
          ..write('licence: $licence, ')
          ..write('attributes: $attributes, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    kind,
    lat,
    lon,
    services,
    isFree,
    heightBarrierCm,
    lastConfirmedAt,
    confirmations,
    blockedAt,
    source,
    licence,
    attributes,
    updatedAt,
    deletedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ServicePointRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.kind == this.kind &&
          other.lat == this.lat &&
          other.lon == this.lon &&
          other.services == this.services &&
          other.isFree == this.isFree &&
          other.heightBarrierCm == this.heightBarrierCm &&
          other.lastConfirmedAt == this.lastConfirmedAt &&
          other.confirmations == this.confirmations &&
          other.blockedAt == this.blockedAt &&
          other.source == this.source &&
          other.licence == this.licence &&
          other.attributes == this.attributes &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt);
}

class ServicePointsCompanion extends UpdateCompanion<ServicePointRow> {
  final Value<String> id;
  final Value<String> name;
  final Value<ServiceKind> kind;
  final Value<double> lat;
  final Value<double> lon;
  final Value<String> services;
  final Value<bool> isFree;
  final Value<int?> heightBarrierCm;
  final Value<DateTime?> lastConfirmedAt;
  final Value<int> confirmations;
  final Value<DateTime?> blockedAt;
  final Value<String> source;
  final Value<String> licence;
  final Value<String> attributes;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<int> rowid;
  const ServicePointsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.kind = const Value.absent(),
    this.lat = const Value.absent(),
    this.lon = const Value.absent(),
    this.services = const Value.absent(),
    this.isFree = const Value.absent(),
    this.heightBarrierCm = const Value.absent(),
    this.lastConfirmedAt = const Value.absent(),
    this.confirmations = const Value.absent(),
    this.blockedAt = const Value.absent(),
    this.source = const Value.absent(),
    this.licence = const Value.absent(),
    this.attributes = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ServicePointsCompanion.insert({
    required String id,
    required String name,
    required ServiceKind kind,
    required double lat,
    required double lon,
    this.services = const Value.absent(),
    this.isFree = const Value.absent(),
    this.heightBarrierCm = const Value.absent(),
    this.lastConfirmedAt = const Value.absent(),
    this.confirmations = const Value.absent(),
    this.blockedAt = const Value.absent(),
    this.source = const Value.absent(),
    this.licence = const Value.absent(),
    this.attributes = const Value.absent(),
    required DateTime updatedAt,
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       kind = Value(kind),
       lat = Value(lat),
       lon = Value(lon),
       updatedAt = Value(updatedAt);
  static Insertable<ServicePointRow> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? kind,
    Expression<double>? lat,
    Expression<double>? lon,
    Expression<String>? services,
    Expression<bool>? isFree,
    Expression<int>? heightBarrierCm,
    Expression<DateTime>? lastConfirmedAt,
    Expression<int>? confirmations,
    Expression<DateTime>? blockedAt,
    Expression<String>? source,
    Expression<String>? licence,
    Expression<String>? attributes,
    Expression<DateTime>? updatedAt,
    Expression<DateTime>? deletedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (kind != null) 'kind': kind,
      if (lat != null) 'lat': lat,
      if (lon != null) 'lon': lon,
      if (services != null) 'services': services,
      if (isFree != null) 'is_free': isFree,
      if (heightBarrierCm != null) 'height_barrier_cm': heightBarrierCm,
      if (lastConfirmedAt != null) 'last_confirmed_at': lastConfirmedAt,
      if (confirmations != null) 'confirmations': confirmations,
      if (blockedAt != null) 'blocked_at': blockedAt,
      if (source != null) 'source': source,
      if (licence != null) 'licence': licence,
      if (attributes != null) 'attributes': attributes,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ServicePointsCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<ServiceKind>? kind,
    Value<double>? lat,
    Value<double>? lon,
    Value<String>? services,
    Value<bool>? isFree,
    Value<int?>? heightBarrierCm,
    Value<DateTime?>? lastConfirmedAt,
    Value<int>? confirmations,
    Value<DateTime?>? blockedAt,
    Value<String>? source,
    Value<String>? licence,
    Value<String>? attributes,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? deletedAt,
    Value<int>? rowid,
  }) {
    return ServicePointsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      kind: kind ?? this.kind,
      lat: lat ?? this.lat,
      lon: lon ?? this.lon,
      services: services ?? this.services,
      isFree: isFree ?? this.isFree,
      heightBarrierCm: heightBarrierCm ?? this.heightBarrierCm,
      lastConfirmedAt: lastConfirmedAt ?? this.lastConfirmedAt,
      confirmations: confirmations ?? this.confirmations,
      blockedAt: blockedAt ?? this.blockedAt,
      source: source ?? this.source,
      licence: licence ?? this.licence,
      attributes: attributes ?? this.attributes,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(
        $ServicePointsTable.$converterkind.toSql(kind.value),
      );
    }
    if (lat.present) {
      map['lat'] = Variable<double>(lat.value);
    }
    if (lon.present) {
      map['lon'] = Variable<double>(lon.value);
    }
    if (services.present) {
      map['services'] = Variable<String>(services.value);
    }
    if (isFree.present) {
      map['is_free'] = Variable<bool>(isFree.value);
    }
    if (heightBarrierCm.present) {
      map['height_barrier_cm'] = Variable<int>(heightBarrierCm.value);
    }
    if (lastConfirmedAt.present) {
      map['last_confirmed_at'] = Variable<DateTime>(lastConfirmedAt.value);
    }
    if (confirmations.present) {
      map['confirmations'] = Variable<int>(confirmations.value);
    }
    if (blockedAt.present) {
      map['blocked_at'] = Variable<DateTime>(blockedAt.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (licence.present) {
      map['licence'] = Variable<String>(licence.value);
    }
    if (attributes.present) {
      map['attributes'] = Variable<String>(attributes.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ServicePointsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('kind: $kind, ')
          ..write('lat: $lat, ')
          ..write('lon: $lon, ')
          ..write('services: $services, ')
          ..write('isFree: $isFree, ')
          ..write('heightBarrierCm: $heightBarrierCm, ')
          ..write('lastConfirmedAt: $lastConfirmedAt, ')
          ..write('confirmations: $confirmations, ')
          ..write('blockedAt: $blockedAt, ')
          ..write('source: $source, ')
          ..write('licence: $licence, ')
          ..write('attributes: $attributes, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ServiceReportsTable extends ServiceReports
    with TableInfo<$ServiceReportsTable, ServiceReportRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ServiceReportsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    clientDefault: newId,
  );
  static const VerificationMeta _servicePointIdMeta = const VerificationMeta(
    'servicePointId',
  );
  @override
  late final GeneratedColumn<String> servicePointId = GeneratedColumn<String>(
    'service_point_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES service_points (id)',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<ReportVerdict, String> verdict =
      GeneratedColumn<String>(
        'verdict',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<ReportVerdict>($ServiceReportsTable.$converterverdict);
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dedupeKeyMeta = const VerificationMeta(
    'dedupeKey',
  );
  @override
  late final GeneratedColumn<String> dedupeKey = GeneratedColumn<String>(
    'dedupe_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _photoPathMeta = const VerificationMeta(
    'photoPath',
  );
  @override
  late final GeneratedColumn<String> photoPath = GeneratedColumn<String>(
    'photo_path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _screenedAtMeta = const VerificationMeta(
    'screenedAt',
  );
  @override
  late final GeneratedColumn<DateTime> screenedAt = GeneratedColumn<DateTime>(
    'screened_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _occurredAtMeta = const VerificationMeta(
    'occurredAt',
  );
  @override
  late final GeneratedColumn<DateTime> occurredAt = GeneratedColumn<DateTime>(
    'occurred_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _syncedAtMeta = const VerificationMeta(
    'syncedAt',
  );
  @override
  late final GeneratedColumn<DateTime> syncedAt = GeneratedColumn<DateTime>(
    'synced_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    servicePointId,
    verdict,
    note,
    dedupeKey,
    photoPath,
    screenedAt,
    occurredAt,
    syncedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'service_reports';
  @override
  VerificationContext validateIntegrity(
    Insertable<ServiceReportRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('service_point_id')) {
      context.handle(
        _servicePointIdMeta,
        servicePointId.isAcceptableOrUnknown(
          data['service_point_id']!,
          _servicePointIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_servicePointIdMeta);
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    if (data.containsKey('dedupe_key')) {
      context.handle(
        _dedupeKeyMeta,
        dedupeKey.isAcceptableOrUnknown(data['dedupe_key']!, _dedupeKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_dedupeKeyMeta);
    }
    if (data.containsKey('photo_path')) {
      context.handle(
        _photoPathMeta,
        photoPath.isAcceptableOrUnknown(data['photo_path']!, _photoPathMeta),
      );
    }
    if (data.containsKey('screened_at')) {
      context.handle(
        _screenedAtMeta,
        screenedAt.isAcceptableOrUnknown(data['screened_at']!, _screenedAtMeta),
      );
    }
    if (data.containsKey('occurred_at')) {
      context.handle(
        _occurredAtMeta,
        occurredAt.isAcceptableOrUnknown(data['occurred_at']!, _occurredAtMeta),
      );
    } else if (isInserting) {
      context.missing(_occurredAtMeta);
    }
    if (data.containsKey('synced_at')) {
      context.handle(
        _syncedAtMeta,
        syncedAt.isAcceptableOrUnknown(data['synced_at']!, _syncedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ServiceReportRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ServiceReportRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      servicePointId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}service_point_id'],
      )!,
      verdict: $ServiceReportsTable.$converterverdict.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}verdict'],
        )!,
      ),
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
      dedupeKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}dedupe_key'],
      )!,
      photoPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}photo_path'],
      ),
      screenedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}screened_at'],
      ),
      occurredAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}occurred_at'],
      )!,
      syncedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}synced_at'],
      ),
    );
  }

  @override
  $ServiceReportsTable createAlias(String alias) {
    return $ServiceReportsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<ReportVerdict, String, String> $converterverdict =
      const EnumNameConverter<ReportVerdict>(ReportVerdict.values);
}

class ServiceReportRow extends DataClass
    implements Insertable<ServiceReportRow> {
  final String id;
  final String servicePointId;
  final ReportVerdict verdict;
  final String? note;

  /// `<pointId>:<verdict>:<yyyy-mm-dd>`, unique.
  ///
  /// This is what makes Confirm safe offline. Tapping it four times in a tunnel
  /// writes one row, and replaying an outbox that was never acknowledged writes
  /// none — the constraint does the dedupe, so no code path has to remember to.
  /// A day bucket rather than a lifetime one because confirming the same tap
  /// again next month is new information.
  final String dedupeKey;

  /// Local path to the attached photo, or null. Never a URL: nothing here has
  /// ever been uploaded.
  final String? photoPath;

  /// Set only by a server that has screened [photoPath]'s image. Always null
  /// locally.
  final DateTime? screenedAt;
  final DateTime occurredAt;
  final DateTime? syncedAt;
  const ServiceReportRow({
    required this.id,
    required this.servicePointId,
    required this.verdict,
    this.note,
    required this.dedupeKey,
    this.photoPath,
    this.screenedAt,
    required this.occurredAt,
    this.syncedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['service_point_id'] = Variable<String>(servicePointId);
    {
      map['verdict'] = Variable<String>(
        $ServiceReportsTable.$converterverdict.toSql(verdict),
      );
    }
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    map['dedupe_key'] = Variable<String>(dedupeKey);
    if (!nullToAbsent || photoPath != null) {
      map['photo_path'] = Variable<String>(photoPath);
    }
    if (!nullToAbsent || screenedAt != null) {
      map['screened_at'] = Variable<DateTime>(screenedAt);
    }
    map['occurred_at'] = Variable<DateTime>(occurredAt);
    if (!nullToAbsent || syncedAt != null) {
      map['synced_at'] = Variable<DateTime>(syncedAt);
    }
    return map;
  }

  ServiceReportsCompanion toCompanion(bool nullToAbsent) {
    return ServiceReportsCompanion(
      id: Value(id),
      servicePointId: Value(servicePointId),
      verdict: Value(verdict),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      dedupeKey: Value(dedupeKey),
      photoPath: photoPath == null && nullToAbsent
          ? const Value.absent()
          : Value(photoPath),
      screenedAt: screenedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(screenedAt),
      occurredAt: Value(occurredAt),
      syncedAt: syncedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(syncedAt),
    );
  }

  factory ServiceReportRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ServiceReportRow(
      id: serializer.fromJson<String>(json['id']),
      servicePointId: serializer.fromJson<String>(json['servicePointId']),
      verdict: $ServiceReportsTable.$converterverdict.fromJson(
        serializer.fromJson<String>(json['verdict']),
      ),
      note: serializer.fromJson<String?>(json['note']),
      dedupeKey: serializer.fromJson<String>(json['dedupeKey']),
      photoPath: serializer.fromJson<String?>(json['photoPath']),
      screenedAt: serializer.fromJson<DateTime?>(json['screenedAt']),
      occurredAt: serializer.fromJson<DateTime>(json['occurredAt']),
      syncedAt: serializer.fromJson<DateTime?>(json['syncedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'servicePointId': serializer.toJson<String>(servicePointId),
      'verdict': serializer.toJson<String>(
        $ServiceReportsTable.$converterverdict.toJson(verdict),
      ),
      'note': serializer.toJson<String?>(note),
      'dedupeKey': serializer.toJson<String>(dedupeKey),
      'photoPath': serializer.toJson<String?>(photoPath),
      'screenedAt': serializer.toJson<DateTime?>(screenedAt),
      'occurredAt': serializer.toJson<DateTime>(occurredAt),
      'syncedAt': serializer.toJson<DateTime?>(syncedAt),
    };
  }

  ServiceReportRow copyWith({
    String? id,
    String? servicePointId,
    ReportVerdict? verdict,
    Value<String?> note = const Value.absent(),
    String? dedupeKey,
    Value<String?> photoPath = const Value.absent(),
    Value<DateTime?> screenedAt = const Value.absent(),
    DateTime? occurredAt,
    Value<DateTime?> syncedAt = const Value.absent(),
  }) => ServiceReportRow(
    id: id ?? this.id,
    servicePointId: servicePointId ?? this.servicePointId,
    verdict: verdict ?? this.verdict,
    note: note.present ? note.value : this.note,
    dedupeKey: dedupeKey ?? this.dedupeKey,
    photoPath: photoPath.present ? photoPath.value : this.photoPath,
    screenedAt: screenedAt.present ? screenedAt.value : this.screenedAt,
    occurredAt: occurredAt ?? this.occurredAt,
    syncedAt: syncedAt.present ? syncedAt.value : this.syncedAt,
  );
  ServiceReportRow copyWithCompanion(ServiceReportsCompanion data) {
    return ServiceReportRow(
      id: data.id.present ? data.id.value : this.id,
      servicePointId: data.servicePointId.present
          ? data.servicePointId.value
          : this.servicePointId,
      verdict: data.verdict.present ? data.verdict.value : this.verdict,
      note: data.note.present ? data.note.value : this.note,
      dedupeKey: data.dedupeKey.present ? data.dedupeKey.value : this.dedupeKey,
      photoPath: data.photoPath.present ? data.photoPath.value : this.photoPath,
      screenedAt: data.screenedAt.present
          ? data.screenedAt.value
          : this.screenedAt,
      occurredAt: data.occurredAt.present
          ? data.occurredAt.value
          : this.occurredAt,
      syncedAt: data.syncedAt.present ? data.syncedAt.value : this.syncedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ServiceReportRow(')
          ..write('id: $id, ')
          ..write('servicePointId: $servicePointId, ')
          ..write('verdict: $verdict, ')
          ..write('note: $note, ')
          ..write('dedupeKey: $dedupeKey, ')
          ..write('photoPath: $photoPath, ')
          ..write('screenedAt: $screenedAt, ')
          ..write('occurredAt: $occurredAt, ')
          ..write('syncedAt: $syncedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    servicePointId,
    verdict,
    note,
    dedupeKey,
    photoPath,
    screenedAt,
    occurredAt,
    syncedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ServiceReportRow &&
          other.id == this.id &&
          other.servicePointId == this.servicePointId &&
          other.verdict == this.verdict &&
          other.note == this.note &&
          other.dedupeKey == this.dedupeKey &&
          other.photoPath == this.photoPath &&
          other.screenedAt == this.screenedAt &&
          other.occurredAt == this.occurredAt &&
          other.syncedAt == this.syncedAt);
}

class ServiceReportsCompanion extends UpdateCompanion<ServiceReportRow> {
  final Value<String> id;
  final Value<String> servicePointId;
  final Value<ReportVerdict> verdict;
  final Value<String?> note;
  final Value<String> dedupeKey;
  final Value<String?> photoPath;
  final Value<DateTime?> screenedAt;
  final Value<DateTime> occurredAt;
  final Value<DateTime?> syncedAt;
  final Value<int> rowid;
  const ServiceReportsCompanion({
    this.id = const Value.absent(),
    this.servicePointId = const Value.absent(),
    this.verdict = const Value.absent(),
    this.note = const Value.absent(),
    this.dedupeKey = const Value.absent(),
    this.photoPath = const Value.absent(),
    this.screenedAt = const Value.absent(),
    this.occurredAt = const Value.absent(),
    this.syncedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ServiceReportsCompanion.insert({
    this.id = const Value.absent(),
    required String servicePointId,
    required ReportVerdict verdict,
    this.note = const Value.absent(),
    required String dedupeKey,
    this.photoPath = const Value.absent(),
    this.screenedAt = const Value.absent(),
    required DateTime occurredAt,
    this.syncedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : servicePointId = Value(servicePointId),
       verdict = Value(verdict),
       dedupeKey = Value(dedupeKey),
       occurredAt = Value(occurredAt);
  static Insertable<ServiceReportRow> custom({
    Expression<String>? id,
    Expression<String>? servicePointId,
    Expression<String>? verdict,
    Expression<String>? note,
    Expression<String>? dedupeKey,
    Expression<String>? photoPath,
    Expression<DateTime>? screenedAt,
    Expression<DateTime>? occurredAt,
    Expression<DateTime>? syncedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (servicePointId != null) 'service_point_id': servicePointId,
      if (verdict != null) 'verdict': verdict,
      if (note != null) 'note': note,
      if (dedupeKey != null) 'dedupe_key': dedupeKey,
      if (photoPath != null) 'photo_path': photoPath,
      if (screenedAt != null) 'screened_at': screenedAt,
      if (occurredAt != null) 'occurred_at': occurredAt,
      if (syncedAt != null) 'synced_at': syncedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ServiceReportsCompanion copyWith({
    Value<String>? id,
    Value<String>? servicePointId,
    Value<ReportVerdict>? verdict,
    Value<String?>? note,
    Value<String>? dedupeKey,
    Value<String?>? photoPath,
    Value<DateTime?>? screenedAt,
    Value<DateTime>? occurredAt,
    Value<DateTime?>? syncedAt,
    Value<int>? rowid,
  }) {
    return ServiceReportsCompanion(
      id: id ?? this.id,
      servicePointId: servicePointId ?? this.servicePointId,
      verdict: verdict ?? this.verdict,
      note: note ?? this.note,
      dedupeKey: dedupeKey ?? this.dedupeKey,
      photoPath: photoPath ?? this.photoPath,
      screenedAt: screenedAt ?? this.screenedAt,
      occurredAt: occurredAt ?? this.occurredAt,
      syncedAt: syncedAt ?? this.syncedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (servicePointId.present) {
      map['service_point_id'] = Variable<String>(servicePointId.value);
    }
    if (verdict.present) {
      map['verdict'] = Variable<String>(
        $ServiceReportsTable.$converterverdict.toSql(verdict.value),
      );
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (dedupeKey.present) {
      map['dedupe_key'] = Variable<String>(dedupeKey.value);
    }
    if (photoPath.present) {
      map['photo_path'] = Variable<String>(photoPath.value);
    }
    if (screenedAt.present) {
      map['screened_at'] = Variable<DateTime>(screenedAt.value);
    }
    if (occurredAt.present) {
      map['occurred_at'] = Variable<DateTime>(occurredAt.value);
    }
    if (syncedAt.present) {
      map['synced_at'] = Variable<DateTime>(syncedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ServiceReportsCompanion(')
          ..write('id: $id, ')
          ..write('servicePointId: $servicePointId, ')
          ..write('verdict: $verdict, ')
          ..write('note: $note, ')
          ..write('dedupeKey: $dedupeKey, ')
          ..write('photoPath: $photoPath, ')
          ..write('screenedAt: $screenedAt, ')
          ..write('occurredAt: $occurredAt, ')
          ..write('syncedAt: $syncedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MapRegionsTable extends MapRegions
    with TableInfo<$MapRegionsTable, MapRegionRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MapRegionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    clientDefault: newId,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _minLatMeta = const VerificationMeta('minLat');
  @override
  late final GeneratedColumn<double> minLat = GeneratedColumn<double>(
    'min_lat',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _minLonMeta = const VerificationMeta('minLon');
  @override
  late final GeneratedColumn<double> minLon = GeneratedColumn<double>(
    'min_lon',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _maxLatMeta = const VerificationMeta('maxLat');
  @override
  late final GeneratedColumn<double> maxLat = GeneratedColumn<double>(
    'max_lat',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _maxLonMeta = const VerificationMeta('maxLon');
  @override
  late final GeneratedColumn<double> maxLon = GeneratedColumn<double>(
    'max_lon',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _minZoomMeta = const VerificationMeta(
    'minZoom',
  );
  @override
  late final GeneratedColumn<int> minZoom = GeneratedColumn<int>(
    'min_zoom',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(5),
  );
  static const VerificationMeta _maxZoomMeta = const VerificationMeta(
    'maxZoom',
  );
  @override
  late final GeneratedColumn<int> maxZoom = GeneratedColumn<int>(
    'max_zoom',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(14),
  );
  static const VerificationMeta _tileRegionIdMeta = const VerificationMeta(
    'tileRegionId',
  );
  @override
  late final GeneratedColumn<int> tileRegionId = GeneratedColumn<int>(
    'tile_region_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _estimatedBytesMeta = const VerificationMeta(
    'estimatedBytes',
  );
  @override
  late final GeneratedColumn<int> estimatedBytes = GeneratedColumn<int>(
    'estimated_bytes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _actualBytesMeta = const VerificationMeta(
    'actualBytes',
  );
  @override
  late final GeneratedColumn<int> actualBytes = GeneratedColumn<int>(
    'actual_bytes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _pointCountMeta = const VerificationMeta(
    'pointCount',
  );
  @override
  late final GeneratedColumn<int> pointCount = GeneratedColumn<int>(
    'point_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _downloadedAtMeta = const VerificationMeta(
    'downloadedAt',
  );
  @override
  late final GeneratedColumn<DateTime> downloadedAt = GeneratedColumn<DateTime>(
    'downloaded_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastUsedAtMeta = const VerificationMeta(
    'lastUsedAt',
  );
  @override
  late final GeneratedColumn<DateTime> lastUsedAt = GeneratedColumn<DateTime>(
    'last_used_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    minLat,
    minLon,
    maxLat,
    maxLon,
    minZoom,
    maxZoom,
    tileRegionId,
    estimatedBytes,
    actualBytes,
    pointCount,
    downloadedAt,
    lastUsedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'map_regions';
  @override
  VerificationContext validateIntegrity(
    Insertable<MapRegionRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('min_lat')) {
      context.handle(
        _minLatMeta,
        minLat.isAcceptableOrUnknown(data['min_lat']!, _minLatMeta),
      );
    } else if (isInserting) {
      context.missing(_minLatMeta);
    }
    if (data.containsKey('min_lon')) {
      context.handle(
        _minLonMeta,
        minLon.isAcceptableOrUnknown(data['min_lon']!, _minLonMeta),
      );
    } else if (isInserting) {
      context.missing(_minLonMeta);
    }
    if (data.containsKey('max_lat')) {
      context.handle(
        _maxLatMeta,
        maxLat.isAcceptableOrUnknown(data['max_lat']!, _maxLatMeta),
      );
    } else if (isInserting) {
      context.missing(_maxLatMeta);
    }
    if (data.containsKey('max_lon')) {
      context.handle(
        _maxLonMeta,
        maxLon.isAcceptableOrUnknown(data['max_lon']!, _maxLonMeta),
      );
    } else if (isInserting) {
      context.missing(_maxLonMeta);
    }
    if (data.containsKey('min_zoom')) {
      context.handle(
        _minZoomMeta,
        minZoom.isAcceptableOrUnknown(data['min_zoom']!, _minZoomMeta),
      );
    }
    if (data.containsKey('max_zoom')) {
      context.handle(
        _maxZoomMeta,
        maxZoom.isAcceptableOrUnknown(data['max_zoom']!, _maxZoomMeta),
      );
    }
    if (data.containsKey('tile_region_id')) {
      context.handle(
        _tileRegionIdMeta,
        tileRegionId.isAcceptableOrUnknown(
          data['tile_region_id']!,
          _tileRegionIdMeta,
        ),
      );
    }
    if (data.containsKey('estimated_bytes')) {
      context.handle(
        _estimatedBytesMeta,
        estimatedBytes.isAcceptableOrUnknown(
          data['estimated_bytes']!,
          _estimatedBytesMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_estimatedBytesMeta);
    }
    if (data.containsKey('actual_bytes')) {
      context.handle(
        _actualBytesMeta,
        actualBytes.isAcceptableOrUnknown(
          data['actual_bytes']!,
          _actualBytesMeta,
        ),
      );
    }
    if (data.containsKey('point_count')) {
      context.handle(
        _pointCountMeta,
        pointCount.isAcceptableOrUnknown(data['point_count']!, _pointCountMeta),
      );
    }
    if (data.containsKey('downloaded_at')) {
      context.handle(
        _downloadedAtMeta,
        downloadedAt.isAcceptableOrUnknown(
          data['downloaded_at']!,
          _downloadedAtMeta,
        ),
      );
    }
    if (data.containsKey('last_used_at')) {
      context.handle(
        _lastUsedAtMeta,
        lastUsedAt.isAcceptableOrUnknown(
          data['last_used_at']!,
          _lastUsedAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_lastUsedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  MapRegionRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MapRegionRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      minLat: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}min_lat'],
      )!,
      minLon: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}min_lon'],
      )!,
      maxLat: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}max_lat'],
      )!,
      maxLon: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}max_lon'],
      )!,
      minZoom: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}min_zoom'],
      )!,
      maxZoom: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}max_zoom'],
      )!,
      tileRegionId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}tile_region_id'],
      ),
      estimatedBytes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}estimated_bytes'],
      )!,
      actualBytes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}actual_bytes'],
      )!,
      pointCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}point_count'],
      )!,
      downloadedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}downloaded_at'],
      ),
      lastUsedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_used_at'],
      )!,
    );
  }

  @override
  $MapRegionsTable createAlias(String alias) {
    return $MapRegionsTable(attachedDatabase, alias);
  }
}

class MapRegionRow extends DataClass implements Insertable<MapRegionRow> {
  final String id;

  /// What the user called it, or the place name we guessed.
  final String name;
  final double minLat;
  final double minLon;
  final double maxLat;
  final double maxLon;
  final int minZoom;
  final int maxZoom;

  /// MapLibre's own id for the downloaded tile pack, or null if the tile half
  /// has not completed. The two halves are tracked separately on purpose: a
  /// region whose points arrived but whose tiles did not is still useful, and
  /// still has to be deletable.
  final int? tileRegionId;

  /// What we told the user it would cost, and what it actually cost. Both, so
  /// the estimator can be checked against reality rather than trusted.
  final int estimatedBytes;
  final int actualBytes;
  final int pointCount;
  final DateTime? downloadedAt;

  /// Last time the map was shown inside this region. The eviction sort key.
  final DateTime lastUsedAt;
  const MapRegionRow({
    required this.id,
    required this.name,
    required this.minLat,
    required this.minLon,
    required this.maxLat,
    required this.maxLon,
    required this.minZoom,
    required this.maxZoom,
    this.tileRegionId,
    required this.estimatedBytes,
    required this.actualBytes,
    required this.pointCount,
    this.downloadedAt,
    required this.lastUsedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['min_lat'] = Variable<double>(minLat);
    map['min_lon'] = Variable<double>(minLon);
    map['max_lat'] = Variable<double>(maxLat);
    map['max_lon'] = Variable<double>(maxLon);
    map['min_zoom'] = Variable<int>(minZoom);
    map['max_zoom'] = Variable<int>(maxZoom);
    if (!nullToAbsent || tileRegionId != null) {
      map['tile_region_id'] = Variable<int>(tileRegionId);
    }
    map['estimated_bytes'] = Variable<int>(estimatedBytes);
    map['actual_bytes'] = Variable<int>(actualBytes);
    map['point_count'] = Variable<int>(pointCount);
    if (!nullToAbsent || downloadedAt != null) {
      map['downloaded_at'] = Variable<DateTime>(downloadedAt);
    }
    map['last_used_at'] = Variable<DateTime>(lastUsedAt);
    return map;
  }

  MapRegionsCompanion toCompanion(bool nullToAbsent) {
    return MapRegionsCompanion(
      id: Value(id),
      name: Value(name),
      minLat: Value(minLat),
      minLon: Value(minLon),
      maxLat: Value(maxLat),
      maxLon: Value(maxLon),
      minZoom: Value(minZoom),
      maxZoom: Value(maxZoom),
      tileRegionId: tileRegionId == null && nullToAbsent
          ? const Value.absent()
          : Value(tileRegionId),
      estimatedBytes: Value(estimatedBytes),
      actualBytes: Value(actualBytes),
      pointCount: Value(pointCount),
      downloadedAt: downloadedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(downloadedAt),
      lastUsedAt: Value(lastUsedAt),
    );
  }

  factory MapRegionRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MapRegionRow(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      minLat: serializer.fromJson<double>(json['minLat']),
      minLon: serializer.fromJson<double>(json['minLon']),
      maxLat: serializer.fromJson<double>(json['maxLat']),
      maxLon: serializer.fromJson<double>(json['maxLon']),
      minZoom: serializer.fromJson<int>(json['minZoom']),
      maxZoom: serializer.fromJson<int>(json['maxZoom']),
      tileRegionId: serializer.fromJson<int?>(json['tileRegionId']),
      estimatedBytes: serializer.fromJson<int>(json['estimatedBytes']),
      actualBytes: serializer.fromJson<int>(json['actualBytes']),
      pointCount: serializer.fromJson<int>(json['pointCount']),
      downloadedAt: serializer.fromJson<DateTime?>(json['downloadedAt']),
      lastUsedAt: serializer.fromJson<DateTime>(json['lastUsedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'minLat': serializer.toJson<double>(minLat),
      'minLon': serializer.toJson<double>(minLon),
      'maxLat': serializer.toJson<double>(maxLat),
      'maxLon': serializer.toJson<double>(maxLon),
      'minZoom': serializer.toJson<int>(minZoom),
      'maxZoom': serializer.toJson<int>(maxZoom),
      'tileRegionId': serializer.toJson<int?>(tileRegionId),
      'estimatedBytes': serializer.toJson<int>(estimatedBytes),
      'actualBytes': serializer.toJson<int>(actualBytes),
      'pointCount': serializer.toJson<int>(pointCount),
      'downloadedAt': serializer.toJson<DateTime?>(downloadedAt),
      'lastUsedAt': serializer.toJson<DateTime>(lastUsedAt),
    };
  }

  MapRegionRow copyWith({
    String? id,
    String? name,
    double? minLat,
    double? minLon,
    double? maxLat,
    double? maxLon,
    int? minZoom,
    int? maxZoom,
    Value<int?> tileRegionId = const Value.absent(),
    int? estimatedBytes,
    int? actualBytes,
    int? pointCount,
    Value<DateTime?> downloadedAt = const Value.absent(),
    DateTime? lastUsedAt,
  }) => MapRegionRow(
    id: id ?? this.id,
    name: name ?? this.name,
    minLat: minLat ?? this.minLat,
    minLon: minLon ?? this.minLon,
    maxLat: maxLat ?? this.maxLat,
    maxLon: maxLon ?? this.maxLon,
    minZoom: minZoom ?? this.minZoom,
    maxZoom: maxZoom ?? this.maxZoom,
    tileRegionId: tileRegionId.present ? tileRegionId.value : this.tileRegionId,
    estimatedBytes: estimatedBytes ?? this.estimatedBytes,
    actualBytes: actualBytes ?? this.actualBytes,
    pointCount: pointCount ?? this.pointCount,
    downloadedAt: downloadedAt.present ? downloadedAt.value : this.downloadedAt,
    lastUsedAt: lastUsedAt ?? this.lastUsedAt,
  );
  MapRegionRow copyWithCompanion(MapRegionsCompanion data) {
    return MapRegionRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      minLat: data.minLat.present ? data.minLat.value : this.minLat,
      minLon: data.minLon.present ? data.minLon.value : this.minLon,
      maxLat: data.maxLat.present ? data.maxLat.value : this.maxLat,
      maxLon: data.maxLon.present ? data.maxLon.value : this.maxLon,
      minZoom: data.minZoom.present ? data.minZoom.value : this.minZoom,
      maxZoom: data.maxZoom.present ? data.maxZoom.value : this.maxZoom,
      tileRegionId: data.tileRegionId.present
          ? data.tileRegionId.value
          : this.tileRegionId,
      estimatedBytes: data.estimatedBytes.present
          ? data.estimatedBytes.value
          : this.estimatedBytes,
      actualBytes: data.actualBytes.present
          ? data.actualBytes.value
          : this.actualBytes,
      pointCount: data.pointCount.present
          ? data.pointCount.value
          : this.pointCount,
      downloadedAt: data.downloadedAt.present
          ? data.downloadedAt.value
          : this.downloadedAt,
      lastUsedAt: data.lastUsedAt.present
          ? data.lastUsedAt.value
          : this.lastUsedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MapRegionRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('minLat: $minLat, ')
          ..write('minLon: $minLon, ')
          ..write('maxLat: $maxLat, ')
          ..write('maxLon: $maxLon, ')
          ..write('minZoom: $minZoom, ')
          ..write('maxZoom: $maxZoom, ')
          ..write('tileRegionId: $tileRegionId, ')
          ..write('estimatedBytes: $estimatedBytes, ')
          ..write('actualBytes: $actualBytes, ')
          ..write('pointCount: $pointCount, ')
          ..write('downloadedAt: $downloadedAt, ')
          ..write('lastUsedAt: $lastUsedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    minLat,
    minLon,
    maxLat,
    maxLon,
    minZoom,
    maxZoom,
    tileRegionId,
    estimatedBytes,
    actualBytes,
    pointCount,
    downloadedAt,
    lastUsedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MapRegionRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.minLat == this.minLat &&
          other.minLon == this.minLon &&
          other.maxLat == this.maxLat &&
          other.maxLon == this.maxLon &&
          other.minZoom == this.minZoom &&
          other.maxZoom == this.maxZoom &&
          other.tileRegionId == this.tileRegionId &&
          other.estimatedBytes == this.estimatedBytes &&
          other.actualBytes == this.actualBytes &&
          other.pointCount == this.pointCount &&
          other.downloadedAt == this.downloadedAt &&
          other.lastUsedAt == this.lastUsedAt);
}

class MapRegionsCompanion extends UpdateCompanion<MapRegionRow> {
  final Value<String> id;
  final Value<String> name;
  final Value<double> minLat;
  final Value<double> minLon;
  final Value<double> maxLat;
  final Value<double> maxLon;
  final Value<int> minZoom;
  final Value<int> maxZoom;
  final Value<int?> tileRegionId;
  final Value<int> estimatedBytes;
  final Value<int> actualBytes;
  final Value<int> pointCount;
  final Value<DateTime?> downloadedAt;
  final Value<DateTime> lastUsedAt;
  final Value<int> rowid;
  const MapRegionsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.minLat = const Value.absent(),
    this.minLon = const Value.absent(),
    this.maxLat = const Value.absent(),
    this.maxLon = const Value.absent(),
    this.minZoom = const Value.absent(),
    this.maxZoom = const Value.absent(),
    this.tileRegionId = const Value.absent(),
    this.estimatedBytes = const Value.absent(),
    this.actualBytes = const Value.absent(),
    this.pointCount = const Value.absent(),
    this.downloadedAt = const Value.absent(),
    this.lastUsedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MapRegionsCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    required double minLat,
    required double minLon,
    required double maxLat,
    required double maxLon,
    this.minZoom = const Value.absent(),
    this.maxZoom = const Value.absent(),
    this.tileRegionId = const Value.absent(),
    required int estimatedBytes,
    this.actualBytes = const Value.absent(),
    this.pointCount = const Value.absent(),
    this.downloadedAt = const Value.absent(),
    required DateTime lastUsedAt,
    this.rowid = const Value.absent(),
  }) : name = Value(name),
       minLat = Value(minLat),
       minLon = Value(minLon),
       maxLat = Value(maxLat),
       maxLon = Value(maxLon),
       estimatedBytes = Value(estimatedBytes),
       lastUsedAt = Value(lastUsedAt);
  static Insertable<MapRegionRow> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<double>? minLat,
    Expression<double>? minLon,
    Expression<double>? maxLat,
    Expression<double>? maxLon,
    Expression<int>? minZoom,
    Expression<int>? maxZoom,
    Expression<int>? tileRegionId,
    Expression<int>? estimatedBytes,
    Expression<int>? actualBytes,
    Expression<int>? pointCount,
    Expression<DateTime>? downloadedAt,
    Expression<DateTime>? lastUsedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (minLat != null) 'min_lat': minLat,
      if (minLon != null) 'min_lon': minLon,
      if (maxLat != null) 'max_lat': maxLat,
      if (maxLon != null) 'max_lon': maxLon,
      if (minZoom != null) 'min_zoom': minZoom,
      if (maxZoom != null) 'max_zoom': maxZoom,
      if (tileRegionId != null) 'tile_region_id': tileRegionId,
      if (estimatedBytes != null) 'estimated_bytes': estimatedBytes,
      if (actualBytes != null) 'actual_bytes': actualBytes,
      if (pointCount != null) 'point_count': pointCount,
      if (downloadedAt != null) 'downloaded_at': downloadedAt,
      if (lastUsedAt != null) 'last_used_at': lastUsedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MapRegionsCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<double>? minLat,
    Value<double>? minLon,
    Value<double>? maxLat,
    Value<double>? maxLon,
    Value<int>? minZoom,
    Value<int>? maxZoom,
    Value<int?>? tileRegionId,
    Value<int>? estimatedBytes,
    Value<int>? actualBytes,
    Value<int>? pointCount,
    Value<DateTime?>? downloadedAt,
    Value<DateTime>? lastUsedAt,
    Value<int>? rowid,
  }) {
    return MapRegionsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      minLat: minLat ?? this.minLat,
      minLon: minLon ?? this.minLon,
      maxLat: maxLat ?? this.maxLat,
      maxLon: maxLon ?? this.maxLon,
      minZoom: minZoom ?? this.minZoom,
      maxZoom: maxZoom ?? this.maxZoom,
      tileRegionId: tileRegionId ?? this.tileRegionId,
      estimatedBytes: estimatedBytes ?? this.estimatedBytes,
      actualBytes: actualBytes ?? this.actualBytes,
      pointCount: pointCount ?? this.pointCount,
      downloadedAt: downloadedAt ?? this.downloadedAt,
      lastUsedAt: lastUsedAt ?? this.lastUsedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (minLat.present) {
      map['min_lat'] = Variable<double>(minLat.value);
    }
    if (minLon.present) {
      map['min_lon'] = Variable<double>(minLon.value);
    }
    if (maxLat.present) {
      map['max_lat'] = Variable<double>(maxLat.value);
    }
    if (maxLon.present) {
      map['max_lon'] = Variable<double>(maxLon.value);
    }
    if (minZoom.present) {
      map['min_zoom'] = Variable<int>(minZoom.value);
    }
    if (maxZoom.present) {
      map['max_zoom'] = Variable<int>(maxZoom.value);
    }
    if (tileRegionId.present) {
      map['tile_region_id'] = Variable<int>(tileRegionId.value);
    }
    if (estimatedBytes.present) {
      map['estimated_bytes'] = Variable<int>(estimatedBytes.value);
    }
    if (actualBytes.present) {
      map['actual_bytes'] = Variable<int>(actualBytes.value);
    }
    if (pointCount.present) {
      map['point_count'] = Variable<int>(pointCount.value);
    }
    if (downloadedAt.present) {
      map['downloaded_at'] = Variable<DateTime>(downloadedAt.value);
    }
    if (lastUsedAt.present) {
      map['last_used_at'] = Variable<DateTime>(lastUsedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MapRegionsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('minLat: $minLat, ')
          ..write('minLon: $minLon, ')
          ..write('maxLat: $maxLat, ')
          ..write('maxLon: $maxLon, ')
          ..write('minZoom: $minZoom, ')
          ..write('maxZoom: $maxZoom, ')
          ..write('tileRegionId: $tileRegionId, ')
          ..write('estimatedBytes: $estimatedBytes, ')
          ..write('actualBytes: $actualBytes, ')
          ..write('pointCount: $pointCount, ')
          ..write('downloadedAt: $downloadedAt, ')
          ..write('lastUsedAt: $lastUsedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ForecastCacheTable extends ForecastCache
    with TableInfo<$ForecastCacheTable, ForecastCacheRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ForecastCacheTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _cellMeta = const VerificationMeta('cell');
  @override
  late final GeneratedColumn<String> cell = GeneratedColumn<String>(
    'cell',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dayMeta = const VerificationMeta('day');
  @override
  late final GeneratedColumn<DateTime> day = GeneratedColumn<DateTime>(
    'day',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payloadMeta = const VerificationMeta(
    'payload',
  );
  @override
  late final GeneratedColumn<String> payload = GeneratedColumn<String>(
    'payload',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fetchedAtMeta = const VerificationMeta(
    'fetchedAt',
  );
  @override
  late final GeneratedColumn<DateTime> fetchedAt = GeneratedColumn<DateTime>(
    'fetched_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _ttlSecondsMeta = const VerificationMeta(
    'ttlSeconds',
  );
  @override
  late final GeneratedColumn<int> ttlSeconds = GeneratedColumn<int>(
    'ttl_seconds',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(21600),
  );
  @override
  List<GeneratedColumn> get $columns => [
    cell,
    day,
    payload,
    fetchedAt,
    ttlSeconds,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'forecast_cache';
  @override
  VerificationContext validateIntegrity(
    Insertable<ForecastCacheRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('cell')) {
      context.handle(
        _cellMeta,
        cell.isAcceptableOrUnknown(data['cell']!, _cellMeta),
      );
    } else if (isInserting) {
      context.missing(_cellMeta);
    }
    if (data.containsKey('day')) {
      context.handle(
        _dayMeta,
        day.isAcceptableOrUnknown(data['day']!, _dayMeta),
      );
    } else if (isInserting) {
      context.missing(_dayMeta);
    }
    if (data.containsKey('payload')) {
      context.handle(
        _payloadMeta,
        payload.isAcceptableOrUnknown(data['payload']!, _payloadMeta),
      );
    } else if (isInserting) {
      context.missing(_payloadMeta);
    }
    if (data.containsKey('fetched_at')) {
      context.handle(
        _fetchedAtMeta,
        fetchedAt.isAcceptableOrUnknown(data['fetched_at']!, _fetchedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_fetchedAtMeta);
    }
    if (data.containsKey('ttl_seconds')) {
      context.handle(
        _ttlSecondsMeta,
        ttlSeconds.isAcceptableOrUnknown(data['ttl_seconds']!, _ttlSecondsMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {cell, day};
  @override
  ForecastCacheRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ForecastCacheRow(
      cell: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cell'],
      )!,
      day: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}day'],
      )!,
      payload: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload'],
      )!,
      fetchedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}fetched_at'],
      )!,
      ttlSeconds: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}ttl_seconds'],
      )!,
    );
  }

  @override
  $ForecastCacheTable createAlias(String alias) {
    return $ForecastCacheTable(attachedDatabase, alias);
  }
}

class ForecastCacheRow extends DataClass
    implements Insertable<ForecastCacheRow> {
  /// geohash, 5 characters (~5 km).
  final String cell;
  final DateTime day;
  final String payload;
  final DateTime fetchedAt;
  final int ttlSeconds;
  const ForecastCacheRow({
    required this.cell,
    required this.day,
    required this.payload,
    required this.fetchedAt,
    required this.ttlSeconds,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['cell'] = Variable<String>(cell);
    map['day'] = Variable<DateTime>(day);
    map['payload'] = Variable<String>(payload);
    map['fetched_at'] = Variable<DateTime>(fetchedAt);
    map['ttl_seconds'] = Variable<int>(ttlSeconds);
    return map;
  }

  ForecastCacheCompanion toCompanion(bool nullToAbsent) {
    return ForecastCacheCompanion(
      cell: Value(cell),
      day: Value(day),
      payload: Value(payload),
      fetchedAt: Value(fetchedAt),
      ttlSeconds: Value(ttlSeconds),
    );
  }

  factory ForecastCacheRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ForecastCacheRow(
      cell: serializer.fromJson<String>(json['cell']),
      day: serializer.fromJson<DateTime>(json['day']),
      payload: serializer.fromJson<String>(json['payload']),
      fetchedAt: serializer.fromJson<DateTime>(json['fetchedAt']),
      ttlSeconds: serializer.fromJson<int>(json['ttlSeconds']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'cell': serializer.toJson<String>(cell),
      'day': serializer.toJson<DateTime>(day),
      'payload': serializer.toJson<String>(payload),
      'fetchedAt': serializer.toJson<DateTime>(fetchedAt),
      'ttlSeconds': serializer.toJson<int>(ttlSeconds),
    };
  }

  ForecastCacheRow copyWith({
    String? cell,
    DateTime? day,
    String? payload,
    DateTime? fetchedAt,
    int? ttlSeconds,
  }) => ForecastCacheRow(
    cell: cell ?? this.cell,
    day: day ?? this.day,
    payload: payload ?? this.payload,
    fetchedAt: fetchedAt ?? this.fetchedAt,
    ttlSeconds: ttlSeconds ?? this.ttlSeconds,
  );
  ForecastCacheRow copyWithCompanion(ForecastCacheCompanion data) {
    return ForecastCacheRow(
      cell: data.cell.present ? data.cell.value : this.cell,
      day: data.day.present ? data.day.value : this.day,
      payload: data.payload.present ? data.payload.value : this.payload,
      fetchedAt: data.fetchedAt.present ? data.fetchedAt.value : this.fetchedAt,
      ttlSeconds: data.ttlSeconds.present
          ? data.ttlSeconds.value
          : this.ttlSeconds,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ForecastCacheRow(')
          ..write('cell: $cell, ')
          ..write('day: $day, ')
          ..write('payload: $payload, ')
          ..write('fetchedAt: $fetchedAt, ')
          ..write('ttlSeconds: $ttlSeconds')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(cell, day, payload, fetchedAt, ttlSeconds);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ForecastCacheRow &&
          other.cell == this.cell &&
          other.day == this.day &&
          other.payload == this.payload &&
          other.fetchedAt == this.fetchedAt &&
          other.ttlSeconds == this.ttlSeconds);
}

class ForecastCacheCompanion extends UpdateCompanion<ForecastCacheRow> {
  final Value<String> cell;
  final Value<DateTime> day;
  final Value<String> payload;
  final Value<DateTime> fetchedAt;
  final Value<int> ttlSeconds;
  final Value<int> rowid;
  const ForecastCacheCompanion({
    this.cell = const Value.absent(),
    this.day = const Value.absent(),
    this.payload = const Value.absent(),
    this.fetchedAt = const Value.absent(),
    this.ttlSeconds = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ForecastCacheCompanion.insert({
    required String cell,
    required DateTime day,
    required String payload,
    required DateTime fetchedAt,
    this.ttlSeconds = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : cell = Value(cell),
       day = Value(day),
       payload = Value(payload),
       fetchedAt = Value(fetchedAt);
  static Insertable<ForecastCacheRow> custom({
    Expression<String>? cell,
    Expression<DateTime>? day,
    Expression<String>? payload,
    Expression<DateTime>? fetchedAt,
    Expression<int>? ttlSeconds,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (cell != null) 'cell': cell,
      if (day != null) 'day': day,
      if (payload != null) 'payload': payload,
      if (fetchedAt != null) 'fetched_at': fetchedAt,
      if (ttlSeconds != null) 'ttl_seconds': ttlSeconds,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ForecastCacheCompanion copyWith({
    Value<String>? cell,
    Value<DateTime>? day,
    Value<String>? payload,
    Value<DateTime>? fetchedAt,
    Value<int>? ttlSeconds,
    Value<int>? rowid,
  }) {
    return ForecastCacheCompanion(
      cell: cell ?? this.cell,
      day: day ?? this.day,
      payload: payload ?? this.payload,
      fetchedAt: fetchedAt ?? this.fetchedAt,
      ttlSeconds: ttlSeconds ?? this.ttlSeconds,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (cell.present) {
      map['cell'] = Variable<String>(cell.value);
    }
    if (day.present) {
      map['day'] = Variable<DateTime>(day.value);
    }
    if (payload.present) {
      map['payload'] = Variable<String>(payload.value);
    }
    if (fetchedAt.present) {
      map['fetched_at'] = Variable<DateTime>(fetchedAt.value);
    }
    if (ttlSeconds.present) {
      map['ttl_seconds'] = Variable<int>(ttlSeconds.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ForecastCacheCompanion(')
          ..write('cell: $cell, ')
          ..write('day: $day, ')
          ..write('payload: $payload, ')
          ..write('fetchedAt: $fetchedAt, ')
          ..write('ttlSeconds: $ttlSeconds, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $DayContextsTable extends DayContexts
    with TableInfo<$DayContextsTable, DayContextRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DayContextsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _dayMeta = const VerificationMeta('day');
  @override
  late final GeneratedColumn<DateTime> day = GeneratedColumn<DateTime>(
    'day',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DayMode, String> mode =
      GeneratedColumn<String>(
        'mode',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<DayMode>($DayContextsTable.$convertermode);
  static const VerificationMeta _driveHoursMeta = const VerificationMeta(
    'driveHours',
  );
  @override
  late final GeneratedColumn<double> driveHours = GeneratedColumn<double>(
    'drive_hours',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _kilometresMeta = const VerificationMeta(
    'kilometres',
  );
  @override
  late final GeneratedColumn<double> kilometres = GeneratedColumn<double>(
    'kilometres',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fixesMeta = const VerificationMeta('fixes');
  @override
  late final GeneratedColumn<int> fixes = GeneratedColumn<int>(
    'fixes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _confidenceMeta = const VerificationMeta(
    'confidence',
  );
  @override
  late final GeneratedColumn<double> confidence = GeneratedColumn<double>(
    'confidence',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _provenanceMeta = const VerificationMeta(
    'provenance',
  );
  @override
  late final GeneratedColumn<String> provenance = GeneratedColumn<String>(
    'provenance',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _anchorLatMeta = const VerificationMeta(
    'anchorLat',
  );
  @override
  late final GeneratedColumn<double> anchorLat = GeneratedColumn<double>(
    'anchor_lat',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _anchorLonMeta = const VerificationMeta(
    'anchorLon',
  );
  @override
  late final GeneratedColumn<double> anchorLon = GeneratedColumn<double>(
    'anchor_lon',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _anchorAtMeta = const VerificationMeta(
    'anchorAt',
  );
  @override
  late final GeneratedColumn<DateTime> anchorAt = GeneratedColumn<DateTime>(
    'anchor_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    day,
    mode,
    driveHours,
    kilometres,
    fixes,
    confidence,
    provenance,
    anchorLat,
    anchorLon,
    anchorAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'day_contexts';
  @override
  VerificationContext validateIntegrity(
    Insertable<DayContextRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('day')) {
      context.handle(
        _dayMeta,
        day.isAcceptableOrUnknown(data['day']!, _dayMeta),
      );
    } else if (isInserting) {
      context.missing(_dayMeta);
    }
    if (data.containsKey('drive_hours')) {
      context.handle(
        _driveHoursMeta,
        driveHours.isAcceptableOrUnknown(data['drive_hours']!, _driveHoursMeta),
      );
    } else if (isInserting) {
      context.missing(_driveHoursMeta);
    }
    if (data.containsKey('kilometres')) {
      context.handle(
        _kilometresMeta,
        kilometres.isAcceptableOrUnknown(data['kilometres']!, _kilometresMeta),
      );
    } else if (isInserting) {
      context.missing(_kilometresMeta);
    }
    if (data.containsKey('fixes')) {
      context.handle(
        _fixesMeta,
        fixes.isAcceptableOrUnknown(data['fixes']!, _fixesMeta),
      );
    }
    if (data.containsKey('confidence')) {
      context.handle(
        _confidenceMeta,
        confidence.isAcceptableOrUnknown(data['confidence']!, _confidenceMeta),
      );
    } else if (isInserting) {
      context.missing(_confidenceMeta);
    }
    if (data.containsKey('provenance')) {
      context.handle(
        _provenanceMeta,
        provenance.isAcceptableOrUnknown(data['provenance']!, _provenanceMeta),
      );
    } else if (isInserting) {
      context.missing(_provenanceMeta);
    }
    if (data.containsKey('anchor_lat')) {
      context.handle(
        _anchorLatMeta,
        anchorLat.isAcceptableOrUnknown(data['anchor_lat']!, _anchorLatMeta),
      );
    }
    if (data.containsKey('anchor_lon')) {
      context.handle(
        _anchorLonMeta,
        anchorLon.isAcceptableOrUnknown(data['anchor_lon']!, _anchorLonMeta),
      );
    }
    if (data.containsKey('anchor_at')) {
      context.handle(
        _anchorAtMeta,
        anchorAt.isAcceptableOrUnknown(data['anchor_at']!, _anchorAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {day};
  @override
  DayContextRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DayContextRow(
      day: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}day'],
      )!,
      mode: $DayContextsTable.$convertermode.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}mode'],
        )!,
      ),
      driveHours: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}drive_hours'],
      )!,
      kilometres: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}kilometres'],
      )!,
      fixes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}fixes'],
      )!,
      confidence: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}confidence'],
      )!,
      provenance: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}provenance'],
      )!,
      anchorLat: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}anchor_lat'],
      ),
      anchorLon: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}anchor_lon'],
      ),
      anchorAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}anchor_at'],
      ),
    );
  }

  @override
  $DayContextsTable createAlias(String alias) {
    return $DayContextsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<DayMode, String, String> $convertermode =
      const EnumNameConverter<DayMode>(DayMode.values);
}

class DayContextRow extends DataClass implements Insertable<DayContextRow> {
  /// UTC midnight. One row per day, so re-classifying today is an upsert.
  final DateTime day;
  final DayMode mode;

  /// Hours the alternator plausibly ran — the term P4 has a coefficient for and
  /// nothing feeding it.
  final double driveHours;
  final double kilometres;

  /// Fixes this day was seen with. Drives [confidence] and accumulates as the
  /// app is opened again.
  final int fixes;

  /// 0..1, from how many fixes the day was seen with. Weighted into the
  /// estimator rather than gating it.
  final double confidence;

  /// "4 fixes · 412 km". What C7 shows when asked why the model thought the
  /// van was charging.
  final String provenance;

  /// Where the last fix of this day was, **rounded to ~1 km** by
  /// `coarsen` before it is ever written, and its time.
  ///
  /// This is the one coordinate P12 stores, and it exists for exactly one
  /// reason: distance is a difference between two fixes, and a process death
  /// between them would otherwise lose every travel day of a user who opens the
  /// app once in the morning and once at night. A 1 km cell names a valley, not
  /// a parking spot, and the spec permits it in as many words.
  ///
  /// Full precision is never stored anywhere, and no position — coarse or
  /// otherwise — is in any outbox payload; `test/privacy_test.dart` and the CI
  /// grep both assert that.
  final double? anchorLat;
  final double? anchorLon;
  final DateTime? anchorAt;
  const DayContextRow({
    required this.day,
    required this.mode,
    required this.driveHours,
    required this.kilometres,
    required this.fixes,
    required this.confidence,
    required this.provenance,
    this.anchorLat,
    this.anchorLon,
    this.anchorAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['day'] = Variable<DateTime>(day);
    {
      map['mode'] = Variable<String>(
        $DayContextsTable.$convertermode.toSql(mode),
      );
    }
    map['drive_hours'] = Variable<double>(driveHours);
    map['kilometres'] = Variable<double>(kilometres);
    map['fixes'] = Variable<int>(fixes);
    map['confidence'] = Variable<double>(confidence);
    map['provenance'] = Variable<String>(provenance);
    if (!nullToAbsent || anchorLat != null) {
      map['anchor_lat'] = Variable<double>(anchorLat);
    }
    if (!nullToAbsent || anchorLon != null) {
      map['anchor_lon'] = Variable<double>(anchorLon);
    }
    if (!nullToAbsent || anchorAt != null) {
      map['anchor_at'] = Variable<DateTime>(anchorAt);
    }
    return map;
  }

  DayContextsCompanion toCompanion(bool nullToAbsent) {
    return DayContextsCompanion(
      day: Value(day),
      mode: Value(mode),
      driveHours: Value(driveHours),
      kilometres: Value(kilometres),
      fixes: Value(fixes),
      confidence: Value(confidence),
      provenance: Value(provenance),
      anchorLat: anchorLat == null && nullToAbsent
          ? const Value.absent()
          : Value(anchorLat),
      anchorLon: anchorLon == null && nullToAbsent
          ? const Value.absent()
          : Value(anchorLon),
      anchorAt: anchorAt == null && nullToAbsent
          ? const Value.absent()
          : Value(anchorAt),
    );
  }

  factory DayContextRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DayContextRow(
      day: serializer.fromJson<DateTime>(json['day']),
      mode: $DayContextsTable.$convertermode.fromJson(
        serializer.fromJson<String>(json['mode']),
      ),
      driveHours: serializer.fromJson<double>(json['driveHours']),
      kilometres: serializer.fromJson<double>(json['kilometres']),
      fixes: serializer.fromJson<int>(json['fixes']),
      confidence: serializer.fromJson<double>(json['confidence']),
      provenance: serializer.fromJson<String>(json['provenance']),
      anchorLat: serializer.fromJson<double?>(json['anchorLat']),
      anchorLon: serializer.fromJson<double?>(json['anchorLon']),
      anchorAt: serializer.fromJson<DateTime?>(json['anchorAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'day': serializer.toJson<DateTime>(day),
      'mode': serializer.toJson<String>(
        $DayContextsTable.$convertermode.toJson(mode),
      ),
      'driveHours': serializer.toJson<double>(driveHours),
      'kilometres': serializer.toJson<double>(kilometres),
      'fixes': serializer.toJson<int>(fixes),
      'confidence': serializer.toJson<double>(confidence),
      'provenance': serializer.toJson<String>(provenance),
      'anchorLat': serializer.toJson<double?>(anchorLat),
      'anchorLon': serializer.toJson<double?>(anchorLon),
      'anchorAt': serializer.toJson<DateTime?>(anchorAt),
    };
  }

  DayContextRow copyWith({
    DateTime? day,
    DayMode? mode,
    double? driveHours,
    double? kilometres,
    int? fixes,
    double? confidence,
    String? provenance,
    Value<double?> anchorLat = const Value.absent(),
    Value<double?> anchorLon = const Value.absent(),
    Value<DateTime?> anchorAt = const Value.absent(),
  }) => DayContextRow(
    day: day ?? this.day,
    mode: mode ?? this.mode,
    driveHours: driveHours ?? this.driveHours,
    kilometres: kilometres ?? this.kilometres,
    fixes: fixes ?? this.fixes,
    confidence: confidence ?? this.confidence,
    provenance: provenance ?? this.provenance,
    anchorLat: anchorLat.present ? anchorLat.value : this.anchorLat,
    anchorLon: anchorLon.present ? anchorLon.value : this.anchorLon,
    anchorAt: anchorAt.present ? anchorAt.value : this.anchorAt,
  );
  DayContextRow copyWithCompanion(DayContextsCompanion data) {
    return DayContextRow(
      day: data.day.present ? data.day.value : this.day,
      mode: data.mode.present ? data.mode.value : this.mode,
      driveHours: data.driveHours.present
          ? data.driveHours.value
          : this.driveHours,
      kilometres: data.kilometres.present
          ? data.kilometres.value
          : this.kilometres,
      fixes: data.fixes.present ? data.fixes.value : this.fixes,
      confidence: data.confidence.present
          ? data.confidence.value
          : this.confidence,
      provenance: data.provenance.present
          ? data.provenance.value
          : this.provenance,
      anchorLat: data.anchorLat.present ? data.anchorLat.value : this.anchorLat,
      anchorLon: data.anchorLon.present ? data.anchorLon.value : this.anchorLon,
      anchorAt: data.anchorAt.present ? data.anchorAt.value : this.anchorAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DayContextRow(')
          ..write('day: $day, ')
          ..write('mode: $mode, ')
          ..write('driveHours: $driveHours, ')
          ..write('kilometres: $kilometres, ')
          ..write('fixes: $fixes, ')
          ..write('confidence: $confidence, ')
          ..write('provenance: $provenance, ')
          ..write('anchorLat: $anchorLat, ')
          ..write('anchorLon: $anchorLon, ')
          ..write('anchorAt: $anchorAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    day,
    mode,
    driveHours,
    kilometres,
    fixes,
    confidence,
    provenance,
    anchorLat,
    anchorLon,
    anchorAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DayContextRow &&
          other.day == this.day &&
          other.mode == this.mode &&
          other.driveHours == this.driveHours &&
          other.kilometres == this.kilometres &&
          other.fixes == this.fixes &&
          other.confidence == this.confidence &&
          other.provenance == this.provenance &&
          other.anchorLat == this.anchorLat &&
          other.anchorLon == this.anchorLon &&
          other.anchorAt == this.anchorAt);
}

class DayContextsCompanion extends UpdateCompanion<DayContextRow> {
  final Value<DateTime> day;
  final Value<DayMode> mode;
  final Value<double> driveHours;
  final Value<double> kilometres;
  final Value<int> fixes;
  final Value<double> confidence;
  final Value<String> provenance;
  final Value<double?> anchorLat;
  final Value<double?> anchorLon;
  final Value<DateTime?> anchorAt;
  final Value<int> rowid;
  const DayContextsCompanion({
    this.day = const Value.absent(),
    this.mode = const Value.absent(),
    this.driveHours = const Value.absent(),
    this.kilometres = const Value.absent(),
    this.fixes = const Value.absent(),
    this.confidence = const Value.absent(),
    this.provenance = const Value.absent(),
    this.anchorLat = const Value.absent(),
    this.anchorLon = const Value.absent(),
    this.anchorAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DayContextsCompanion.insert({
    required DateTime day,
    required DayMode mode,
    required double driveHours,
    required double kilometres,
    this.fixes = const Value.absent(),
    required double confidence,
    required String provenance,
    this.anchorLat = const Value.absent(),
    this.anchorLon = const Value.absent(),
    this.anchorAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : day = Value(day),
       mode = Value(mode),
       driveHours = Value(driveHours),
       kilometres = Value(kilometres),
       confidence = Value(confidence),
       provenance = Value(provenance);
  static Insertable<DayContextRow> custom({
    Expression<DateTime>? day,
    Expression<String>? mode,
    Expression<double>? driveHours,
    Expression<double>? kilometres,
    Expression<int>? fixes,
    Expression<double>? confidence,
    Expression<String>? provenance,
    Expression<double>? anchorLat,
    Expression<double>? anchorLon,
    Expression<DateTime>? anchorAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (day != null) 'day': day,
      if (mode != null) 'mode': mode,
      if (driveHours != null) 'drive_hours': driveHours,
      if (kilometres != null) 'kilometres': kilometres,
      if (fixes != null) 'fixes': fixes,
      if (confidence != null) 'confidence': confidence,
      if (provenance != null) 'provenance': provenance,
      if (anchorLat != null) 'anchor_lat': anchorLat,
      if (anchorLon != null) 'anchor_lon': anchorLon,
      if (anchorAt != null) 'anchor_at': anchorAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DayContextsCompanion copyWith({
    Value<DateTime>? day,
    Value<DayMode>? mode,
    Value<double>? driveHours,
    Value<double>? kilometres,
    Value<int>? fixes,
    Value<double>? confidence,
    Value<String>? provenance,
    Value<double?>? anchorLat,
    Value<double?>? anchorLon,
    Value<DateTime?>? anchorAt,
    Value<int>? rowid,
  }) {
    return DayContextsCompanion(
      day: day ?? this.day,
      mode: mode ?? this.mode,
      driveHours: driveHours ?? this.driveHours,
      kilometres: kilometres ?? this.kilometres,
      fixes: fixes ?? this.fixes,
      confidence: confidence ?? this.confidence,
      provenance: provenance ?? this.provenance,
      anchorLat: anchorLat ?? this.anchorLat,
      anchorLon: anchorLon ?? this.anchorLon,
      anchorAt: anchorAt ?? this.anchorAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (day.present) {
      map['day'] = Variable<DateTime>(day.value);
    }
    if (mode.present) {
      map['mode'] = Variable<String>(
        $DayContextsTable.$convertermode.toSql(mode.value),
      );
    }
    if (driveHours.present) {
      map['drive_hours'] = Variable<double>(driveHours.value);
    }
    if (kilometres.present) {
      map['kilometres'] = Variable<double>(kilometres.value);
    }
    if (fixes.present) {
      map['fixes'] = Variable<int>(fixes.value);
    }
    if (confidence.present) {
      map['confidence'] = Variable<double>(confidence.value);
    }
    if (provenance.present) {
      map['provenance'] = Variable<String>(provenance.value);
    }
    if (anchorLat.present) {
      map['anchor_lat'] = Variable<double>(anchorLat.value);
    }
    if (anchorLon.present) {
      map['anchor_lon'] = Variable<double>(anchorLon.value);
    }
    if (anchorAt.present) {
      map['anchor_at'] = Variable<DateTime>(anchorAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DayContextsCompanion(')
          ..write('day: $day, ')
          ..write('mode: $mode, ')
          ..write('driveHours: $driveHours, ')
          ..write('kilometres: $kilometres, ')
          ..write('fixes: $fixes, ')
          ..write('confidence: $confidence, ')
          ..write('provenance: $provenance, ')
          ..write('anchorLat: $anchorLat, ')
          ..write('anchorLon: $anchorLon, ')
          ..write('anchorAt: $anchorAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $NotificationsTable extends Notifications
    with TableInfo<$NotificationsTable, NotificationRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $NotificationsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _categoryMeta = const VerificationMeta(
    'category',
  );
  @override
  late final GeneratedColumn<String> category = GeneratedColumn<String>(
    'category',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _firesAtMeta = const VerificationMeta(
    'firesAt',
  );
  @override
  late final GeneratedColumn<DateTime> firesAt = GeneratedColumn<DateTime>(
    'fires_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _scheduledAtMeta = const VerificationMeta(
    'scheduledAt',
  );
  @override
  late final GeneratedColumn<DateTime> scheduledAt = GeneratedColumn<DateTime>(
    'scheduled_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, category, firesAt, scheduledAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'notifications';
  @override
  VerificationContext validateIntegrity(
    Insertable<NotificationRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('category')) {
      context.handle(
        _categoryMeta,
        category.isAcceptableOrUnknown(data['category']!, _categoryMeta),
      );
    } else if (isInserting) {
      context.missing(_categoryMeta);
    }
    if (data.containsKey('fires_at')) {
      context.handle(
        _firesAtMeta,
        firesAt.isAcceptableOrUnknown(data['fires_at']!, _firesAtMeta),
      );
    } else if (isInserting) {
      context.missing(_firesAtMeta);
    }
    if (data.containsKey('scheduled_at')) {
      context.handle(
        _scheduledAtMeta,
        scheduledAt.isAcceptableOrUnknown(
          data['scheduled_at']!,
          _scheduledAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_scheduledAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  NotificationRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return NotificationRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      category: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category'],
      )!,
      firesAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}fires_at'],
      )!,
      scheduledAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}scheduled_at'],
      )!,
    );
  }

  @override
  $NotificationsTable createAlias(String alias) {
    return $NotificationsTable(attachedDatabase, alias);
  }
}

class NotificationRow extends DataClass implements Insertable<NotificationRow> {
  /// `VanNotification.key`.
  final String id;

  /// `NotifyCategory.name` — the cap counts operational rows only.
  final String category;

  /// Local wall-clock delivery time, as scheduled after the quiet-hours shift.
  final DateTime firesAt;
  final DateTime scheduledAt;
  const NotificationRow({
    required this.id,
    required this.category,
    required this.firesAt,
    required this.scheduledAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['category'] = Variable<String>(category);
    map['fires_at'] = Variable<DateTime>(firesAt);
    map['scheduled_at'] = Variable<DateTime>(scheduledAt);
    return map;
  }

  NotificationsCompanion toCompanion(bool nullToAbsent) {
    return NotificationsCompanion(
      id: Value(id),
      category: Value(category),
      firesAt: Value(firesAt),
      scheduledAt: Value(scheduledAt),
    );
  }

  factory NotificationRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return NotificationRow(
      id: serializer.fromJson<String>(json['id']),
      category: serializer.fromJson<String>(json['category']),
      firesAt: serializer.fromJson<DateTime>(json['firesAt']),
      scheduledAt: serializer.fromJson<DateTime>(json['scheduledAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'category': serializer.toJson<String>(category),
      'firesAt': serializer.toJson<DateTime>(firesAt),
      'scheduledAt': serializer.toJson<DateTime>(scheduledAt),
    };
  }

  NotificationRow copyWith({
    String? id,
    String? category,
    DateTime? firesAt,
    DateTime? scheduledAt,
  }) => NotificationRow(
    id: id ?? this.id,
    category: category ?? this.category,
    firesAt: firesAt ?? this.firesAt,
    scheduledAt: scheduledAt ?? this.scheduledAt,
  );
  NotificationRow copyWithCompanion(NotificationsCompanion data) {
    return NotificationRow(
      id: data.id.present ? data.id.value : this.id,
      category: data.category.present ? data.category.value : this.category,
      firesAt: data.firesAt.present ? data.firesAt.value : this.firesAt,
      scheduledAt: data.scheduledAt.present
          ? data.scheduledAt.value
          : this.scheduledAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('NotificationRow(')
          ..write('id: $id, ')
          ..write('category: $category, ')
          ..write('firesAt: $firesAt, ')
          ..write('scheduledAt: $scheduledAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, category, firesAt, scheduledAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is NotificationRow &&
          other.id == this.id &&
          other.category == this.category &&
          other.firesAt == this.firesAt &&
          other.scheduledAt == this.scheduledAt);
}

class NotificationsCompanion extends UpdateCompanion<NotificationRow> {
  final Value<String> id;
  final Value<String> category;
  final Value<DateTime> firesAt;
  final Value<DateTime> scheduledAt;
  final Value<int> rowid;
  const NotificationsCompanion({
    this.id = const Value.absent(),
    this.category = const Value.absent(),
    this.firesAt = const Value.absent(),
    this.scheduledAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  NotificationsCompanion.insert({
    required String id,
    required String category,
    required DateTime firesAt,
    required DateTime scheduledAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       category = Value(category),
       firesAt = Value(firesAt),
       scheduledAt = Value(scheduledAt);
  static Insertable<NotificationRow> custom({
    Expression<String>? id,
    Expression<String>? category,
    Expression<DateTime>? firesAt,
    Expression<DateTime>? scheduledAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (category != null) 'category': category,
      if (firesAt != null) 'fires_at': firesAt,
      if (scheduledAt != null) 'scheduled_at': scheduledAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  NotificationsCompanion copyWith({
    Value<String>? id,
    Value<String>? category,
    Value<DateTime>? firesAt,
    Value<DateTime>? scheduledAt,
    Value<int>? rowid,
  }) {
    return NotificationsCompanion(
      id: id ?? this.id,
      category: category ?? this.category,
      firesAt: firesAt ?? this.firesAt,
      scheduledAt: scheduledAt ?? this.scheduledAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (firesAt.present) {
      map['fires_at'] = Variable<DateTime>(firesAt.value);
    }
    if (scheduledAt.present) {
      map['scheduled_at'] = Variable<DateTime>(scheduledAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('NotificationsCompanion(')
          ..write('id: $id, ')
          ..write('category: $category, ')
          ..write('firesAt: $firesAt, ')
          ..write('scheduledAt: $scheduledAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $IdentitiesTable extends Identities
    with TableInfo<$IdentitiesTable, IdentityRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $IdentitiesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _anonymousIdMeta = const VerificationMeta(
    'anonymousId',
  );
  @override
  late final GeneratedColumn<String> anonymousId = GeneratedColumn<String>(
    'anonymous_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deviceIdMeta = const VerificationMeta(
    'deviceId',
  );
  @override
  late final GeneratedColumn<String> deviceId = GeneratedColumn<String>(
    'device_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<AuthMethod?, String> method =
      GeneratedColumn<String>(
        'method',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<AuthMethod?>($IdentitiesTable.$convertermethodn);
  static const VerificationMeta _sessionTokenMeta = const VerificationMeta(
    'sessionToken',
  );
  @override
  late final GeneratedColumn<String> sessionToken = GeneratedColumn<String>(
    'session_token',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _pullCursorMeta = const VerificationMeta(
    'pullCursor',
  );
  @override
  late final GeneratedColumn<String> pullCursor = GeneratedColumn<String>(
    'pull_cursor',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _linkedAtMeta = const VerificationMeta(
    'linkedAt',
  );
  @override
  late final GeneratedColumn<DateTime> linkedAt = GeneratedColumn<DateTime>(
    'linked_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _installedAtMeta = const VerificationMeta(
    'installedAt',
  );
  @override
  late final GeneratedColumn<DateTime> installedAt = GeneratedColumn<DateTime>(
    'installed_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    anonymousId,
    deviceId,
    accountId,
    method,
    sessionToken,
    pullCursor,
    linkedAt,
    installedAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'identities';
  @override
  VerificationContext validateIntegrity(
    Insertable<IdentityRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('anonymous_id')) {
      context.handle(
        _anonymousIdMeta,
        anonymousId.isAcceptableOrUnknown(
          data['anonymous_id']!,
          _anonymousIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_anonymousIdMeta);
    }
    if (data.containsKey('device_id')) {
      context.handle(
        _deviceIdMeta,
        deviceId.isAcceptableOrUnknown(data['device_id']!, _deviceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_deviceIdMeta);
    }
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    }
    if (data.containsKey('session_token')) {
      context.handle(
        _sessionTokenMeta,
        sessionToken.isAcceptableOrUnknown(
          data['session_token']!,
          _sessionTokenMeta,
        ),
      );
    }
    if (data.containsKey('pull_cursor')) {
      context.handle(
        _pullCursorMeta,
        pullCursor.isAcceptableOrUnknown(data['pull_cursor']!, _pullCursorMeta),
      );
    }
    if (data.containsKey('linked_at')) {
      context.handle(
        _linkedAtMeta,
        linkedAt.isAcceptableOrUnknown(data['linked_at']!, _linkedAtMeta),
      );
    }
    if (data.containsKey('installed_at')) {
      context.handle(
        _installedAtMeta,
        installedAt.isAcceptableOrUnknown(
          data['installed_at']!,
          _installedAtMeta,
        ),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  IdentityRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return IdentityRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      anonymousId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}anonymous_id'],
      )!,
      deviceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}device_id'],
      )!,
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      ),
      method: $IdentitiesTable.$convertermethodn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}method'],
        ),
      ),
      sessionToken: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}session_token'],
      ),
      pullCursor: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}pull_cursor'],
      ),
      linkedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}linked_at'],
      ),
      installedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}installed_at'],
      ),
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $IdentitiesTable createAlias(String alias) {
    return $IdentitiesTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<AuthMethod, String, String> $convertermethod =
      const EnumNameConverter<AuthMethod>(AuthMethod.values);
  static JsonTypeConverter2<AuthMethod?, String?, String?> $convertermethodn =
      JsonTypeConverter2.asNullable($convertermethod);
}

class IdentityRow extends DataClass implements Insertable<IdentityRow> {
  final int id;

  /// UUIDv7, minted on first launch. Never changes, including after linking:
  /// it is what the server's rows are already keyed under.
  final String anonymousId;

  /// UUIDv7 per install. Two phones in one van are two devices under one
  /// account, and the pull cursor is per-device — a shared cursor would let
  /// one phone acknowledge changes the other has not seen.
  final String deviceId;

  /// Null until the user opts into an account. Everything works forever with
  /// it null.
  final String? accountId;
  final AuthMethod? method;

  /// The bearer token for this device's session.
  ///
  /// In the database rather than the keychain because the database *is* the
  /// keychain-protected store here — the whole file is encrypted under a key
  /// `DbKeyStore` holds with `first_unlock_this_device`. A second secret store
  /// would add a second thing to forget to wipe on sign-out and protect
  /// nothing extra.
  final String? sessionToken;

  /// Opaque server cursor for [SyncApi.pull]. Null means "from the beginning".
  final String? pullCursor;
  final DateTime? linkedAt;

  /// When this install first minted an identity. The denominator for every
  /// "how long did it take" question in the funnel.
  ///
  /// [updatedAt] cannot answer it — linking and signing out both write it — and
  /// nullable because an install upgrading from v7 genuinely has no answer.
  /// Guessing one from the profile's clock would put a number in the funnel
  /// that describes the migration rather than the user.
  final DateTime? installedAt;
  final DateTime updatedAt;
  const IdentityRow({
    required this.id,
    required this.anonymousId,
    required this.deviceId,
    this.accountId,
    this.method,
    this.sessionToken,
    this.pullCursor,
    this.linkedAt,
    this.installedAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['anonymous_id'] = Variable<String>(anonymousId);
    map['device_id'] = Variable<String>(deviceId);
    if (!nullToAbsent || accountId != null) {
      map['account_id'] = Variable<String>(accountId);
    }
    if (!nullToAbsent || method != null) {
      map['method'] = Variable<String>(
        $IdentitiesTable.$convertermethodn.toSql(method),
      );
    }
    if (!nullToAbsent || sessionToken != null) {
      map['session_token'] = Variable<String>(sessionToken);
    }
    if (!nullToAbsent || pullCursor != null) {
      map['pull_cursor'] = Variable<String>(pullCursor);
    }
    if (!nullToAbsent || linkedAt != null) {
      map['linked_at'] = Variable<DateTime>(linkedAt);
    }
    if (!nullToAbsent || installedAt != null) {
      map['installed_at'] = Variable<DateTime>(installedAt);
    }
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  IdentitiesCompanion toCompanion(bool nullToAbsent) {
    return IdentitiesCompanion(
      id: Value(id),
      anonymousId: Value(anonymousId),
      deviceId: Value(deviceId),
      accountId: accountId == null && nullToAbsent
          ? const Value.absent()
          : Value(accountId),
      method: method == null && nullToAbsent
          ? const Value.absent()
          : Value(method),
      sessionToken: sessionToken == null && nullToAbsent
          ? const Value.absent()
          : Value(sessionToken),
      pullCursor: pullCursor == null && nullToAbsent
          ? const Value.absent()
          : Value(pullCursor),
      linkedAt: linkedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(linkedAt),
      installedAt: installedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(installedAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory IdentityRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return IdentityRow(
      id: serializer.fromJson<int>(json['id']),
      anonymousId: serializer.fromJson<String>(json['anonymousId']),
      deviceId: serializer.fromJson<String>(json['deviceId']),
      accountId: serializer.fromJson<String?>(json['accountId']),
      method: $IdentitiesTable.$convertermethodn.fromJson(
        serializer.fromJson<String?>(json['method']),
      ),
      sessionToken: serializer.fromJson<String?>(json['sessionToken']),
      pullCursor: serializer.fromJson<String?>(json['pullCursor']),
      linkedAt: serializer.fromJson<DateTime?>(json['linkedAt']),
      installedAt: serializer.fromJson<DateTime?>(json['installedAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'anonymousId': serializer.toJson<String>(anonymousId),
      'deviceId': serializer.toJson<String>(deviceId),
      'accountId': serializer.toJson<String?>(accountId),
      'method': serializer.toJson<String?>(
        $IdentitiesTable.$convertermethodn.toJson(method),
      ),
      'sessionToken': serializer.toJson<String?>(sessionToken),
      'pullCursor': serializer.toJson<String?>(pullCursor),
      'linkedAt': serializer.toJson<DateTime?>(linkedAt),
      'installedAt': serializer.toJson<DateTime?>(installedAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  IdentityRow copyWith({
    int? id,
    String? anonymousId,
    String? deviceId,
    Value<String?> accountId = const Value.absent(),
    Value<AuthMethod?> method = const Value.absent(),
    Value<String?> sessionToken = const Value.absent(),
    Value<String?> pullCursor = const Value.absent(),
    Value<DateTime?> linkedAt = const Value.absent(),
    Value<DateTime?> installedAt = const Value.absent(),
    DateTime? updatedAt,
  }) => IdentityRow(
    id: id ?? this.id,
    anonymousId: anonymousId ?? this.anonymousId,
    deviceId: deviceId ?? this.deviceId,
    accountId: accountId.present ? accountId.value : this.accountId,
    method: method.present ? method.value : this.method,
    sessionToken: sessionToken.present ? sessionToken.value : this.sessionToken,
    pullCursor: pullCursor.present ? pullCursor.value : this.pullCursor,
    linkedAt: linkedAt.present ? linkedAt.value : this.linkedAt,
    installedAt: installedAt.present ? installedAt.value : this.installedAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  IdentityRow copyWithCompanion(IdentitiesCompanion data) {
    return IdentityRow(
      id: data.id.present ? data.id.value : this.id,
      anonymousId: data.anonymousId.present
          ? data.anonymousId.value
          : this.anonymousId,
      deviceId: data.deviceId.present ? data.deviceId.value : this.deviceId,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      method: data.method.present ? data.method.value : this.method,
      sessionToken: data.sessionToken.present
          ? data.sessionToken.value
          : this.sessionToken,
      pullCursor: data.pullCursor.present
          ? data.pullCursor.value
          : this.pullCursor,
      linkedAt: data.linkedAt.present ? data.linkedAt.value : this.linkedAt,
      installedAt: data.installedAt.present
          ? data.installedAt.value
          : this.installedAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('IdentityRow(')
          ..write('id: $id, ')
          ..write('anonymousId: $anonymousId, ')
          ..write('deviceId: $deviceId, ')
          ..write('accountId: $accountId, ')
          ..write('method: $method, ')
          ..write('sessionToken: $sessionToken, ')
          ..write('pullCursor: $pullCursor, ')
          ..write('linkedAt: $linkedAt, ')
          ..write('installedAt: $installedAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    anonymousId,
    deviceId,
    accountId,
    method,
    sessionToken,
    pullCursor,
    linkedAt,
    installedAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is IdentityRow &&
          other.id == this.id &&
          other.anonymousId == this.anonymousId &&
          other.deviceId == this.deviceId &&
          other.accountId == this.accountId &&
          other.method == this.method &&
          other.sessionToken == this.sessionToken &&
          other.pullCursor == this.pullCursor &&
          other.linkedAt == this.linkedAt &&
          other.installedAt == this.installedAt &&
          other.updatedAt == this.updatedAt);
}

class IdentitiesCompanion extends UpdateCompanion<IdentityRow> {
  final Value<int> id;
  final Value<String> anonymousId;
  final Value<String> deviceId;
  final Value<String?> accountId;
  final Value<AuthMethod?> method;
  final Value<String?> sessionToken;
  final Value<String?> pullCursor;
  final Value<DateTime?> linkedAt;
  final Value<DateTime?> installedAt;
  final Value<DateTime> updatedAt;
  const IdentitiesCompanion({
    this.id = const Value.absent(),
    this.anonymousId = const Value.absent(),
    this.deviceId = const Value.absent(),
    this.accountId = const Value.absent(),
    this.method = const Value.absent(),
    this.sessionToken = const Value.absent(),
    this.pullCursor = const Value.absent(),
    this.linkedAt = const Value.absent(),
    this.installedAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  IdentitiesCompanion.insert({
    this.id = const Value.absent(),
    required String anonymousId,
    required String deviceId,
    this.accountId = const Value.absent(),
    this.method = const Value.absent(),
    this.sessionToken = const Value.absent(),
    this.pullCursor = const Value.absent(),
    this.linkedAt = const Value.absent(),
    this.installedAt = const Value.absent(),
    required DateTime updatedAt,
  }) : anonymousId = Value(anonymousId),
       deviceId = Value(deviceId),
       updatedAt = Value(updatedAt);
  static Insertable<IdentityRow> custom({
    Expression<int>? id,
    Expression<String>? anonymousId,
    Expression<String>? deviceId,
    Expression<String>? accountId,
    Expression<String>? method,
    Expression<String>? sessionToken,
    Expression<String>? pullCursor,
    Expression<DateTime>? linkedAt,
    Expression<DateTime>? installedAt,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (anonymousId != null) 'anonymous_id': anonymousId,
      if (deviceId != null) 'device_id': deviceId,
      if (accountId != null) 'account_id': accountId,
      if (method != null) 'method': method,
      if (sessionToken != null) 'session_token': sessionToken,
      if (pullCursor != null) 'pull_cursor': pullCursor,
      if (linkedAt != null) 'linked_at': linkedAt,
      if (installedAt != null) 'installed_at': installedAt,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  IdentitiesCompanion copyWith({
    Value<int>? id,
    Value<String>? anonymousId,
    Value<String>? deviceId,
    Value<String?>? accountId,
    Value<AuthMethod?>? method,
    Value<String?>? sessionToken,
    Value<String?>? pullCursor,
    Value<DateTime?>? linkedAt,
    Value<DateTime?>? installedAt,
    Value<DateTime>? updatedAt,
  }) {
    return IdentitiesCompanion(
      id: id ?? this.id,
      anonymousId: anonymousId ?? this.anonymousId,
      deviceId: deviceId ?? this.deviceId,
      accountId: accountId ?? this.accountId,
      method: method ?? this.method,
      sessionToken: sessionToken ?? this.sessionToken,
      pullCursor: pullCursor ?? this.pullCursor,
      linkedAt: linkedAt ?? this.linkedAt,
      installedAt: installedAt ?? this.installedAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (anonymousId.present) {
      map['anonymous_id'] = Variable<String>(anonymousId.value);
    }
    if (deviceId.present) {
      map['device_id'] = Variable<String>(deviceId.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (method.present) {
      map['method'] = Variable<String>(
        $IdentitiesTable.$convertermethodn.toSql(method.value),
      );
    }
    if (sessionToken.present) {
      map['session_token'] = Variable<String>(sessionToken.value);
    }
    if (pullCursor.present) {
      map['pull_cursor'] = Variable<String>(pullCursor.value);
    }
    if (linkedAt.present) {
      map['linked_at'] = Variable<DateTime>(linkedAt.value);
    }
    if (installedAt.present) {
      map['installed_at'] = Variable<DateTime>(installedAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('IdentitiesCompanion(')
          ..write('id: $id, ')
          ..write('anonymousId: $anonymousId, ')
          ..write('deviceId: $deviceId, ')
          ..write('accountId: $accountId, ')
          ..write('method: $method, ')
          ..write('sessionToken: $sessionToken, ')
          ..write('pullCursor: $pullCursor, ')
          ..write('linkedAt: $linkedAt, ')
          ..write('installedAt: $installedAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $EntitlementsTable extends Entitlements
    with TableInfo<$EntitlementsTable, EntitlementRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $EntitlementsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  @override
  late final GeneratedColumnWithTypeConverter<EntitlementState, String> state =
      GeneratedColumn<String>(
        'state',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<EntitlementState>($EntitlementsTable.$converterstate);
  static const VerificationMeta _productIdMeta = const VerificationMeta(
    'productId',
  );
  @override
  late final GeneratedColumn<String> productId = GeneratedColumn<String>(
    'product_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _expiresAtMeta = const VerificationMeta(
    'expiresAt',
  );
  @override
  late final GeneratedColumn<DateTime> expiresAt = GeneratedColumn<DateTime>(
    'expires_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _willRenewMeta = const VerificationMeta(
    'willRenew',
  );
  @override
  late final GeneratedColumn<bool> willRenew = GeneratedColumn<bool>(
    'will_renew',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("will_renew" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _trialConsumedMeta = const VerificationMeta(
    'trialConsumed',
  );
  @override
  late final GeneratedColumn<bool> trialConsumed = GeneratedColumn<bool>(
    'trial_consumed',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("trial_consumed" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _checkedAtMeta = const VerificationMeta(
    'checkedAt',
  );
  @override
  late final GeneratedColumn<DateTime> checkedAt = GeneratedColumn<DateTime>(
    'checked_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    state,
    productId,
    expiresAt,
    willRenew,
    trialConsumed,
    checkedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'entitlements';
  @override
  VerificationContext validateIntegrity(
    Insertable<EntitlementRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('product_id')) {
      context.handle(
        _productIdMeta,
        productId.isAcceptableOrUnknown(data['product_id']!, _productIdMeta),
      );
    }
    if (data.containsKey('expires_at')) {
      context.handle(
        _expiresAtMeta,
        expiresAt.isAcceptableOrUnknown(data['expires_at']!, _expiresAtMeta),
      );
    }
    if (data.containsKey('will_renew')) {
      context.handle(
        _willRenewMeta,
        willRenew.isAcceptableOrUnknown(data['will_renew']!, _willRenewMeta),
      );
    }
    if (data.containsKey('trial_consumed')) {
      context.handle(
        _trialConsumedMeta,
        trialConsumed.isAcceptableOrUnknown(
          data['trial_consumed']!,
          _trialConsumedMeta,
        ),
      );
    }
    if (data.containsKey('checked_at')) {
      context.handle(
        _checkedAtMeta,
        checkedAt.isAcceptableOrUnknown(data['checked_at']!, _checkedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_checkedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  EntitlementRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return EntitlementRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      state: $EntitlementsTable.$converterstate.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}state'],
        )!,
      ),
      productId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}product_id'],
      ),
      expiresAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}expires_at'],
      ),
      willRenew: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}will_renew'],
      )!,
      trialConsumed: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}trial_consumed'],
      )!,
      checkedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}checked_at'],
      )!,
    );
  }

  @override
  $EntitlementsTable createAlias(String alias) {
    return $EntitlementsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<EntitlementState, String, String> $converterstate =
      const EnumNameConverter<EntitlementState>(EntitlementState.values);
}

class EntitlementRow extends DataClass implements Insertable<EntitlementRow> {
  final int id;
  final EntitlementState state;

  /// Store product identifier, or null when there has never been a purchase.
  final String? productId;

  /// When the current period ends. For [EntitlementState.trial] this is the
  /// store's trial end, not a locally computed one.
  final DateTime? expiresAt;
  final bool willRenew;

  /// Introductory-offer eligibility, as reported by the store. Drives the `D4`
  /// trial-ineligible paywall variant. Defaults to false — a user we have
  /// never asked the store about is treated as eligible, which is the
  /// generous reading and the one the store will correct.
  final bool trialConsumed;

  /// When this row last came from the store. Grace is measured from here, so a
  /// clock that has never been set cannot grant unlimited access.
  final DateTime checkedAt;
  const EntitlementRow({
    required this.id,
    required this.state,
    this.productId,
    this.expiresAt,
    required this.willRenew,
    required this.trialConsumed,
    required this.checkedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    {
      map['state'] = Variable<String>(
        $EntitlementsTable.$converterstate.toSql(state),
      );
    }
    if (!nullToAbsent || productId != null) {
      map['product_id'] = Variable<String>(productId);
    }
    if (!nullToAbsent || expiresAt != null) {
      map['expires_at'] = Variable<DateTime>(expiresAt);
    }
    map['will_renew'] = Variable<bool>(willRenew);
    map['trial_consumed'] = Variable<bool>(trialConsumed);
    map['checked_at'] = Variable<DateTime>(checkedAt);
    return map;
  }

  EntitlementsCompanion toCompanion(bool nullToAbsent) {
    return EntitlementsCompanion(
      id: Value(id),
      state: Value(state),
      productId: productId == null && nullToAbsent
          ? const Value.absent()
          : Value(productId),
      expiresAt: expiresAt == null && nullToAbsent
          ? const Value.absent()
          : Value(expiresAt),
      willRenew: Value(willRenew),
      trialConsumed: Value(trialConsumed),
      checkedAt: Value(checkedAt),
    );
  }

  factory EntitlementRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return EntitlementRow(
      id: serializer.fromJson<int>(json['id']),
      state: $EntitlementsTable.$converterstate.fromJson(
        serializer.fromJson<String>(json['state']),
      ),
      productId: serializer.fromJson<String?>(json['productId']),
      expiresAt: serializer.fromJson<DateTime?>(json['expiresAt']),
      willRenew: serializer.fromJson<bool>(json['willRenew']),
      trialConsumed: serializer.fromJson<bool>(json['trialConsumed']),
      checkedAt: serializer.fromJson<DateTime>(json['checkedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'state': serializer.toJson<String>(
        $EntitlementsTable.$converterstate.toJson(state),
      ),
      'productId': serializer.toJson<String?>(productId),
      'expiresAt': serializer.toJson<DateTime?>(expiresAt),
      'willRenew': serializer.toJson<bool>(willRenew),
      'trialConsumed': serializer.toJson<bool>(trialConsumed),
      'checkedAt': serializer.toJson<DateTime>(checkedAt),
    };
  }

  EntitlementRow copyWith({
    int? id,
    EntitlementState? state,
    Value<String?> productId = const Value.absent(),
    Value<DateTime?> expiresAt = const Value.absent(),
    bool? willRenew,
    bool? trialConsumed,
    DateTime? checkedAt,
  }) => EntitlementRow(
    id: id ?? this.id,
    state: state ?? this.state,
    productId: productId.present ? productId.value : this.productId,
    expiresAt: expiresAt.present ? expiresAt.value : this.expiresAt,
    willRenew: willRenew ?? this.willRenew,
    trialConsumed: trialConsumed ?? this.trialConsumed,
    checkedAt: checkedAt ?? this.checkedAt,
  );
  EntitlementRow copyWithCompanion(EntitlementsCompanion data) {
    return EntitlementRow(
      id: data.id.present ? data.id.value : this.id,
      state: data.state.present ? data.state.value : this.state,
      productId: data.productId.present ? data.productId.value : this.productId,
      expiresAt: data.expiresAt.present ? data.expiresAt.value : this.expiresAt,
      willRenew: data.willRenew.present ? data.willRenew.value : this.willRenew,
      trialConsumed: data.trialConsumed.present
          ? data.trialConsumed.value
          : this.trialConsumed,
      checkedAt: data.checkedAt.present ? data.checkedAt.value : this.checkedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('EntitlementRow(')
          ..write('id: $id, ')
          ..write('state: $state, ')
          ..write('productId: $productId, ')
          ..write('expiresAt: $expiresAt, ')
          ..write('willRenew: $willRenew, ')
          ..write('trialConsumed: $trialConsumed, ')
          ..write('checkedAt: $checkedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    state,
    productId,
    expiresAt,
    willRenew,
    trialConsumed,
    checkedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is EntitlementRow &&
          other.id == this.id &&
          other.state == this.state &&
          other.productId == this.productId &&
          other.expiresAt == this.expiresAt &&
          other.willRenew == this.willRenew &&
          other.trialConsumed == this.trialConsumed &&
          other.checkedAt == this.checkedAt);
}

class EntitlementsCompanion extends UpdateCompanion<EntitlementRow> {
  final Value<int> id;
  final Value<EntitlementState> state;
  final Value<String?> productId;
  final Value<DateTime?> expiresAt;
  final Value<bool> willRenew;
  final Value<bool> trialConsumed;
  final Value<DateTime> checkedAt;
  const EntitlementsCompanion({
    this.id = const Value.absent(),
    this.state = const Value.absent(),
    this.productId = const Value.absent(),
    this.expiresAt = const Value.absent(),
    this.willRenew = const Value.absent(),
    this.trialConsumed = const Value.absent(),
    this.checkedAt = const Value.absent(),
  });
  EntitlementsCompanion.insert({
    this.id = const Value.absent(),
    required EntitlementState state,
    this.productId = const Value.absent(),
    this.expiresAt = const Value.absent(),
    this.willRenew = const Value.absent(),
    this.trialConsumed = const Value.absent(),
    required DateTime checkedAt,
  }) : state = Value(state),
       checkedAt = Value(checkedAt);
  static Insertable<EntitlementRow> custom({
    Expression<int>? id,
    Expression<String>? state,
    Expression<String>? productId,
    Expression<DateTime>? expiresAt,
    Expression<bool>? willRenew,
    Expression<bool>? trialConsumed,
    Expression<DateTime>? checkedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (state != null) 'state': state,
      if (productId != null) 'product_id': productId,
      if (expiresAt != null) 'expires_at': expiresAt,
      if (willRenew != null) 'will_renew': willRenew,
      if (trialConsumed != null) 'trial_consumed': trialConsumed,
      if (checkedAt != null) 'checked_at': checkedAt,
    });
  }

  EntitlementsCompanion copyWith({
    Value<int>? id,
    Value<EntitlementState>? state,
    Value<String?>? productId,
    Value<DateTime?>? expiresAt,
    Value<bool>? willRenew,
    Value<bool>? trialConsumed,
    Value<DateTime>? checkedAt,
  }) {
    return EntitlementsCompanion(
      id: id ?? this.id,
      state: state ?? this.state,
      productId: productId ?? this.productId,
      expiresAt: expiresAt ?? this.expiresAt,
      willRenew: willRenew ?? this.willRenew,
      trialConsumed: trialConsumed ?? this.trialConsumed,
      checkedAt: checkedAt ?? this.checkedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (state.present) {
      map['state'] = Variable<String>(
        $EntitlementsTable.$converterstate.toSql(state.value),
      );
    }
    if (productId.present) {
      map['product_id'] = Variable<String>(productId.value);
    }
    if (expiresAt.present) {
      map['expires_at'] = Variable<DateTime>(expiresAt.value);
    }
    if (willRenew.present) {
      map['will_renew'] = Variable<bool>(willRenew.value);
    }
    if (trialConsumed.present) {
      map['trial_consumed'] = Variable<bool>(trialConsumed.value);
    }
    if (checkedAt.present) {
      map['checked_at'] = Variable<DateTime>(checkedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('EntitlementsCompanion(')
          ..write('id: $id, ')
          ..write('state: $state, ')
          ..write('productId: $productId, ')
          ..write('expiresAt: $expiresAt, ')
          ..write('willRenew: $willRenew, ')
          ..write('trialConsumed: $trialConsumed, ')
          ..write('checkedAt: $checkedAt')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDb extends GeneratedDatabase {
  _$AppDb(QueryExecutor e) : super(e);
  $AppDbManager get managers => $AppDbManager(this);
  late final $VanProfilesTable vanProfiles = $VanProfilesTable(this);
  late final $LogEntriesTable logEntries = $LogEntriesTable(this);
  late final $ResourceLevelsTable resourceLevels = $ResourceLevelsTable(this);
  late final $OutboxTable outbox = $OutboxTable(this);
  late final $ServicePointsTable servicePoints = $ServicePointsTable(this);
  late final $ServiceReportsTable serviceReports = $ServiceReportsTable(this);
  late final $MapRegionsTable mapRegions = $MapRegionsTable(this);
  late final $ForecastCacheTable forecastCache = $ForecastCacheTable(this);
  late final $DayContextsTable dayContexts = $DayContextsTable(this);
  late final $NotificationsTable notifications = $NotificationsTable(this);
  late final $IdentitiesTable identities = $IdentitiesTable(this);
  late final $EntitlementsTable entitlements = $EntitlementsTable(this);
  late final Index logByResourceTime = Index(
    'log_by_resource_time',
    'CREATE INDEX log_by_resource_time ON log_entries (resource, occurred_at)',
  );
  late final Index outboxReady = Index(
    'outbox_ready',
    'CREATE INDEX outbox_ready ON outbox (next_retry_at) WHERE failure_reason IS NULL',
  );
  late final Index servicePointBbox = Index(
    'service_point_bbox',
    'CREATE INDEX service_point_bbox ON service_points (lat, lon)',
  );
  late final Index serviceReportByPoint = Index(
    'service_report_by_point',
    'CREATE INDEX service_report_by_point ON service_reports (service_point_id)',
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    vanProfiles,
    logEntries,
    resourceLevels,
    outbox,
    servicePoints,
    serviceReports,
    mapRegions,
    forecastCache,
    dayContexts,
    notifications,
    identities,
    entitlements,
    logByResourceTime,
    outboxReady,
    servicePointBbox,
    serviceReportByPoint,
  ];
}

typedef $$VanProfilesTableCreateCompanionBuilder =
    VanProfilesCompanion Function({
      Value<int> id,
      Value<int> rigIdx,
      Value<String> units,
      required int freshLitres,
      required int greyLitres,
      required GreyKind greyType,
      required int batteryAh,
      required Chemistry chemistry,
      required int solarW,
      required int bottleKg,
      required int bottleCount,
      required CrewKind crew,
      Value<bool> hasDog,
      Value<double?> latitude,
      Value<double?> longitude,
      Value<String?> onboardingStep,
      Value<bool> passiveObservation,
      Value<bool> notifyOperational,
      Value<bool> notifyLifecycle,
      Value<bool> notifyPermissionAsked,
      Value<DateTime?> trialStartedAt,
      Value<String?> analyticsConsent,
      Value<bool> heaterBurnsPropane,
      Value<int?> lastHeroHours,
      Value<DateTime?> lastHeroAt,
      Value<DateTime?> widgetPromptDismissedAt,
      Value<DateTime?> trialLapsedReportedAt,
      required DateTime updatedAt,
      Value<DateTime?> syncedAt,
    });
typedef $$VanProfilesTableUpdateCompanionBuilder =
    VanProfilesCompanion Function({
      Value<int> id,
      Value<int> rigIdx,
      Value<String> units,
      Value<int> freshLitres,
      Value<int> greyLitres,
      Value<GreyKind> greyType,
      Value<int> batteryAh,
      Value<Chemistry> chemistry,
      Value<int> solarW,
      Value<int> bottleKg,
      Value<int> bottleCount,
      Value<CrewKind> crew,
      Value<bool> hasDog,
      Value<double?> latitude,
      Value<double?> longitude,
      Value<String?> onboardingStep,
      Value<bool> passiveObservation,
      Value<bool> notifyOperational,
      Value<bool> notifyLifecycle,
      Value<bool> notifyPermissionAsked,
      Value<DateTime?> trialStartedAt,
      Value<String?> analyticsConsent,
      Value<bool> heaterBurnsPropane,
      Value<int?> lastHeroHours,
      Value<DateTime?> lastHeroAt,
      Value<DateTime?> widgetPromptDismissedAt,
      Value<DateTime?> trialLapsedReportedAt,
      Value<DateTime> updatedAt,
      Value<DateTime?> syncedAt,
    });

class $$VanProfilesTableFilterComposer
    extends Composer<_$AppDb, $VanProfilesTable> {
  $$VanProfilesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get rigIdx => $composableBuilder(
    column: $table.rigIdx,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get units => $composableBuilder(
    column: $table.units,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get freshLitres => $composableBuilder(
    column: $table.freshLitres,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get greyLitres => $composableBuilder(
    column: $table.greyLitres,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<GreyKind, GreyKind, String> get greyType =>
      $composableBuilder(
        column: $table.greyType,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<int> get batteryAh => $composableBuilder(
    column: $table.batteryAh,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<Chemistry, Chemistry, String> get chemistry =>
      $composableBuilder(
        column: $table.chemistry,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<int> get solarW => $composableBuilder(
    column: $table.solarW,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get bottleKg => $composableBuilder(
    column: $table.bottleKg,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get bottleCount => $composableBuilder(
    column: $table.bottleCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<CrewKind, CrewKind, String> get crew =>
      $composableBuilder(
        column: $table.crew,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<bool> get hasDog => $composableBuilder(
    column: $table.hasDog,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get latitude => $composableBuilder(
    column: $table.latitude,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get longitude => $composableBuilder(
    column: $table.longitude,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get onboardingStep => $composableBuilder(
    column: $table.onboardingStep,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get passiveObservation => $composableBuilder(
    column: $table.passiveObservation,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get notifyOperational => $composableBuilder(
    column: $table.notifyOperational,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get notifyLifecycle => $composableBuilder(
    column: $table.notifyLifecycle,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get notifyPermissionAsked => $composableBuilder(
    column: $table.notifyPermissionAsked,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get trialStartedAt => $composableBuilder(
    column: $table.trialStartedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get analyticsConsent => $composableBuilder(
    column: $table.analyticsConsent,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get heaterBurnsPropane => $composableBuilder(
    column: $table.heaterBurnsPropane,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lastHeroHours => $composableBuilder(
    column: $table.lastHeroHours,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastHeroAt => $composableBuilder(
    column: $table.lastHeroAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get widgetPromptDismissedAt => $composableBuilder(
    column: $table.widgetPromptDismissedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get trialLapsedReportedAt => $composableBuilder(
    column: $table.trialLapsedReportedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get syncedAt => $composableBuilder(
    column: $table.syncedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$VanProfilesTableOrderingComposer
    extends Composer<_$AppDb, $VanProfilesTable> {
  $$VanProfilesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get rigIdx => $composableBuilder(
    column: $table.rigIdx,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get units => $composableBuilder(
    column: $table.units,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get freshLitres => $composableBuilder(
    column: $table.freshLitres,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get greyLitres => $composableBuilder(
    column: $table.greyLitres,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get greyType => $composableBuilder(
    column: $table.greyType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get batteryAh => $composableBuilder(
    column: $table.batteryAh,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get chemistry => $composableBuilder(
    column: $table.chemistry,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get solarW => $composableBuilder(
    column: $table.solarW,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get bottleKg => $composableBuilder(
    column: $table.bottleKg,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get bottleCount => $composableBuilder(
    column: $table.bottleCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get crew => $composableBuilder(
    column: $table.crew,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get hasDog => $composableBuilder(
    column: $table.hasDog,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get latitude => $composableBuilder(
    column: $table.latitude,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get longitude => $composableBuilder(
    column: $table.longitude,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get onboardingStep => $composableBuilder(
    column: $table.onboardingStep,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get passiveObservation => $composableBuilder(
    column: $table.passiveObservation,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get notifyOperational => $composableBuilder(
    column: $table.notifyOperational,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get notifyLifecycle => $composableBuilder(
    column: $table.notifyLifecycle,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get notifyPermissionAsked => $composableBuilder(
    column: $table.notifyPermissionAsked,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get trialStartedAt => $composableBuilder(
    column: $table.trialStartedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get analyticsConsent => $composableBuilder(
    column: $table.analyticsConsent,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get heaterBurnsPropane => $composableBuilder(
    column: $table.heaterBurnsPropane,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastHeroHours => $composableBuilder(
    column: $table.lastHeroHours,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastHeroAt => $composableBuilder(
    column: $table.lastHeroAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get widgetPromptDismissedAt => $composableBuilder(
    column: $table.widgetPromptDismissedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get trialLapsedReportedAt => $composableBuilder(
    column: $table.trialLapsedReportedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get syncedAt => $composableBuilder(
    column: $table.syncedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$VanProfilesTableAnnotationComposer
    extends Composer<_$AppDb, $VanProfilesTable> {
  $$VanProfilesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get rigIdx =>
      $composableBuilder(column: $table.rigIdx, builder: (column) => column);

  GeneratedColumn<String> get units =>
      $composableBuilder(column: $table.units, builder: (column) => column);

  GeneratedColumn<int> get freshLitres => $composableBuilder(
    column: $table.freshLitres,
    builder: (column) => column,
  );

  GeneratedColumn<int> get greyLitres => $composableBuilder(
    column: $table.greyLitres,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<GreyKind, String> get greyType =>
      $composableBuilder(column: $table.greyType, builder: (column) => column);

  GeneratedColumn<int> get batteryAh =>
      $composableBuilder(column: $table.batteryAh, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Chemistry, String> get chemistry =>
      $composableBuilder(column: $table.chemistry, builder: (column) => column);

  GeneratedColumn<int> get solarW =>
      $composableBuilder(column: $table.solarW, builder: (column) => column);

  GeneratedColumn<int> get bottleKg =>
      $composableBuilder(column: $table.bottleKg, builder: (column) => column);

  GeneratedColumn<int> get bottleCount => $composableBuilder(
    column: $table.bottleCount,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<CrewKind, String> get crew =>
      $composableBuilder(column: $table.crew, builder: (column) => column);

  GeneratedColumn<bool> get hasDog =>
      $composableBuilder(column: $table.hasDog, builder: (column) => column);

  GeneratedColumn<double> get latitude =>
      $composableBuilder(column: $table.latitude, builder: (column) => column);

  GeneratedColumn<double> get longitude =>
      $composableBuilder(column: $table.longitude, builder: (column) => column);

  GeneratedColumn<String> get onboardingStep => $composableBuilder(
    column: $table.onboardingStep,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get passiveObservation => $composableBuilder(
    column: $table.passiveObservation,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get notifyOperational => $composableBuilder(
    column: $table.notifyOperational,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get notifyLifecycle => $composableBuilder(
    column: $table.notifyLifecycle,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get notifyPermissionAsked => $composableBuilder(
    column: $table.notifyPermissionAsked,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get trialStartedAt => $composableBuilder(
    column: $table.trialStartedAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get analyticsConsent => $composableBuilder(
    column: $table.analyticsConsent,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get heaterBurnsPropane => $composableBuilder(
    column: $table.heaterBurnsPropane,
    builder: (column) => column,
  );

  GeneratedColumn<int> get lastHeroHours => $composableBuilder(
    column: $table.lastHeroHours,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get lastHeroAt => $composableBuilder(
    column: $table.lastHeroAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get widgetPromptDismissedAt => $composableBuilder(
    column: $table.widgetPromptDismissedAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get trialLapsedReportedAt => $composableBuilder(
    column: $table.trialLapsedReportedAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get syncedAt =>
      $composableBuilder(column: $table.syncedAt, builder: (column) => column);
}

class $$VanProfilesTableTableManager
    extends
        RootTableManager<
          _$AppDb,
          $VanProfilesTable,
          VanProfileRow,
          $$VanProfilesTableFilterComposer,
          $$VanProfilesTableOrderingComposer,
          $$VanProfilesTableAnnotationComposer,
          $$VanProfilesTableCreateCompanionBuilder,
          $$VanProfilesTableUpdateCompanionBuilder,
          (
            VanProfileRow,
            BaseReferences<_$AppDb, $VanProfilesTable, VanProfileRow>,
          ),
          VanProfileRow,
          PrefetchHooks Function()
        > {
  $$VanProfilesTableTableManager(_$AppDb db, $VanProfilesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$VanProfilesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$VanProfilesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$VanProfilesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> rigIdx = const Value.absent(),
                Value<String> units = const Value.absent(),
                Value<int> freshLitres = const Value.absent(),
                Value<int> greyLitres = const Value.absent(),
                Value<GreyKind> greyType = const Value.absent(),
                Value<int> batteryAh = const Value.absent(),
                Value<Chemistry> chemistry = const Value.absent(),
                Value<int> solarW = const Value.absent(),
                Value<int> bottleKg = const Value.absent(),
                Value<int> bottleCount = const Value.absent(),
                Value<CrewKind> crew = const Value.absent(),
                Value<bool> hasDog = const Value.absent(),
                Value<double?> latitude = const Value.absent(),
                Value<double?> longitude = const Value.absent(),
                Value<String?> onboardingStep = const Value.absent(),
                Value<bool> passiveObservation = const Value.absent(),
                Value<bool> notifyOperational = const Value.absent(),
                Value<bool> notifyLifecycle = const Value.absent(),
                Value<bool> notifyPermissionAsked = const Value.absent(),
                Value<DateTime?> trialStartedAt = const Value.absent(),
                Value<String?> analyticsConsent = const Value.absent(),
                Value<bool> heaterBurnsPropane = const Value.absent(),
                Value<int?> lastHeroHours = const Value.absent(),
                Value<DateTime?> lastHeroAt = const Value.absent(),
                Value<DateTime?> widgetPromptDismissedAt = const Value.absent(),
                Value<DateTime?> trialLapsedReportedAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<DateTime?> syncedAt = const Value.absent(),
              }) => VanProfilesCompanion(
                id: id,
                rigIdx: rigIdx,
                units: units,
                freshLitres: freshLitres,
                greyLitres: greyLitres,
                greyType: greyType,
                batteryAh: batteryAh,
                chemistry: chemistry,
                solarW: solarW,
                bottleKg: bottleKg,
                bottleCount: bottleCount,
                crew: crew,
                hasDog: hasDog,
                latitude: latitude,
                longitude: longitude,
                onboardingStep: onboardingStep,
                passiveObservation: passiveObservation,
                notifyOperational: notifyOperational,
                notifyLifecycle: notifyLifecycle,
                notifyPermissionAsked: notifyPermissionAsked,
                trialStartedAt: trialStartedAt,
                analyticsConsent: analyticsConsent,
                heaterBurnsPropane: heaterBurnsPropane,
                lastHeroHours: lastHeroHours,
                lastHeroAt: lastHeroAt,
                widgetPromptDismissedAt: widgetPromptDismissedAt,
                trialLapsedReportedAt: trialLapsedReportedAt,
                updatedAt: updatedAt,
                syncedAt: syncedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> rigIdx = const Value.absent(),
                Value<String> units = const Value.absent(),
                required int freshLitres,
                required int greyLitres,
                required GreyKind greyType,
                required int batteryAh,
                required Chemistry chemistry,
                required int solarW,
                required int bottleKg,
                required int bottleCount,
                required CrewKind crew,
                Value<bool> hasDog = const Value.absent(),
                Value<double?> latitude = const Value.absent(),
                Value<double?> longitude = const Value.absent(),
                Value<String?> onboardingStep = const Value.absent(),
                Value<bool> passiveObservation = const Value.absent(),
                Value<bool> notifyOperational = const Value.absent(),
                Value<bool> notifyLifecycle = const Value.absent(),
                Value<bool> notifyPermissionAsked = const Value.absent(),
                Value<DateTime?> trialStartedAt = const Value.absent(),
                Value<String?> analyticsConsent = const Value.absent(),
                Value<bool> heaterBurnsPropane = const Value.absent(),
                Value<int?> lastHeroHours = const Value.absent(),
                Value<DateTime?> lastHeroAt = const Value.absent(),
                Value<DateTime?> widgetPromptDismissedAt = const Value.absent(),
                Value<DateTime?> trialLapsedReportedAt = const Value.absent(),
                required DateTime updatedAt,
                Value<DateTime?> syncedAt = const Value.absent(),
              }) => VanProfilesCompanion.insert(
                id: id,
                rigIdx: rigIdx,
                units: units,
                freshLitres: freshLitres,
                greyLitres: greyLitres,
                greyType: greyType,
                batteryAh: batteryAh,
                chemistry: chemistry,
                solarW: solarW,
                bottleKg: bottleKg,
                bottleCount: bottleCount,
                crew: crew,
                hasDog: hasDog,
                latitude: latitude,
                longitude: longitude,
                onboardingStep: onboardingStep,
                passiveObservation: passiveObservation,
                notifyOperational: notifyOperational,
                notifyLifecycle: notifyLifecycle,
                notifyPermissionAsked: notifyPermissionAsked,
                trialStartedAt: trialStartedAt,
                analyticsConsent: analyticsConsent,
                heaterBurnsPropane: heaterBurnsPropane,
                lastHeroHours: lastHeroHours,
                lastHeroAt: lastHeroAt,
                widgetPromptDismissedAt: widgetPromptDismissedAt,
                trialLapsedReportedAt: trialLapsedReportedAt,
                updatedAt: updatedAt,
                syncedAt: syncedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$VanProfilesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDb,
      $VanProfilesTable,
      VanProfileRow,
      $$VanProfilesTableFilterComposer,
      $$VanProfilesTableOrderingComposer,
      $$VanProfilesTableAnnotationComposer,
      $$VanProfilesTableCreateCompanionBuilder,
      $$VanProfilesTableUpdateCompanionBuilder,
      (
        VanProfileRow,
        BaseReferences<_$AppDb, $VanProfilesTable, VanProfileRow>,
      ),
      VanProfileRow,
      PrefetchHooks Function()
    >;
typedef $$LogEntriesTableCreateCompanionBuilder =
    LogEntriesCompanion Function({
      Value<String> id,
      required LogType type,
      required ResourceKind resource,
      required double amount,
      Value<bool> isAbsolute,
      required DateTime occurredAt,
      Value<double?> lat,
      Value<double?> lon,
      required LogSource source,
      required DateTime createdAt,
      Value<DateTime?> syncedAt,
      Value<DateTime?> deletedAt,
      Value<int> rowid,
    });
typedef $$LogEntriesTableUpdateCompanionBuilder =
    LogEntriesCompanion Function({
      Value<String> id,
      Value<LogType> type,
      Value<ResourceKind> resource,
      Value<double> amount,
      Value<bool> isAbsolute,
      Value<DateTime> occurredAt,
      Value<double?> lat,
      Value<double?> lon,
      Value<LogSource> source,
      Value<DateTime> createdAt,
      Value<DateTime?> syncedAt,
      Value<DateTime?> deletedAt,
      Value<int> rowid,
    });

class $$LogEntriesTableFilterComposer
    extends Composer<_$AppDb, $LogEntriesTable> {
  $$LogEntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<LogType, LogType, String> get type =>
      $composableBuilder(
        column: $table.type,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<ResourceKind, ResourceKind, String>
  get resource => $composableBuilder(
    column: $table.resource,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<double> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isAbsolute => $composableBuilder(
    column: $table.isAbsolute,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get occurredAt => $composableBuilder(
    column: $table.occurredAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get lat => $composableBuilder(
    column: $table.lat,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get lon => $composableBuilder(
    column: $table.lon,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<LogSource, LogSource, String> get source =>
      $composableBuilder(
        column: $table.source,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get syncedAt => $composableBuilder(
    column: $table.syncedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$LogEntriesTableOrderingComposer
    extends Composer<_$AppDb, $LogEntriesTable> {
  $$LogEntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get resource => $composableBuilder(
    column: $table.resource,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isAbsolute => $composableBuilder(
    column: $table.isAbsolute,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get occurredAt => $composableBuilder(
    column: $table.occurredAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get lat => $composableBuilder(
    column: $table.lat,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get lon => $composableBuilder(
    column: $table.lon,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get syncedAt => $composableBuilder(
    column: $table.syncedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LogEntriesTableAnnotationComposer
    extends Composer<_$AppDb, $LogEntriesTable> {
  $$LogEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<LogType, String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumnWithTypeConverter<ResourceKind, String> get resource =>
      $composableBuilder(column: $table.resource, builder: (column) => column);

  GeneratedColumn<double> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => column);

  GeneratedColumn<bool> get isAbsolute => $composableBuilder(
    column: $table.isAbsolute,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get occurredAt => $composableBuilder(
    column: $table.occurredAt,
    builder: (column) => column,
  );

  GeneratedColumn<double> get lat =>
      $composableBuilder(column: $table.lat, builder: (column) => column);

  GeneratedColumn<double> get lon =>
      $composableBuilder(column: $table.lon, builder: (column) => column);

  GeneratedColumnWithTypeConverter<LogSource, String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get syncedAt =>
      $composableBuilder(column: $table.syncedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);
}

class $$LogEntriesTableTableManager
    extends
        RootTableManager<
          _$AppDb,
          $LogEntriesTable,
          LogEntryRow,
          $$LogEntriesTableFilterComposer,
          $$LogEntriesTableOrderingComposer,
          $$LogEntriesTableAnnotationComposer,
          $$LogEntriesTableCreateCompanionBuilder,
          $$LogEntriesTableUpdateCompanionBuilder,
          (LogEntryRow, BaseReferences<_$AppDb, $LogEntriesTable, LogEntryRow>),
          LogEntryRow,
          PrefetchHooks Function()
        > {
  $$LogEntriesTableTableManager(_$AppDb db, $LogEntriesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LogEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LogEntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LogEntriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<LogType> type = const Value.absent(),
                Value<ResourceKind> resource = const Value.absent(),
                Value<double> amount = const Value.absent(),
                Value<bool> isAbsolute = const Value.absent(),
                Value<DateTime> occurredAt = const Value.absent(),
                Value<double?> lat = const Value.absent(),
                Value<double?> lon = const Value.absent(),
                Value<LogSource> source = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime?> syncedAt = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LogEntriesCompanion(
                id: id,
                type: type,
                resource: resource,
                amount: amount,
                isAbsolute: isAbsolute,
                occurredAt: occurredAt,
                lat: lat,
                lon: lon,
                source: source,
                createdAt: createdAt,
                syncedAt: syncedAt,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                required LogType type,
                required ResourceKind resource,
                required double amount,
                Value<bool> isAbsolute = const Value.absent(),
                required DateTime occurredAt,
                Value<double?> lat = const Value.absent(),
                Value<double?> lon = const Value.absent(),
                required LogSource source,
                required DateTime createdAt,
                Value<DateTime?> syncedAt = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LogEntriesCompanion.insert(
                id: id,
                type: type,
                resource: resource,
                amount: amount,
                isAbsolute: isAbsolute,
                occurredAt: occurredAt,
                lat: lat,
                lon: lon,
                source: source,
                createdAt: createdAt,
                syncedAt: syncedAt,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LogEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDb,
      $LogEntriesTable,
      LogEntryRow,
      $$LogEntriesTableFilterComposer,
      $$LogEntriesTableOrderingComposer,
      $$LogEntriesTableAnnotationComposer,
      $$LogEntriesTableCreateCompanionBuilder,
      $$LogEntriesTableUpdateCompanionBuilder,
      (LogEntryRow, BaseReferences<_$AppDb, $LogEntriesTable, LogEntryRow>),
      LogEntryRow,
      PrefetchHooks Function()
    >;
typedef $$ResourceLevelsTableCreateCompanionBuilder =
    ResourceLevelsCompanion Function({
      required ResourceKind resource,
      required double level,
      required DateTime asOf,
      Value<String?> lastEntryId,
      Value<int> rowid,
    });
typedef $$ResourceLevelsTableUpdateCompanionBuilder =
    ResourceLevelsCompanion Function({
      Value<ResourceKind> resource,
      Value<double> level,
      Value<DateTime> asOf,
      Value<String?> lastEntryId,
      Value<int> rowid,
    });

class $$ResourceLevelsTableFilterComposer
    extends Composer<_$AppDb, $ResourceLevelsTable> {
  $$ResourceLevelsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnWithTypeConverterFilters<ResourceKind, ResourceKind, String>
  get resource => $composableBuilder(
    column: $table.resource,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<double> get level => $composableBuilder(
    column: $table.level,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get asOf => $composableBuilder(
    column: $table.asOf,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastEntryId => $composableBuilder(
    column: $table.lastEntryId,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ResourceLevelsTableOrderingComposer
    extends Composer<_$AppDb, $ResourceLevelsTable> {
  $$ResourceLevelsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get resource => $composableBuilder(
    column: $table.resource,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get level => $composableBuilder(
    column: $table.level,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get asOf => $composableBuilder(
    column: $table.asOf,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastEntryId => $composableBuilder(
    column: $table.lastEntryId,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ResourceLevelsTableAnnotationComposer
    extends Composer<_$AppDb, $ResourceLevelsTable> {
  $$ResourceLevelsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumnWithTypeConverter<ResourceKind, String> get resource =>
      $composableBuilder(column: $table.resource, builder: (column) => column);

  GeneratedColumn<double> get level =>
      $composableBuilder(column: $table.level, builder: (column) => column);

  GeneratedColumn<DateTime> get asOf =>
      $composableBuilder(column: $table.asOf, builder: (column) => column);

  GeneratedColumn<String> get lastEntryId => $composableBuilder(
    column: $table.lastEntryId,
    builder: (column) => column,
  );
}

class $$ResourceLevelsTableTableManager
    extends
        RootTableManager<
          _$AppDb,
          $ResourceLevelsTable,
          ResourceLevelRow,
          $$ResourceLevelsTableFilterComposer,
          $$ResourceLevelsTableOrderingComposer,
          $$ResourceLevelsTableAnnotationComposer,
          $$ResourceLevelsTableCreateCompanionBuilder,
          $$ResourceLevelsTableUpdateCompanionBuilder,
          (
            ResourceLevelRow,
            BaseReferences<_$AppDb, $ResourceLevelsTable, ResourceLevelRow>,
          ),
          ResourceLevelRow,
          PrefetchHooks Function()
        > {
  $$ResourceLevelsTableTableManager(_$AppDb db, $ResourceLevelsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ResourceLevelsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ResourceLevelsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ResourceLevelsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<ResourceKind> resource = const Value.absent(),
                Value<double> level = const Value.absent(),
                Value<DateTime> asOf = const Value.absent(),
                Value<String?> lastEntryId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ResourceLevelsCompanion(
                resource: resource,
                level: level,
                asOf: asOf,
                lastEntryId: lastEntryId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required ResourceKind resource,
                required double level,
                required DateTime asOf,
                Value<String?> lastEntryId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ResourceLevelsCompanion.insert(
                resource: resource,
                level: level,
                asOf: asOf,
                lastEntryId: lastEntryId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ResourceLevelsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDb,
      $ResourceLevelsTable,
      ResourceLevelRow,
      $$ResourceLevelsTableFilterComposer,
      $$ResourceLevelsTableOrderingComposer,
      $$ResourceLevelsTableAnnotationComposer,
      $$ResourceLevelsTableCreateCompanionBuilder,
      $$ResourceLevelsTableUpdateCompanionBuilder,
      (
        ResourceLevelRow,
        BaseReferences<_$AppDb, $ResourceLevelsTable, ResourceLevelRow>,
      ),
      ResourceLevelRow,
      PrefetchHooks Function()
    >;
typedef $$OutboxTableCreateCompanionBuilder =
    OutboxCompanion Function({
      Value<String> id,
      required String entity,
      required String entityId,
      required String payload,
      required DateTime createdAt,
      Value<int> attempts,
      required DateTime nextRetryAt,
      Value<String?> failureReason,
      Value<int> rowid,
    });
typedef $$OutboxTableUpdateCompanionBuilder =
    OutboxCompanion Function({
      Value<String> id,
      Value<String> entity,
      Value<String> entityId,
      Value<String> payload,
      Value<DateTime> createdAt,
      Value<int> attempts,
      Value<DateTime> nextRetryAt,
      Value<String?> failureReason,
      Value<int> rowid,
    });

class $$OutboxTableFilterComposer extends Composer<_$AppDb, $OutboxTable> {
  $$OutboxTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get entity => $composableBuilder(
    column: $table.entity,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get entityId => $composableBuilder(
    column: $table.entityId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get attempts => $composableBuilder(
    column: $table.attempts,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get nextRetryAt => $composableBuilder(
    column: $table.nextRetryAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get failureReason => $composableBuilder(
    column: $table.failureReason,
    builder: (column) => ColumnFilters(column),
  );
}

class $$OutboxTableOrderingComposer extends Composer<_$AppDb, $OutboxTable> {
  $$OutboxTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get entity => $composableBuilder(
    column: $table.entity,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get entityId => $composableBuilder(
    column: $table.entityId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get attempts => $composableBuilder(
    column: $table.attempts,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get nextRetryAt => $composableBuilder(
    column: $table.nextRetryAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get failureReason => $composableBuilder(
    column: $table.failureReason,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$OutboxTableAnnotationComposer extends Composer<_$AppDb, $OutboxTable> {
  $$OutboxTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get entity =>
      $composableBuilder(column: $table.entity, builder: (column) => column);

  GeneratedColumn<String> get entityId =>
      $composableBuilder(column: $table.entityId, builder: (column) => column);

  GeneratedColumn<String> get payload =>
      $composableBuilder(column: $table.payload, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get attempts =>
      $composableBuilder(column: $table.attempts, builder: (column) => column);

  GeneratedColumn<DateTime> get nextRetryAt => $composableBuilder(
    column: $table.nextRetryAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get failureReason => $composableBuilder(
    column: $table.failureReason,
    builder: (column) => column,
  );
}

class $$OutboxTableTableManager
    extends
        RootTableManager<
          _$AppDb,
          $OutboxTable,
          OutboxRow,
          $$OutboxTableFilterComposer,
          $$OutboxTableOrderingComposer,
          $$OutboxTableAnnotationComposer,
          $$OutboxTableCreateCompanionBuilder,
          $$OutboxTableUpdateCompanionBuilder,
          (OutboxRow, BaseReferences<_$AppDb, $OutboxTable, OutboxRow>),
          OutboxRow,
          PrefetchHooks Function()
        > {
  $$OutboxTableTableManager(_$AppDb db, $OutboxTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$OutboxTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$OutboxTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$OutboxTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> entity = const Value.absent(),
                Value<String> entityId = const Value.absent(),
                Value<String> payload = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> attempts = const Value.absent(),
                Value<DateTime> nextRetryAt = const Value.absent(),
                Value<String?> failureReason = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => OutboxCompanion(
                id: id,
                entity: entity,
                entityId: entityId,
                payload: payload,
                createdAt: createdAt,
                attempts: attempts,
                nextRetryAt: nextRetryAt,
                failureReason: failureReason,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                required String entity,
                required String entityId,
                required String payload,
                required DateTime createdAt,
                Value<int> attempts = const Value.absent(),
                required DateTime nextRetryAt,
                Value<String?> failureReason = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => OutboxCompanion.insert(
                id: id,
                entity: entity,
                entityId: entityId,
                payload: payload,
                createdAt: createdAt,
                attempts: attempts,
                nextRetryAt: nextRetryAt,
                failureReason: failureReason,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$OutboxTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDb,
      $OutboxTable,
      OutboxRow,
      $$OutboxTableFilterComposer,
      $$OutboxTableOrderingComposer,
      $$OutboxTableAnnotationComposer,
      $$OutboxTableCreateCompanionBuilder,
      $$OutboxTableUpdateCompanionBuilder,
      (OutboxRow, BaseReferences<_$AppDb, $OutboxTable, OutboxRow>),
      OutboxRow,
      PrefetchHooks Function()
    >;
typedef $$ServicePointsTableCreateCompanionBuilder =
    ServicePointsCompanion Function({
      required String id,
      required String name,
      required ServiceKind kind,
      required double lat,
      required double lon,
      Value<String> services,
      Value<bool> isFree,
      Value<int?> heightBarrierCm,
      Value<DateTime?> lastConfirmedAt,
      Value<int> confirmations,
      Value<DateTime?> blockedAt,
      Value<String> source,
      Value<String> licence,
      Value<String> attributes,
      required DateTime updatedAt,
      Value<DateTime?> deletedAt,
      Value<int> rowid,
    });
typedef $$ServicePointsTableUpdateCompanionBuilder =
    ServicePointsCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<ServiceKind> kind,
      Value<double> lat,
      Value<double> lon,
      Value<String> services,
      Value<bool> isFree,
      Value<int?> heightBarrierCm,
      Value<DateTime?> lastConfirmedAt,
      Value<int> confirmations,
      Value<DateTime?> blockedAt,
      Value<String> source,
      Value<String> licence,
      Value<String> attributes,
      Value<DateTime> updatedAt,
      Value<DateTime?> deletedAt,
      Value<int> rowid,
    });

final class $$ServicePointsTableReferences
    extends BaseReferences<_$AppDb, $ServicePointsTable, ServicePointRow> {
  $$ServicePointsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static MultiTypedResultKey<$ServiceReportsTable, List<ServiceReportRow>>
  _serviceReportsRefsTable(_$AppDb db) => MultiTypedResultKey.fromTable(
    db.serviceReports,
    aliasName: 'service_points__id__service_reports__service_point_id',
  );

  $$ServiceReportsTableProcessedTableManager get serviceReportsRefs {
    final manager = $$ServiceReportsTableTableManager(
      $_db,
      $_db.serviceReports,
    ).filter((f) => f.servicePointId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_serviceReportsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$ServicePointsTableFilterComposer
    extends Composer<_$AppDb, $ServicePointsTable> {
  $$ServicePointsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<ServiceKind, ServiceKind, String> get kind =>
      $composableBuilder(
        column: $table.kind,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<double> get lat => $composableBuilder(
    column: $table.lat,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get lon => $composableBuilder(
    column: $table.lon,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get services => $composableBuilder(
    column: $table.services,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isFree => $composableBuilder(
    column: $table.isFree,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get heightBarrierCm => $composableBuilder(
    column: $table.heightBarrierCm,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastConfirmedAt => $composableBuilder(
    column: $table.lastConfirmedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get confirmations => $composableBuilder(
    column: $table.confirmations,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get blockedAt => $composableBuilder(
    column: $table.blockedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get licence => $composableBuilder(
    column: $table.licence,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get attributes => $composableBuilder(
    column: $table.attributes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> serviceReportsRefs(
    Expression<bool> Function($$ServiceReportsTableFilterComposer f) f,
  ) {
    final $$ServiceReportsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.serviceReports,
      getReferencedColumn: (t) => t.servicePointId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ServiceReportsTableFilterComposer(
            $db: $db,
            $table: $db.serviceReports,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ServicePointsTableOrderingComposer
    extends Composer<_$AppDb, $ServicePointsTable> {
  $$ServicePointsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get lat => $composableBuilder(
    column: $table.lat,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get lon => $composableBuilder(
    column: $table.lon,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get services => $composableBuilder(
    column: $table.services,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isFree => $composableBuilder(
    column: $table.isFree,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get heightBarrierCm => $composableBuilder(
    column: $table.heightBarrierCm,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastConfirmedAt => $composableBuilder(
    column: $table.lastConfirmedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get confirmations => $composableBuilder(
    column: $table.confirmations,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get blockedAt => $composableBuilder(
    column: $table.blockedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get licence => $composableBuilder(
    column: $table.licence,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get attributes => $composableBuilder(
    column: $table.attributes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ServicePointsTableAnnotationComposer
    extends Composer<_$AppDb, $ServicePointsTable> {
  $$ServicePointsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumnWithTypeConverter<ServiceKind, String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<double> get lat =>
      $composableBuilder(column: $table.lat, builder: (column) => column);

  GeneratedColumn<double> get lon =>
      $composableBuilder(column: $table.lon, builder: (column) => column);

  GeneratedColumn<String> get services =>
      $composableBuilder(column: $table.services, builder: (column) => column);

  GeneratedColumn<bool> get isFree =>
      $composableBuilder(column: $table.isFree, builder: (column) => column);

  GeneratedColumn<int> get heightBarrierCm => $composableBuilder(
    column: $table.heightBarrierCm,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get lastConfirmedAt => $composableBuilder(
    column: $table.lastConfirmedAt,
    builder: (column) => column,
  );

  GeneratedColumn<int> get confirmations => $composableBuilder(
    column: $table.confirmations,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get blockedAt =>
      $composableBuilder(column: $table.blockedAt, builder: (column) => column);

  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<String> get licence =>
      $composableBuilder(column: $table.licence, builder: (column) => column);

  GeneratedColumn<String> get attributes => $composableBuilder(
    column: $table.attributes,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  Expression<T> serviceReportsRefs<T extends Object>(
    Expression<T> Function($$ServiceReportsTableAnnotationComposer a) f,
  ) {
    final $$ServiceReportsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.serviceReports,
      getReferencedColumn: (t) => t.servicePointId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ServiceReportsTableAnnotationComposer(
            $db: $db,
            $table: $db.serviceReports,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ServicePointsTableTableManager
    extends
        RootTableManager<
          _$AppDb,
          $ServicePointsTable,
          ServicePointRow,
          $$ServicePointsTableFilterComposer,
          $$ServicePointsTableOrderingComposer,
          $$ServicePointsTableAnnotationComposer,
          $$ServicePointsTableCreateCompanionBuilder,
          $$ServicePointsTableUpdateCompanionBuilder,
          (ServicePointRow, $$ServicePointsTableReferences),
          ServicePointRow,
          PrefetchHooks Function({bool serviceReportsRefs})
        > {
  $$ServicePointsTableTableManager(_$AppDb db, $ServicePointsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ServicePointsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ServicePointsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ServicePointsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<ServiceKind> kind = const Value.absent(),
                Value<double> lat = const Value.absent(),
                Value<double> lon = const Value.absent(),
                Value<String> services = const Value.absent(),
                Value<bool> isFree = const Value.absent(),
                Value<int?> heightBarrierCm = const Value.absent(),
                Value<DateTime?> lastConfirmedAt = const Value.absent(),
                Value<int> confirmations = const Value.absent(),
                Value<DateTime?> blockedAt = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<String> licence = const Value.absent(),
                Value<String> attributes = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ServicePointsCompanion(
                id: id,
                name: name,
                kind: kind,
                lat: lat,
                lon: lon,
                services: services,
                isFree: isFree,
                heightBarrierCm: heightBarrierCm,
                lastConfirmedAt: lastConfirmedAt,
                confirmations: confirmations,
                blockedAt: blockedAt,
                source: source,
                licence: licence,
                attributes: attributes,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                required ServiceKind kind,
                required double lat,
                required double lon,
                Value<String> services = const Value.absent(),
                Value<bool> isFree = const Value.absent(),
                Value<int?> heightBarrierCm = const Value.absent(),
                Value<DateTime?> lastConfirmedAt = const Value.absent(),
                Value<int> confirmations = const Value.absent(),
                Value<DateTime?> blockedAt = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<String> licence = const Value.absent(),
                Value<String> attributes = const Value.absent(),
                required DateTime updatedAt,
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ServicePointsCompanion.insert(
                id: id,
                name: name,
                kind: kind,
                lat: lat,
                lon: lon,
                services: services,
                isFree: isFree,
                heightBarrierCm: heightBarrierCm,
                lastConfirmedAt: lastConfirmedAt,
                confirmations: confirmations,
                blockedAt: blockedAt,
                source: source,
                licence: licence,
                attributes: attributes,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$ServicePointsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({serviceReportsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (serviceReportsRefs) db.serviceReports,
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (serviceReportsRefs)
                    await $_getPrefetchedData<
                      ServicePointRow,
                      $ServicePointsTable,
                      ServiceReportRow
                    >(
                      currentTable: table,
                      referencedTable: $$ServicePointsTableReferences
                          ._serviceReportsRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$ServicePointsTableReferences(
                            db,
                            table,
                            p0,
                          ).serviceReportsRefs,
                      referencedItemsForCurrentItem: (item, referencedItems) =>
                          referencedItems.where(
                            (e) => e.servicePointId == item.id,
                          ),
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$ServicePointsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDb,
      $ServicePointsTable,
      ServicePointRow,
      $$ServicePointsTableFilterComposer,
      $$ServicePointsTableOrderingComposer,
      $$ServicePointsTableAnnotationComposer,
      $$ServicePointsTableCreateCompanionBuilder,
      $$ServicePointsTableUpdateCompanionBuilder,
      (ServicePointRow, $$ServicePointsTableReferences),
      ServicePointRow,
      PrefetchHooks Function({bool serviceReportsRefs})
    >;
typedef $$ServiceReportsTableCreateCompanionBuilder =
    ServiceReportsCompanion Function({
      Value<String> id,
      required String servicePointId,
      required ReportVerdict verdict,
      Value<String?> note,
      required String dedupeKey,
      Value<String?> photoPath,
      Value<DateTime?> screenedAt,
      required DateTime occurredAt,
      Value<DateTime?> syncedAt,
      Value<int> rowid,
    });
typedef $$ServiceReportsTableUpdateCompanionBuilder =
    ServiceReportsCompanion Function({
      Value<String> id,
      Value<String> servicePointId,
      Value<ReportVerdict> verdict,
      Value<String?> note,
      Value<String> dedupeKey,
      Value<String?> photoPath,
      Value<DateTime?> screenedAt,
      Value<DateTime> occurredAt,
      Value<DateTime?> syncedAt,
      Value<int> rowid,
    });

final class $$ServiceReportsTableReferences
    extends BaseReferences<_$AppDb, $ServiceReportsTable, ServiceReportRow> {
  $$ServiceReportsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $ServicePointsTable _servicePointIdTable(_$AppDb db) => db
      .servicePoints
      .createAlias('service_reports__service_point_id__service_points__id');

  $$ServicePointsTableProcessedTableManager get servicePointId {
    final $_column = $_itemColumn<String>('service_point_id')!;

    final manager = $$ServicePointsTableTableManager(
      $_db,
      $_db.servicePoints,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_servicePointIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$ServiceReportsTableFilterComposer
    extends Composer<_$AppDb, $ServiceReportsTable> {
  $$ServiceReportsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<ReportVerdict, ReportVerdict, String>
  get verdict => $composableBuilder(
    column: $table.verdict,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get dedupeKey => $composableBuilder(
    column: $table.dedupeKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get photoPath => $composableBuilder(
    column: $table.photoPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get screenedAt => $composableBuilder(
    column: $table.screenedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get occurredAt => $composableBuilder(
    column: $table.occurredAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get syncedAt => $composableBuilder(
    column: $table.syncedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$ServicePointsTableFilterComposer get servicePointId {
    final $$ServicePointsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.servicePointId,
      referencedTable: $db.servicePoints,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ServicePointsTableFilterComposer(
            $db: $db,
            $table: $db.servicePoints,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ServiceReportsTableOrderingComposer
    extends Composer<_$AppDb, $ServiceReportsTable> {
  $$ServiceReportsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get verdict => $composableBuilder(
    column: $table.verdict,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get dedupeKey => $composableBuilder(
    column: $table.dedupeKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get photoPath => $composableBuilder(
    column: $table.photoPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get screenedAt => $composableBuilder(
    column: $table.screenedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get occurredAt => $composableBuilder(
    column: $table.occurredAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get syncedAt => $composableBuilder(
    column: $table.syncedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$ServicePointsTableOrderingComposer get servicePointId {
    final $$ServicePointsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.servicePointId,
      referencedTable: $db.servicePoints,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ServicePointsTableOrderingComposer(
            $db: $db,
            $table: $db.servicePoints,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ServiceReportsTableAnnotationComposer
    extends Composer<_$AppDb, $ServiceReportsTable> {
  $$ServiceReportsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<ReportVerdict, String> get verdict =>
      $composableBuilder(column: $table.verdict, builder: (column) => column);

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<String> get dedupeKey =>
      $composableBuilder(column: $table.dedupeKey, builder: (column) => column);

  GeneratedColumn<String> get photoPath =>
      $composableBuilder(column: $table.photoPath, builder: (column) => column);

  GeneratedColumn<DateTime> get screenedAt => $composableBuilder(
    column: $table.screenedAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get occurredAt => $composableBuilder(
    column: $table.occurredAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get syncedAt =>
      $composableBuilder(column: $table.syncedAt, builder: (column) => column);

  $$ServicePointsTableAnnotationComposer get servicePointId {
    final $$ServicePointsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.servicePointId,
      referencedTable: $db.servicePoints,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ServicePointsTableAnnotationComposer(
            $db: $db,
            $table: $db.servicePoints,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ServiceReportsTableTableManager
    extends
        RootTableManager<
          _$AppDb,
          $ServiceReportsTable,
          ServiceReportRow,
          $$ServiceReportsTableFilterComposer,
          $$ServiceReportsTableOrderingComposer,
          $$ServiceReportsTableAnnotationComposer,
          $$ServiceReportsTableCreateCompanionBuilder,
          $$ServiceReportsTableUpdateCompanionBuilder,
          (ServiceReportRow, $$ServiceReportsTableReferences),
          ServiceReportRow,
          PrefetchHooks Function({bool servicePointId})
        > {
  $$ServiceReportsTableTableManager(_$AppDb db, $ServiceReportsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ServiceReportsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ServiceReportsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ServiceReportsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> servicePointId = const Value.absent(),
                Value<ReportVerdict> verdict = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<String> dedupeKey = const Value.absent(),
                Value<String?> photoPath = const Value.absent(),
                Value<DateTime?> screenedAt = const Value.absent(),
                Value<DateTime> occurredAt = const Value.absent(),
                Value<DateTime?> syncedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ServiceReportsCompanion(
                id: id,
                servicePointId: servicePointId,
                verdict: verdict,
                note: note,
                dedupeKey: dedupeKey,
                photoPath: photoPath,
                screenedAt: screenedAt,
                occurredAt: occurredAt,
                syncedAt: syncedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                required String servicePointId,
                required ReportVerdict verdict,
                Value<String?> note = const Value.absent(),
                required String dedupeKey,
                Value<String?> photoPath = const Value.absent(),
                Value<DateTime?> screenedAt = const Value.absent(),
                required DateTime occurredAt,
                Value<DateTime?> syncedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ServiceReportsCompanion.insert(
                id: id,
                servicePointId: servicePointId,
                verdict: verdict,
                note: note,
                dedupeKey: dedupeKey,
                photoPath: photoPath,
                screenedAt: screenedAt,
                occurredAt: occurredAt,
                syncedAt: syncedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$ServiceReportsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({servicePointId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (servicePointId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.servicePointId,
                                referencedTable: $$ServiceReportsTableReferences
                                    ._servicePointIdTable(db),
                                referencedColumn:
                                    $$ServiceReportsTableReferences
                                        ._servicePointIdTable(db)
                                        .id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$ServiceReportsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDb,
      $ServiceReportsTable,
      ServiceReportRow,
      $$ServiceReportsTableFilterComposer,
      $$ServiceReportsTableOrderingComposer,
      $$ServiceReportsTableAnnotationComposer,
      $$ServiceReportsTableCreateCompanionBuilder,
      $$ServiceReportsTableUpdateCompanionBuilder,
      (ServiceReportRow, $$ServiceReportsTableReferences),
      ServiceReportRow,
      PrefetchHooks Function({bool servicePointId})
    >;
typedef $$MapRegionsTableCreateCompanionBuilder =
    MapRegionsCompanion Function({
      Value<String> id,
      required String name,
      required double minLat,
      required double minLon,
      required double maxLat,
      required double maxLon,
      Value<int> minZoom,
      Value<int> maxZoom,
      Value<int?> tileRegionId,
      required int estimatedBytes,
      Value<int> actualBytes,
      Value<int> pointCount,
      Value<DateTime?> downloadedAt,
      required DateTime lastUsedAt,
      Value<int> rowid,
    });
typedef $$MapRegionsTableUpdateCompanionBuilder =
    MapRegionsCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<double> minLat,
      Value<double> minLon,
      Value<double> maxLat,
      Value<double> maxLon,
      Value<int> minZoom,
      Value<int> maxZoom,
      Value<int?> tileRegionId,
      Value<int> estimatedBytes,
      Value<int> actualBytes,
      Value<int> pointCount,
      Value<DateTime?> downloadedAt,
      Value<DateTime> lastUsedAt,
      Value<int> rowid,
    });

class $$MapRegionsTableFilterComposer
    extends Composer<_$AppDb, $MapRegionsTable> {
  $$MapRegionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get minLat => $composableBuilder(
    column: $table.minLat,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get minLon => $composableBuilder(
    column: $table.minLon,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get maxLat => $composableBuilder(
    column: $table.maxLat,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get maxLon => $composableBuilder(
    column: $table.maxLon,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get minZoom => $composableBuilder(
    column: $table.minZoom,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get maxZoom => $composableBuilder(
    column: $table.maxZoom,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get tileRegionId => $composableBuilder(
    column: $table.tileRegionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get estimatedBytes => $composableBuilder(
    column: $table.estimatedBytes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get actualBytes => $composableBuilder(
    column: $table.actualBytes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get pointCount => $composableBuilder(
    column: $table.pointCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get downloadedAt => $composableBuilder(
    column: $table.downloadedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastUsedAt => $composableBuilder(
    column: $table.lastUsedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MapRegionsTableOrderingComposer
    extends Composer<_$AppDb, $MapRegionsTable> {
  $$MapRegionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get minLat => $composableBuilder(
    column: $table.minLat,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get minLon => $composableBuilder(
    column: $table.minLon,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get maxLat => $composableBuilder(
    column: $table.maxLat,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get maxLon => $composableBuilder(
    column: $table.maxLon,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get minZoom => $composableBuilder(
    column: $table.minZoom,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get maxZoom => $composableBuilder(
    column: $table.maxZoom,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get tileRegionId => $composableBuilder(
    column: $table.tileRegionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get estimatedBytes => $composableBuilder(
    column: $table.estimatedBytes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get actualBytes => $composableBuilder(
    column: $table.actualBytes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get pointCount => $composableBuilder(
    column: $table.pointCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get downloadedAt => $composableBuilder(
    column: $table.downloadedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastUsedAt => $composableBuilder(
    column: $table.lastUsedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MapRegionsTableAnnotationComposer
    extends Composer<_$AppDb, $MapRegionsTable> {
  $$MapRegionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<double> get minLat =>
      $composableBuilder(column: $table.minLat, builder: (column) => column);

  GeneratedColumn<double> get minLon =>
      $composableBuilder(column: $table.minLon, builder: (column) => column);

  GeneratedColumn<double> get maxLat =>
      $composableBuilder(column: $table.maxLat, builder: (column) => column);

  GeneratedColumn<double> get maxLon =>
      $composableBuilder(column: $table.maxLon, builder: (column) => column);

  GeneratedColumn<int> get minZoom =>
      $composableBuilder(column: $table.minZoom, builder: (column) => column);

  GeneratedColumn<int> get maxZoom =>
      $composableBuilder(column: $table.maxZoom, builder: (column) => column);

  GeneratedColumn<int> get tileRegionId => $composableBuilder(
    column: $table.tileRegionId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get estimatedBytes => $composableBuilder(
    column: $table.estimatedBytes,
    builder: (column) => column,
  );

  GeneratedColumn<int> get actualBytes => $composableBuilder(
    column: $table.actualBytes,
    builder: (column) => column,
  );

  GeneratedColumn<int> get pointCount => $composableBuilder(
    column: $table.pointCount,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get downloadedAt => $composableBuilder(
    column: $table.downloadedAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get lastUsedAt => $composableBuilder(
    column: $table.lastUsedAt,
    builder: (column) => column,
  );
}

class $$MapRegionsTableTableManager
    extends
        RootTableManager<
          _$AppDb,
          $MapRegionsTable,
          MapRegionRow,
          $$MapRegionsTableFilterComposer,
          $$MapRegionsTableOrderingComposer,
          $$MapRegionsTableAnnotationComposer,
          $$MapRegionsTableCreateCompanionBuilder,
          $$MapRegionsTableUpdateCompanionBuilder,
          (
            MapRegionRow,
            BaseReferences<_$AppDb, $MapRegionsTable, MapRegionRow>,
          ),
          MapRegionRow,
          PrefetchHooks Function()
        > {
  $$MapRegionsTableTableManager(_$AppDb db, $MapRegionsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MapRegionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MapRegionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MapRegionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<double> minLat = const Value.absent(),
                Value<double> minLon = const Value.absent(),
                Value<double> maxLat = const Value.absent(),
                Value<double> maxLon = const Value.absent(),
                Value<int> minZoom = const Value.absent(),
                Value<int> maxZoom = const Value.absent(),
                Value<int?> tileRegionId = const Value.absent(),
                Value<int> estimatedBytes = const Value.absent(),
                Value<int> actualBytes = const Value.absent(),
                Value<int> pointCount = const Value.absent(),
                Value<DateTime?> downloadedAt = const Value.absent(),
                Value<DateTime> lastUsedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MapRegionsCompanion(
                id: id,
                name: name,
                minLat: minLat,
                minLon: minLon,
                maxLat: maxLat,
                maxLon: maxLon,
                minZoom: minZoom,
                maxZoom: maxZoom,
                tileRegionId: tileRegionId,
                estimatedBytes: estimatedBytes,
                actualBytes: actualBytes,
                pointCount: pointCount,
                downloadedAt: downloadedAt,
                lastUsedAt: lastUsedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                required String name,
                required double minLat,
                required double minLon,
                required double maxLat,
                required double maxLon,
                Value<int> minZoom = const Value.absent(),
                Value<int> maxZoom = const Value.absent(),
                Value<int?> tileRegionId = const Value.absent(),
                required int estimatedBytes,
                Value<int> actualBytes = const Value.absent(),
                Value<int> pointCount = const Value.absent(),
                Value<DateTime?> downloadedAt = const Value.absent(),
                required DateTime lastUsedAt,
                Value<int> rowid = const Value.absent(),
              }) => MapRegionsCompanion.insert(
                id: id,
                name: name,
                minLat: minLat,
                minLon: minLon,
                maxLat: maxLat,
                maxLon: maxLon,
                minZoom: minZoom,
                maxZoom: maxZoom,
                tileRegionId: tileRegionId,
                estimatedBytes: estimatedBytes,
                actualBytes: actualBytes,
                pointCount: pointCount,
                downloadedAt: downloadedAt,
                lastUsedAt: lastUsedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MapRegionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDb,
      $MapRegionsTable,
      MapRegionRow,
      $$MapRegionsTableFilterComposer,
      $$MapRegionsTableOrderingComposer,
      $$MapRegionsTableAnnotationComposer,
      $$MapRegionsTableCreateCompanionBuilder,
      $$MapRegionsTableUpdateCompanionBuilder,
      (MapRegionRow, BaseReferences<_$AppDb, $MapRegionsTable, MapRegionRow>),
      MapRegionRow,
      PrefetchHooks Function()
    >;
typedef $$ForecastCacheTableCreateCompanionBuilder =
    ForecastCacheCompanion Function({
      required String cell,
      required DateTime day,
      required String payload,
      required DateTime fetchedAt,
      Value<int> ttlSeconds,
      Value<int> rowid,
    });
typedef $$ForecastCacheTableUpdateCompanionBuilder =
    ForecastCacheCompanion Function({
      Value<String> cell,
      Value<DateTime> day,
      Value<String> payload,
      Value<DateTime> fetchedAt,
      Value<int> ttlSeconds,
      Value<int> rowid,
    });

class $$ForecastCacheTableFilterComposer
    extends Composer<_$AppDb, $ForecastCacheTable> {
  $$ForecastCacheTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get cell => $composableBuilder(
    column: $table.cell,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get day => $composableBuilder(
    column: $table.day,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get fetchedAt => $composableBuilder(
    column: $table.fetchedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get ttlSeconds => $composableBuilder(
    column: $table.ttlSeconds,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ForecastCacheTableOrderingComposer
    extends Composer<_$AppDb, $ForecastCacheTable> {
  $$ForecastCacheTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get cell => $composableBuilder(
    column: $table.cell,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get day => $composableBuilder(
    column: $table.day,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get fetchedAt => $composableBuilder(
    column: $table.fetchedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get ttlSeconds => $composableBuilder(
    column: $table.ttlSeconds,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ForecastCacheTableAnnotationComposer
    extends Composer<_$AppDb, $ForecastCacheTable> {
  $$ForecastCacheTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get cell =>
      $composableBuilder(column: $table.cell, builder: (column) => column);

  GeneratedColumn<DateTime> get day =>
      $composableBuilder(column: $table.day, builder: (column) => column);

  GeneratedColumn<String> get payload =>
      $composableBuilder(column: $table.payload, builder: (column) => column);

  GeneratedColumn<DateTime> get fetchedAt =>
      $composableBuilder(column: $table.fetchedAt, builder: (column) => column);

  GeneratedColumn<int> get ttlSeconds => $composableBuilder(
    column: $table.ttlSeconds,
    builder: (column) => column,
  );
}

class $$ForecastCacheTableTableManager
    extends
        RootTableManager<
          _$AppDb,
          $ForecastCacheTable,
          ForecastCacheRow,
          $$ForecastCacheTableFilterComposer,
          $$ForecastCacheTableOrderingComposer,
          $$ForecastCacheTableAnnotationComposer,
          $$ForecastCacheTableCreateCompanionBuilder,
          $$ForecastCacheTableUpdateCompanionBuilder,
          (
            ForecastCacheRow,
            BaseReferences<_$AppDb, $ForecastCacheTable, ForecastCacheRow>,
          ),
          ForecastCacheRow,
          PrefetchHooks Function()
        > {
  $$ForecastCacheTableTableManager(_$AppDb db, $ForecastCacheTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ForecastCacheTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ForecastCacheTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ForecastCacheTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> cell = const Value.absent(),
                Value<DateTime> day = const Value.absent(),
                Value<String> payload = const Value.absent(),
                Value<DateTime> fetchedAt = const Value.absent(),
                Value<int> ttlSeconds = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ForecastCacheCompanion(
                cell: cell,
                day: day,
                payload: payload,
                fetchedAt: fetchedAt,
                ttlSeconds: ttlSeconds,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String cell,
                required DateTime day,
                required String payload,
                required DateTime fetchedAt,
                Value<int> ttlSeconds = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ForecastCacheCompanion.insert(
                cell: cell,
                day: day,
                payload: payload,
                fetchedAt: fetchedAt,
                ttlSeconds: ttlSeconds,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ForecastCacheTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDb,
      $ForecastCacheTable,
      ForecastCacheRow,
      $$ForecastCacheTableFilterComposer,
      $$ForecastCacheTableOrderingComposer,
      $$ForecastCacheTableAnnotationComposer,
      $$ForecastCacheTableCreateCompanionBuilder,
      $$ForecastCacheTableUpdateCompanionBuilder,
      (
        ForecastCacheRow,
        BaseReferences<_$AppDb, $ForecastCacheTable, ForecastCacheRow>,
      ),
      ForecastCacheRow,
      PrefetchHooks Function()
    >;
typedef $$DayContextsTableCreateCompanionBuilder =
    DayContextsCompanion Function({
      required DateTime day,
      required DayMode mode,
      required double driveHours,
      required double kilometres,
      Value<int> fixes,
      required double confidence,
      required String provenance,
      Value<double?> anchorLat,
      Value<double?> anchorLon,
      Value<DateTime?> anchorAt,
      Value<int> rowid,
    });
typedef $$DayContextsTableUpdateCompanionBuilder =
    DayContextsCompanion Function({
      Value<DateTime> day,
      Value<DayMode> mode,
      Value<double> driveHours,
      Value<double> kilometres,
      Value<int> fixes,
      Value<double> confidence,
      Value<String> provenance,
      Value<double?> anchorLat,
      Value<double?> anchorLon,
      Value<DateTime?> anchorAt,
      Value<int> rowid,
    });

class $$DayContextsTableFilterComposer
    extends Composer<_$AppDb, $DayContextsTable> {
  $$DayContextsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<DateTime> get day => $composableBuilder(
    column: $table.day,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DayMode, DayMode, String> get mode =>
      $composableBuilder(
        column: $table.mode,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<double> get driveHours => $composableBuilder(
    column: $table.driveHours,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get kilometres => $composableBuilder(
    column: $table.kilometres,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get fixes => $composableBuilder(
    column: $table.fixes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get confidence => $composableBuilder(
    column: $table.confidence,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get provenance => $composableBuilder(
    column: $table.provenance,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get anchorLat => $composableBuilder(
    column: $table.anchorLat,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get anchorLon => $composableBuilder(
    column: $table.anchorLon,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get anchorAt => $composableBuilder(
    column: $table.anchorAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$DayContextsTableOrderingComposer
    extends Composer<_$AppDb, $DayContextsTable> {
  $$DayContextsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<DateTime> get day => $composableBuilder(
    column: $table.day,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mode => $composableBuilder(
    column: $table.mode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get driveHours => $composableBuilder(
    column: $table.driveHours,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get kilometres => $composableBuilder(
    column: $table.kilometres,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get fixes => $composableBuilder(
    column: $table.fixes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get confidence => $composableBuilder(
    column: $table.confidence,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get provenance => $composableBuilder(
    column: $table.provenance,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get anchorLat => $composableBuilder(
    column: $table.anchorLat,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get anchorLon => $composableBuilder(
    column: $table.anchorLon,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get anchorAt => $composableBuilder(
    column: $table.anchorAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DayContextsTableAnnotationComposer
    extends Composer<_$AppDb, $DayContextsTable> {
  $$DayContextsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<DateTime> get day =>
      $composableBuilder(column: $table.day, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DayMode, String> get mode =>
      $composableBuilder(column: $table.mode, builder: (column) => column);

  GeneratedColumn<double> get driveHours => $composableBuilder(
    column: $table.driveHours,
    builder: (column) => column,
  );

  GeneratedColumn<double> get kilometres => $composableBuilder(
    column: $table.kilometres,
    builder: (column) => column,
  );

  GeneratedColumn<int> get fixes =>
      $composableBuilder(column: $table.fixes, builder: (column) => column);

  GeneratedColumn<double> get confidence => $composableBuilder(
    column: $table.confidence,
    builder: (column) => column,
  );

  GeneratedColumn<String> get provenance => $composableBuilder(
    column: $table.provenance,
    builder: (column) => column,
  );

  GeneratedColumn<double> get anchorLat =>
      $composableBuilder(column: $table.anchorLat, builder: (column) => column);

  GeneratedColumn<double> get anchorLon =>
      $composableBuilder(column: $table.anchorLon, builder: (column) => column);

  GeneratedColumn<DateTime> get anchorAt =>
      $composableBuilder(column: $table.anchorAt, builder: (column) => column);
}

class $$DayContextsTableTableManager
    extends
        RootTableManager<
          _$AppDb,
          $DayContextsTable,
          DayContextRow,
          $$DayContextsTableFilterComposer,
          $$DayContextsTableOrderingComposer,
          $$DayContextsTableAnnotationComposer,
          $$DayContextsTableCreateCompanionBuilder,
          $$DayContextsTableUpdateCompanionBuilder,
          (
            DayContextRow,
            BaseReferences<_$AppDb, $DayContextsTable, DayContextRow>,
          ),
          DayContextRow,
          PrefetchHooks Function()
        > {
  $$DayContextsTableTableManager(_$AppDb db, $DayContextsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DayContextsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DayContextsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DayContextsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<DateTime> day = const Value.absent(),
                Value<DayMode> mode = const Value.absent(),
                Value<double> driveHours = const Value.absent(),
                Value<double> kilometres = const Value.absent(),
                Value<int> fixes = const Value.absent(),
                Value<double> confidence = const Value.absent(),
                Value<String> provenance = const Value.absent(),
                Value<double?> anchorLat = const Value.absent(),
                Value<double?> anchorLon = const Value.absent(),
                Value<DateTime?> anchorAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DayContextsCompanion(
                day: day,
                mode: mode,
                driveHours: driveHours,
                kilometres: kilometres,
                fixes: fixes,
                confidence: confidence,
                provenance: provenance,
                anchorLat: anchorLat,
                anchorLon: anchorLon,
                anchorAt: anchorAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required DateTime day,
                required DayMode mode,
                required double driveHours,
                required double kilometres,
                Value<int> fixes = const Value.absent(),
                required double confidence,
                required String provenance,
                Value<double?> anchorLat = const Value.absent(),
                Value<double?> anchorLon = const Value.absent(),
                Value<DateTime?> anchorAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DayContextsCompanion.insert(
                day: day,
                mode: mode,
                driveHours: driveHours,
                kilometres: kilometres,
                fixes: fixes,
                confidence: confidence,
                provenance: provenance,
                anchorLat: anchorLat,
                anchorLon: anchorLon,
                anchorAt: anchorAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$DayContextsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDb,
      $DayContextsTable,
      DayContextRow,
      $$DayContextsTableFilterComposer,
      $$DayContextsTableOrderingComposer,
      $$DayContextsTableAnnotationComposer,
      $$DayContextsTableCreateCompanionBuilder,
      $$DayContextsTableUpdateCompanionBuilder,
      (
        DayContextRow,
        BaseReferences<_$AppDb, $DayContextsTable, DayContextRow>,
      ),
      DayContextRow,
      PrefetchHooks Function()
    >;
typedef $$NotificationsTableCreateCompanionBuilder =
    NotificationsCompanion Function({
      required String id,
      required String category,
      required DateTime firesAt,
      required DateTime scheduledAt,
      Value<int> rowid,
    });
typedef $$NotificationsTableUpdateCompanionBuilder =
    NotificationsCompanion Function({
      Value<String> id,
      Value<String> category,
      Value<DateTime> firesAt,
      Value<DateTime> scheduledAt,
      Value<int> rowid,
    });

class $$NotificationsTableFilterComposer
    extends Composer<_$AppDb, $NotificationsTable> {
  $$NotificationsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get firesAt => $composableBuilder(
    column: $table.firesAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get scheduledAt => $composableBuilder(
    column: $table.scheduledAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$NotificationsTableOrderingComposer
    extends Composer<_$AppDb, $NotificationsTable> {
  $$NotificationsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get firesAt => $composableBuilder(
    column: $table.firesAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get scheduledAt => $composableBuilder(
    column: $table.scheduledAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$NotificationsTableAnnotationComposer
    extends Composer<_$AppDb, $NotificationsTable> {
  $$NotificationsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => column);

  GeneratedColumn<DateTime> get firesAt =>
      $composableBuilder(column: $table.firesAt, builder: (column) => column);

  GeneratedColumn<DateTime> get scheduledAt => $composableBuilder(
    column: $table.scheduledAt,
    builder: (column) => column,
  );
}

class $$NotificationsTableTableManager
    extends
        RootTableManager<
          _$AppDb,
          $NotificationsTable,
          NotificationRow,
          $$NotificationsTableFilterComposer,
          $$NotificationsTableOrderingComposer,
          $$NotificationsTableAnnotationComposer,
          $$NotificationsTableCreateCompanionBuilder,
          $$NotificationsTableUpdateCompanionBuilder,
          (
            NotificationRow,
            BaseReferences<_$AppDb, $NotificationsTable, NotificationRow>,
          ),
          NotificationRow,
          PrefetchHooks Function()
        > {
  $$NotificationsTableTableManager(_$AppDb db, $NotificationsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$NotificationsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$NotificationsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$NotificationsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> category = const Value.absent(),
                Value<DateTime> firesAt = const Value.absent(),
                Value<DateTime> scheduledAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => NotificationsCompanion(
                id: id,
                category: category,
                firesAt: firesAt,
                scheduledAt: scheduledAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String category,
                required DateTime firesAt,
                required DateTime scheduledAt,
                Value<int> rowid = const Value.absent(),
              }) => NotificationsCompanion.insert(
                id: id,
                category: category,
                firesAt: firesAt,
                scheduledAt: scheduledAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$NotificationsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDb,
      $NotificationsTable,
      NotificationRow,
      $$NotificationsTableFilterComposer,
      $$NotificationsTableOrderingComposer,
      $$NotificationsTableAnnotationComposer,
      $$NotificationsTableCreateCompanionBuilder,
      $$NotificationsTableUpdateCompanionBuilder,
      (
        NotificationRow,
        BaseReferences<_$AppDb, $NotificationsTable, NotificationRow>,
      ),
      NotificationRow,
      PrefetchHooks Function()
    >;
typedef $$IdentitiesTableCreateCompanionBuilder =
    IdentitiesCompanion Function({
      Value<int> id,
      required String anonymousId,
      required String deviceId,
      Value<String?> accountId,
      Value<AuthMethod?> method,
      Value<String?> sessionToken,
      Value<String?> pullCursor,
      Value<DateTime?> linkedAt,
      Value<DateTime?> installedAt,
      required DateTime updatedAt,
    });
typedef $$IdentitiesTableUpdateCompanionBuilder =
    IdentitiesCompanion Function({
      Value<int> id,
      Value<String> anonymousId,
      Value<String> deviceId,
      Value<String?> accountId,
      Value<AuthMethod?> method,
      Value<String?> sessionToken,
      Value<String?> pullCursor,
      Value<DateTime?> linkedAt,
      Value<DateTime?> installedAt,
      Value<DateTime> updatedAt,
    });

class $$IdentitiesTableFilterComposer
    extends Composer<_$AppDb, $IdentitiesTable> {
  $$IdentitiesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get anonymousId => $composableBuilder(
    column: $table.anonymousId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<AuthMethod?, AuthMethod, String> get method =>
      $composableBuilder(
        column: $table.method,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get sessionToken => $composableBuilder(
    column: $table.sessionToken,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get pullCursor => $composableBuilder(
    column: $table.pullCursor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get linkedAt => $composableBuilder(
    column: $table.linkedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get installedAt => $composableBuilder(
    column: $table.installedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$IdentitiesTableOrderingComposer
    extends Composer<_$AppDb, $IdentitiesTable> {
  $$IdentitiesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get anonymousId => $composableBuilder(
    column: $table.anonymousId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get method => $composableBuilder(
    column: $table.method,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sessionToken => $composableBuilder(
    column: $table.sessionToken,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get pullCursor => $composableBuilder(
    column: $table.pullCursor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get linkedAt => $composableBuilder(
    column: $table.linkedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get installedAt => $composableBuilder(
    column: $table.installedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$IdentitiesTableAnnotationComposer
    extends Composer<_$AppDb, $IdentitiesTable> {
  $$IdentitiesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get anonymousId => $composableBuilder(
    column: $table.anonymousId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get deviceId =>
      $composableBuilder(column: $table.deviceId, builder: (column) => column);

  GeneratedColumn<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumnWithTypeConverter<AuthMethod?, String> get method =>
      $composableBuilder(column: $table.method, builder: (column) => column);

  GeneratedColumn<String> get sessionToken => $composableBuilder(
    column: $table.sessionToken,
    builder: (column) => column,
  );

  GeneratedColumn<String> get pullCursor => $composableBuilder(
    column: $table.pullCursor,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get linkedAt =>
      $composableBuilder(column: $table.linkedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get installedAt => $composableBuilder(
    column: $table.installedAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$IdentitiesTableTableManager
    extends
        RootTableManager<
          _$AppDb,
          $IdentitiesTable,
          IdentityRow,
          $$IdentitiesTableFilterComposer,
          $$IdentitiesTableOrderingComposer,
          $$IdentitiesTableAnnotationComposer,
          $$IdentitiesTableCreateCompanionBuilder,
          $$IdentitiesTableUpdateCompanionBuilder,
          (IdentityRow, BaseReferences<_$AppDb, $IdentitiesTable, IdentityRow>),
          IdentityRow,
          PrefetchHooks Function()
        > {
  $$IdentitiesTableTableManager(_$AppDb db, $IdentitiesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$IdentitiesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$IdentitiesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$IdentitiesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> anonymousId = const Value.absent(),
                Value<String> deviceId = const Value.absent(),
                Value<String?> accountId = const Value.absent(),
                Value<AuthMethod?> method = const Value.absent(),
                Value<String?> sessionToken = const Value.absent(),
                Value<String?> pullCursor = const Value.absent(),
                Value<DateTime?> linkedAt = const Value.absent(),
                Value<DateTime?> installedAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
              }) => IdentitiesCompanion(
                id: id,
                anonymousId: anonymousId,
                deviceId: deviceId,
                accountId: accountId,
                method: method,
                sessionToken: sessionToken,
                pullCursor: pullCursor,
                linkedAt: linkedAt,
                installedAt: installedAt,
                updatedAt: updatedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String anonymousId,
                required String deviceId,
                Value<String?> accountId = const Value.absent(),
                Value<AuthMethod?> method = const Value.absent(),
                Value<String?> sessionToken = const Value.absent(),
                Value<String?> pullCursor = const Value.absent(),
                Value<DateTime?> linkedAt = const Value.absent(),
                Value<DateTime?> installedAt = const Value.absent(),
                required DateTime updatedAt,
              }) => IdentitiesCompanion.insert(
                id: id,
                anonymousId: anonymousId,
                deviceId: deviceId,
                accountId: accountId,
                method: method,
                sessionToken: sessionToken,
                pullCursor: pullCursor,
                linkedAt: linkedAt,
                installedAt: installedAt,
                updatedAt: updatedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$IdentitiesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDb,
      $IdentitiesTable,
      IdentityRow,
      $$IdentitiesTableFilterComposer,
      $$IdentitiesTableOrderingComposer,
      $$IdentitiesTableAnnotationComposer,
      $$IdentitiesTableCreateCompanionBuilder,
      $$IdentitiesTableUpdateCompanionBuilder,
      (IdentityRow, BaseReferences<_$AppDb, $IdentitiesTable, IdentityRow>),
      IdentityRow,
      PrefetchHooks Function()
    >;
typedef $$EntitlementsTableCreateCompanionBuilder =
    EntitlementsCompanion Function({
      Value<int> id,
      required EntitlementState state,
      Value<String?> productId,
      Value<DateTime?> expiresAt,
      Value<bool> willRenew,
      Value<bool> trialConsumed,
      required DateTime checkedAt,
    });
typedef $$EntitlementsTableUpdateCompanionBuilder =
    EntitlementsCompanion Function({
      Value<int> id,
      Value<EntitlementState> state,
      Value<String?> productId,
      Value<DateTime?> expiresAt,
      Value<bool> willRenew,
      Value<bool> trialConsumed,
      Value<DateTime> checkedAt,
    });

class $$EntitlementsTableFilterComposer
    extends Composer<_$AppDb, $EntitlementsTable> {
  $$EntitlementsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<EntitlementState, EntitlementState, String>
  get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<String> get productId => $composableBuilder(
    column: $table.productId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get expiresAt => $composableBuilder(
    column: $table.expiresAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get willRenew => $composableBuilder(
    column: $table.willRenew,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get trialConsumed => $composableBuilder(
    column: $table.trialConsumed,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get checkedAt => $composableBuilder(
    column: $table.checkedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$EntitlementsTableOrderingComposer
    extends Composer<_$AppDb, $EntitlementsTable> {
  $$EntitlementsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get productId => $composableBuilder(
    column: $table.productId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get expiresAt => $composableBuilder(
    column: $table.expiresAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get willRenew => $composableBuilder(
    column: $table.willRenew,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get trialConsumed => $composableBuilder(
    column: $table.trialConsumed,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get checkedAt => $composableBuilder(
    column: $table.checkedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$EntitlementsTableAnnotationComposer
    extends Composer<_$AppDb, $EntitlementsTable> {
  $$EntitlementsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<EntitlementState, String> get state =>
      $composableBuilder(column: $table.state, builder: (column) => column);

  GeneratedColumn<String> get productId =>
      $composableBuilder(column: $table.productId, builder: (column) => column);

  GeneratedColumn<DateTime> get expiresAt =>
      $composableBuilder(column: $table.expiresAt, builder: (column) => column);

  GeneratedColumn<bool> get willRenew =>
      $composableBuilder(column: $table.willRenew, builder: (column) => column);

  GeneratedColumn<bool> get trialConsumed => $composableBuilder(
    column: $table.trialConsumed,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get checkedAt =>
      $composableBuilder(column: $table.checkedAt, builder: (column) => column);
}

class $$EntitlementsTableTableManager
    extends
        RootTableManager<
          _$AppDb,
          $EntitlementsTable,
          EntitlementRow,
          $$EntitlementsTableFilterComposer,
          $$EntitlementsTableOrderingComposer,
          $$EntitlementsTableAnnotationComposer,
          $$EntitlementsTableCreateCompanionBuilder,
          $$EntitlementsTableUpdateCompanionBuilder,
          (
            EntitlementRow,
            BaseReferences<_$AppDb, $EntitlementsTable, EntitlementRow>,
          ),
          EntitlementRow,
          PrefetchHooks Function()
        > {
  $$EntitlementsTableTableManager(_$AppDb db, $EntitlementsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$EntitlementsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$EntitlementsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$EntitlementsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<EntitlementState> state = const Value.absent(),
                Value<String?> productId = const Value.absent(),
                Value<DateTime?> expiresAt = const Value.absent(),
                Value<bool> willRenew = const Value.absent(),
                Value<bool> trialConsumed = const Value.absent(),
                Value<DateTime> checkedAt = const Value.absent(),
              }) => EntitlementsCompanion(
                id: id,
                state: state,
                productId: productId,
                expiresAt: expiresAt,
                willRenew: willRenew,
                trialConsumed: trialConsumed,
                checkedAt: checkedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required EntitlementState state,
                Value<String?> productId = const Value.absent(),
                Value<DateTime?> expiresAt = const Value.absent(),
                Value<bool> willRenew = const Value.absent(),
                Value<bool> trialConsumed = const Value.absent(),
                required DateTime checkedAt,
              }) => EntitlementsCompanion.insert(
                id: id,
                state: state,
                productId: productId,
                expiresAt: expiresAt,
                willRenew: willRenew,
                trialConsumed: trialConsumed,
                checkedAt: checkedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$EntitlementsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDb,
      $EntitlementsTable,
      EntitlementRow,
      $$EntitlementsTableFilterComposer,
      $$EntitlementsTableOrderingComposer,
      $$EntitlementsTableAnnotationComposer,
      $$EntitlementsTableCreateCompanionBuilder,
      $$EntitlementsTableUpdateCompanionBuilder,
      (
        EntitlementRow,
        BaseReferences<_$AppDb, $EntitlementsTable, EntitlementRow>,
      ),
      EntitlementRow,
      PrefetchHooks Function()
    >;

class $AppDbManager {
  final _$AppDb _db;
  $AppDbManager(this._db);
  $$VanProfilesTableTableManager get vanProfiles =>
      $$VanProfilesTableTableManager(_db, _db.vanProfiles);
  $$LogEntriesTableTableManager get logEntries =>
      $$LogEntriesTableTableManager(_db, _db.logEntries);
  $$ResourceLevelsTableTableManager get resourceLevels =>
      $$ResourceLevelsTableTableManager(_db, _db.resourceLevels);
  $$OutboxTableTableManager get outbox =>
      $$OutboxTableTableManager(_db, _db.outbox);
  $$ServicePointsTableTableManager get servicePoints =>
      $$ServicePointsTableTableManager(_db, _db.servicePoints);
  $$ServiceReportsTableTableManager get serviceReports =>
      $$ServiceReportsTableTableManager(_db, _db.serviceReports);
  $$MapRegionsTableTableManager get mapRegions =>
      $$MapRegionsTableTableManager(_db, _db.mapRegions);
  $$ForecastCacheTableTableManager get forecastCache =>
      $$ForecastCacheTableTableManager(_db, _db.forecastCache);
  $$DayContextsTableTableManager get dayContexts =>
      $$DayContextsTableTableManager(_db, _db.dayContexts);
  $$NotificationsTableTableManager get notifications =>
      $$NotificationsTableTableManager(_db, _db.notifications);
  $$IdentitiesTableTableManager get identities =>
      $$IdentitiesTableTableManager(_db, _db.identities);
  $$EntitlementsTableTableManager get entitlements =>
      $$EntitlementsTableTableManager(_db, _db.entitlements);
}
