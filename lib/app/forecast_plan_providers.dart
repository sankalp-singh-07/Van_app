// Dawn headroom: what the plan starts from. Split out of
// `forecast_providers.dart` purely for size.
//
// A `part`, not a separate library: these providers are imported from
// `app/forecast_providers.dart` across the app, and moving them to another
// file must not move the import.
part of 'forecast_providers.dart';

/// Which resources we actually know the level of.
///
/// A van that has never logged a fill has no measured levels — the derived
/// table is seeded at zero, and reading that as "your tanks are empty" would
/// put a van that is fine on a screen telling it to stop today. So an unlogged
/// resource is assumed full, and [planAssumesFull] is how the screen says so
/// out loud instead of quietly presenting an assumption as a measurement.
final planAssumesFull = Provider<Set<String>>((ref) {
  final rows = ref.watch(resourceLevelsProvider).asData?.value ?? const {};
  bool known(ResourceKind k) => rows[k]?.lastEntryId != null;
  return {
    if (!known(ResourceKind.fresh)) 'water',
    if (!known(ResourceKind.grey) && !known(ResourceKind.black)) 'grey',
    if (!known(ResourceKind.power)) 'power',
    if (!known(ResourceKind.propane)) 'propane',
  };
});

/// Headroom at dawn today: how much of each resource is still consumable.
///
/// Fresh water and propane are what is in the tank; grey is the *space* left in
/// it, which is why a full grey tank is zero headroom and not a full one; power
/// is watt-hours above the depth-of-discharge floor.
final startHeadroomProvider = Provider<Map<String, double>>((ref) {
  final van = ref.watch(vanStateProvider);
  final caps = resourceCapacities(van);
  final rows = ref.watch(resourceLevelsProvider).asData?.value ?? const {};
  final assumed = ref.watch(planAssumesFull);

  double? level(ResourceKind k) =>
      rows[k]?.lastEntryId == null ? null : rows[k]!.level;

  return {
    'water': assumed.contains('water')
        ? caps['water']!
        : level(ResourceKind.fresh)!,
    'grey': assumed.contains('grey')
        ? caps['grey']!
        : caps['grey']! -
              (level(ResourceKind.grey) ?? level(ResourceKind.black)!),
    'power': assumed.contains('power')
        ? caps['power']!
        : level(ResourceKind.power)!,
    'propane': assumed.contains('propane')
        ? caps['propane']!
        : level(ResourceKind.propane)!,
  };
});
