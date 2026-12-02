import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'package:vantera_domain/vantera_domain.dart';

import '../diagnostics/reporter.dart';

part 'gateway_parts.dart';

/// The only file in the app that talks to the OS notification scheduler.
///
/// Everything above it deals in [VanNotification], which is pure Dart and
/// testable; everything below it is a plugin that cannot run in a widget test.
/// The seam is deliberate — `test/notification_policy_test.dart` exercises
/// every rule in P18 without a platform channel anywhere near it.
///
/// **Local scheduling, not push.** Every notification this app sends is
/// computed from the model on the device and handed to the OS ahead of time,
/// so it fires in a valley with no signal, which is where the product is used.
/// There is no push path and P18 does not add one; when P22's backend can push,
/// `VanNotification.serverDependent` is how the difference gets stated.
class NotificationGateway {
  NotificationGateway({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;

  bool _ready = false;

  /// Whether iOS has been escalated from provisional to alert permission.
  ///
  /// Persisted in SharedPreferences (ask once per install). Set before the
  /// await so concurrent syncs cannot prompt twice.
  bool _escalated = false;
  static const _escalatedKey = 'notify_ios_escalated';

  /// Android needs a channel per category so the system settings screen can
  /// offer the same two switches the app does. A user who turns "Trial and
  /// billing" off in Android settings has said the same thing as turning the
  /// in-app switch off, and both are honoured.
  static const _channels = {
    NotifyCategory.operational: (
      id: 'operational',
      name: 'Your van',
      description:
          'Tanks, power and the forecast — only when something is about to '
          'change what you can do.',
    ),
    NotifyCategory.lifecycle: (
      id: 'lifecycle',
      name: 'Trial and billing',
      description: 'What your subscription is doing, and when.',
    ),
  };

  /// Load the plugin and the timezone database. Asks for nothing — the
  /// permission prompt is [requestPermission], and it happens after the first
  /// logged fill, never here.
  Future<void> init({void Function(String route)? onTapRoute}) async {
    if (_ready) return;

    tzdata.initializeTimeZones();
    // The IANA name, because a scheduled notification is a *wall-clock* promise
    // — "09:00 on the 13th" must stay 09:00 after the van drives across a
    // timezone or through a DST boundary, which a fixed UTC offset would not.
    await refreshTimezone();
    // Persisted ask-once: a relaunch must not re-prompt.
    try {
      final prefs = await SharedPreferences.getInstance();
      _escalated = prefs.getBool(_escalatedKey) ?? false;
    } catch (_) {
      // Fail-open: worst case is one repeated prompt per process start.
    }

    await _plugin.initialize(
      settings: const InitializationSettings(
        // Alpha-only glyph: the status bar renders the icon as a silhouette,
        // so the launcher tile would come out as a grey blob here.
        android: AndroidInitializationSettings('@drawable/ic_stat_autonomy'),
        iOS: DarwinInitializationSettings(
          // All false: initialising the plugin must not be the moment the OS
          // prompt appears. That is the whole permission choreography, and the
          // defaults on this class are the opposite of it.
          requestAlertPermission: false,
          requestSoundPermission: false,
          requestBadgePermission: false,
        ),
      ),
      onDidReceiveNotificationResponse: (response) {
        final route = response.payload;
        if (route != null && route.isNotEmpty) {
          onTapRoute?.call(sanitizeRoute(route));
        }
      },
    );
    _ready = true;

    // A tap that *launched* the app cold never reaches
    // [onDidReceiveNotificationResponse] — the OS reports it once, here, and
    // only the warm-tap callback was wired, so a cold tap on a scheduled
    // notification landed on home and dropped its deep link. Same path a warm
    // tap takes; downstream the shell acts post-frame, so providers are ready.
    final launch = await _plugin.getNotificationAppLaunchDetails();
    final payload = launch?.notificationResponse?.payload;
    if ((launch?.didNotificationLaunchApp ?? false) &&
        payload != null &&
        payload.isNotEmpty) {
      onTapRoute?.call(sanitizeRoute(payload));
    }
  }

  /// Re-resolve the IANA zone (TZ change, travel, DST). UTC fallback +
  /// Reporter, so a bad zone never breaks scheduling.
  Future<void> refreshTimezone() async {
    try {
      final name = (await FlutterTimezone.getLocalTimezone()).identifier;
      tz.setLocalLocation(tz.getLocation(name));
    } catch (e, s) {
      tz.setLocalLocation(tz.UTC);
      Reporter.instance.report(e, stack: s);
    }
  }

  /// Known payload paths (no query). Unknown deep links fall back to home
  /// rather than navigating nowhere.
  static String sanitizeRoute(String? route) {
    if (route == null || route.isEmpty) return '/home';
    final path = route.split('?').first;
    if (path.isEmpty || !path.startsWith('/')) return '/home';
    const exact = {
      '/',
      '/rig',
      '/systems',
      '/crew',
      '/location',
      '/summary',
      '/reveal',
      '/tune',
      '/explain',
      '/paywall',
      '/confirmed',
      '/home',
      '/log',
      '/trial',
      '/forecast',
      '/regions',
      '/diagnostics',
      '/account',
    };
    if (exact.contains(path)) return path;
    if (path.startsWith('/service/') ||
        path.startsWith('/stop/') ||
        path.startsWith('/resource/')) {
      return path;
    }
    return '/home';
  }

  /// Ask, once, at a moment the user has already got something out of the app.
  ///
  /// iOS gets **provisional** authorisation only: the notifications arrive
  /// quietly in the notification centre with "keep" and "turn off" attached to
  /// them, so the user decides after seeing what we actually send rather than
  /// before. That is the honest version of this ask — the product's argument
  /// for notifications is the notifications, and a modal cannot make it.
  /// Escalation to alert happens in [sync], after the first operational
  /// notification is actually scheduled.
  ///
  /// Android 13+ has no provisional equivalent, so it is the real dialog.
  ///
  /// On the class rather than in `gateway_parts.dart`: tests override this
  /// with a quiet fake, and an extension method cannot be overridden.
  Future<bool> requestPermission() async {
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      return await _plugin
              .resolvePlatformSpecificImplementation<
                IOSFlutterLocalNotificationsPlugin
              >()
              ?.requestPermissions(provisional: true) ??
          false;
    }
    return await _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >()
            ?.requestNotificationsPermission() ??
        false;
  }

  /// Replace everything pending with [wanted].
  ///
  /// Schedule-then-cancel-stale: every wanted notification is scheduled first,
  /// then pending ids not in [wanted] are cancelled. No gap with nothing
  /// scheduled, and ghosts from a previous install or a killed reconcile die
  /// here. The set is single-digit and rescheduling is idempotent because
  /// `platformId` is derived from the key.
  ///
  /// Cancelling stale after scheduling is also what makes the switches
  /// instant: turning a category off produces an empty [wanted], and the
  /// pending notifications are gone in the same call rather than after they
  /// fire.
  ///
  /// On the class rather than in `gateway_parts.dart`: tests override this
  /// with a quiet fake, and an extension method cannot be overridden.
  Future<void> sync(List<VanNotification> wanted) async {
    if (!_ready) return;
    for (final n in wanted) {
      await _plugin.zonedSchedule(
        id: n.platformId,
        title: n.title,
        body: n.body,
        payload: sanitizeRoute(n.route),
        scheduledDate: tz.TZDateTime.from(n.at, tz.local),
        // Inexact on purpose. These are not alarms — a tank that fills
        // "tomorrow" does not need a wakelock and an exact-alarm permission
        // prompt, and asking for one would be the app overstating its own
        // urgency to the OS.
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        notificationDetails: _detailsFor(n.category),
      );
    }
    // Cancel stale: anything pending that is not wanted and not the ongoing
    // readout. Fail-open: a plugin that cannot list pending keeps the old
    // cancel-all behaviour.
    try {
      final pending = await _plugin.pendingNotificationRequests();
      final wantedIds = {for (final n in wanted) n.platformId};
      for (final p in pending) {
        if (!wantedIds.contains(p.id) && p.id != -1) {
          await _plugin.cancel(id: p.id);
        }
      }
    } catch (_) {
      await _plugin.cancelAll();
    }
    await _escalateIosAlert(wanted);
  }
}
