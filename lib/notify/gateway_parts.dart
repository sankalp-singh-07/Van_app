part of 'gateway.dart';

/// Permission read plus settings hop, split out of `gateway.dart` purely
/// for size: `tool/check_sizes.dart` caps a class at 150 lines.
///
/// A part, not a separate library: everything here touches the gateway's
/// private plugin and ready flag.
///
/// `requestPermission` and `sync` stay on the class itself: tests override
/// them with quiet fakes, and an extension method cannot be overridden —
/// the override would compile nowhere and the fake would never be called.
extension GatewayScheduling on NotificationGateway {
  /// Whether the OS will deliver at all — asked-and-granted, provisional, or
  /// an app-level switch still on. Null when it cannot say.
  ///
  /// `permissionAsked` records that *we* asked; only the OS holds what was
  /// answered, and Android 13+ drops everything silently when the answer was
  /// no or has since been revoked in Settings.
  Future<bool?> notificationsGranted() async {
    if (!_ready) return null;
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      final p = await _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >()
          ?.checkPermissions();
      if (p == null) return null;
      // Provisional counts as granted: quiet delivery is delivery, and the
      // card has no business alarming a user whose notifications arrive.
      return p.isEnabled || p.isProvisionalEnabled;
    }
    // Android: one call covers both the 13+ runtime permission and pre-13's
    // app-level toggle — same switch, same screen either way.
    return await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.areNotificationsEnabled();
  }

  /// The least-code cross-platform route into the right settings screen: the
  /// plugin opens this app's notification settings on Android (falling back to
  /// its app-details page) and the app's settings on iOS. url_launcher's
  /// `app-settings:` scheme is iOS-only, and arbitrary Android intents are not
  /// reachable through it at all.
  Future<void> openOsSettings() async {
    if (_ready) await _plugin.openAppNotificationSettings();
  }

  /// Second stage of the iOS permission choreography: once the first
  /// operational notification has actually been scheduled — quiet, provisional
  /// delivery proving the product's argument — ask for alert+sound.
  ///
  /// One attempt per install (persisted); a denial simply leaves provisional
  /// delivery in place, and the settings card explains the off-state.
  Future<void> _escalateIosAlert(List<VanNotification> wanted) async {
    if (_escalated || wanted.isEmpty) return;
    if (defaultTargetPlatform != TargetPlatform.iOS) return;
    _escalated = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(NotificationGateway._escalatedKey, true);
    } catch (_) {
      // Fail-open: worst case is one repeated prompt next launch.
    }
    await _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >()
        ?.requestPermissions(alert: true, sound: true);
  }

  Future<void> cancelAll() async {
    if (_ready) await _plugin.cancelAll();
    await hideOngoing();
  }

  /// P19 · the Android persistent-notification option.
  ///
  /// Android's answer to a Live Activity, and the only place in this file that
  NotificationDetails _detailsFor(NotifyCategory c) {
    final channel = NotificationGateway._channels[c]!;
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
