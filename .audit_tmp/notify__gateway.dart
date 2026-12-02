import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'package:vantera_domain/vantera_domain.dart';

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
    tz.setLocalLocation(
      tz.getLocation((await FlutterTimezone.getLocalTimezone()).identifier),
    );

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
        if (route != null && route.isNotEmpty) onTapRoute?.call(route);
      },
    );
    _ready = true;
  }

  /// Ask, once, at a moment the user has already got something out of the app.
  ///
  /// iOS gets **provisional** authorisation: the notifications arrive quietly
  /// in the notification centre with "keep" and "turn off" attached to them, so
  /// the user decides after seeing what we actually send rather than before.
  /// That is the honest version of this ask — the product's argument for
  /// notifications is the notifications, and a modal cannot make it.
  ///
  /// Android 13+ has no provisional equivalent, so it is the real dialog.
  Future<bool> requestPermission() async {
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      return await _plugin
              .resolvePlatformSpecificImplementation<
                IOSFlutterLocalNotificationsPlugin
              >()
              ?.requestPermissions(
                alert: true,
                sound: true,
                provisional: true,
              ) ??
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
  /// ponytail: cancel-all-then-reschedule rather than diffing against
  /// `pendingNotificationRequests()`. The set is single-digit and rescheduling
  /// is idempotent because `platformId` is derived from the key; upgrade to a
  /// diff if the set ever gets big enough for the churn to matter.
  ///
  /// Cancelling first is also what makes the switches instant: turning a
  /// category off produces an empty [wanted] for it, and the pending
  /// notifications are gone in the same call rather than after they fire.
  Future<void> sync(List<VanNotification> wanted) async {
    if (!_ready) return;
    await _plugin.cancelAll();
    for (final n in wanted) {
      await _plugin.zonedSchedule(
        id: n.platformId,
        title: n.title,
        body: n.body,
        payload: n.route,
        scheduledDate: tz.TZDateTime.from(n.at, tz.local),
        // Inexact on purpose. These are not alarms — a tank that fills
        // "tomorrow" does not need a wakelock and an exact-alarm permission
        // prompt, and asking for one would be the app overstating its own
        // urgency to the OS.
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        notificationDetails: _detailsFor(n.category),
      );
    }
  }

  Future<void> cancelAll() async {
    if (_ready) await _plugin.cancelAll();
    await hideOngoing();
  }

  /// P19 · the Android persistent-notification option.
  ///
  /// Android's answer to a Live Activity, and the only place in this file that
  NotificationDetails _detailsFor(NotifyCategory c) {
    final channel = _channels[c]!;
    return NotificationDetails(
      android: AndroidNotificationDetails(
        channel.id,
        channel.name,
        channelDescription: channel.description,
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
        // No badge, no count, no ongoing flag. There is nothing to clear and
        // nothing to feel behind on.
        channelShowBadge: false,
      ),
      iOS: DarwinNotificationDetails(
        threadIdentifier: channel.id,
        presentBadge: false,
      ),
    );
  }
}

/// The persistent notification, as opposed to the scheduled ones.
///
/// A different lifecycle and a different rule: it is shown while the app has
/// something worth watching and taken down when it does not, so it answers to
/// neither the weekly cap nor the once-per-fact ledger above.
extension GatewayOngoing on NotificationGateway {
  /// posts something the user did not schedule. Everything that makes a
  /// notification an interruption is turned off — low importance, silent, no
  /// badge, not dismissable-by-swipe-into-oblivion — because this is a readout
  /// pinned to the shade, not a message. It is off by default and turning it on
  /// is a switch on the settings card.
  ///
  /// Deliberately outside [sync]: an ongoing notification is not scheduled and
  /// is not capped, so it survives the plugin-level clear [sync] does on every
  /// reconcile. It does *not* survive the global off — [cancelAll] takes it
  /// down with everything else, because "no notifications" that leaves one
  /// pinned to the shade is not a global off.
  Future<void> showOngoing(SurfaceSnapshot snapshot) async {
    if (defaultTargetPlatform != TargetPlatform.android) return;
    if (!_ready) return;
    await _plugin.show(
      id: GatewayOngoing._kOngoingId,
      title: snapshot.hero,
      body: snapshot.bindingLine,
      payload: '/home',
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'ongoing',
          'Always-on number',
          channelDescription:
              'Keeps your autonomy in the notification shade. Silent, and off '
              'unless you turn it on.',
          importance: Importance.low,
          priority: Priority.low,
          ongoing: true,
          silent: true,
          showWhen: false,
          channelShowBadge: false,
        ),
      ),
    );
  }

  Future<void> hideOngoing() async {
    if (_ready) await _plugin.cancel(id: GatewayOngoing._kOngoingId);
  }

  /// Fixed, and outside the range `VanNotification.platformId` produces —
  /// that is a 31-bit hash, so a small negative number cannot collide with one.
  static const _kOngoingId = -1;
}
// x
