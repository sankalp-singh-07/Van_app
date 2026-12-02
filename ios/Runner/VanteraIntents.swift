import AppIntents
import UIKit

/// P20 · Siri, Spotlight and the Shortcuts app.
///
/// Two intents, and they are deliberately different in kind:
///
///  * **[AutonomyIntent] never opens the app.** It reads the same App Group
///    snapshot the widget renders and speaks it. That is the whole reason the
///    snapshot exists as a serialised value rather than as a live provider —
///    "what's my autonomy" answers in a valley, with no signal, without waiting
///    for Flutter to boot and a database to open.
///  * **[LogIntent] always opens the app**, at the amount step, with the action
///    already chosen. It does *not* write a log entry headlessly. A log is what
///    the estimator learns from; committing a capacity the user never saw
///    because Siri misheard "grey" as "fresh" would teach the model a fill that
///    did not happen, and there is no undo on the Lock Screen.
@available(iOS 16.0, *)
struct AutonomyIntent: AppIntent {
  static var title: LocalizedStringResource = "What's my autonomy"
  static var description = IntentDescription(
    "How long you can stay put, and what runs out first."
  )

  /// The point of this intent.
  static var openAppWhenRun = false

  func perform() async throws -> some IntentResult & ProvidesDialog {
    let snapshot = SurfaceSnapshot.load()

    // Stale is said out loud rather than hidden. A spoken number carries no
    // timestamp of its own, so if the app has not run for long enough for the
    // number to have drifted, the sentence has to carry the age itself.
    let age = Date().timeIntervalSince(snapshot.updated)
    let line =
      snapshot.isStale(at: Date())
      ? "\(sentence(snapshot)) That's from \(ageLabel(age))."
      : sentence(snapshot)

    return .result(dialog: IntentDialog(stringLiteral: line))
  }

  /// The same three sentences as `SurfaceSnapshot.sentence` on the Dart side.
  ///
  /// Duplicated rather than serialised because a spoken answer is not a
  /// rendered one — it needs "and" where a widget needs a bullet — and because
  /// `surface_contract_test.dart` asserts the two stay in step.
  private func sentence(_ s: SurfaceSnapshot) -> String {
    switch s.state {
    case .empty:
      return "Finish setting up your van and I can tell you."
    case .locked:
      // Says neither the number nor anything it could be worked back out of —
      // ADR 0024. `s.hero` is the withheld placeholder here anyway, but
      // interpolating it would put an em dash in a spoken sentence.
      return "Your subscription has ended, so I'm not working this out any more. Everything you logged is still on your phone."
    default:
      return "\(s.hero). \(s.bindingLine)."
    }
  }
}

/// The four things people log, as a Siri parameter.
///
/// The raw values are `LogType` names, which is the vocabulary the router,
/// the database and the Android shortcuts all already use.
@available(iOS 16.0, *)
enum LoggableAction: String, AppEnum {
  case dumpGrey, fillFresh, fillPropane, shorePower

  static var typeDisplayRepresentation = TypeDisplayRepresentation(name: "Log entry")

  static var caseDisplayRepresentations: [LoggableAction: DisplayRepresentation] = [
    .dumpGrey: "grey dump",
    .fillFresh: "fresh water fill",
    .fillPropane: "propane top-up",
    .shorePower: "shore power",
  ]
}

@available(iOS 16.0, *)
struct LogIntent: AppIntent {
  static var title: LocalizedStringResource = "Log an entry"
  static var description = IntentDescription(
    "Opens the log sheet with the entry already chosen."
  )

  static var openAppWhenRun = true

  @Parameter(title: "Entry")
  var action: LoggableAction

  @MainActor
  func perform() async throws -> some IntentResult {
    // `Deeplink.url` carries the flavor's scheme and the triple slash the
    // router requires. See `IntentRouter._go`.
    if let url = Deeplink.url("/log?action=\(action.rawValue)") {
      await UIApplication.shared.open(url)
    }
    return .result()
  }
}

/// Donated to Spotlight and Siri at install, so the phrases work before the
/// user has ever opened the Shortcuts app.
@available(iOS 16.0, *)
struct VanteraShortcuts: AppShortcutsProvider {
  static var appShortcuts: [AppShortcut] {
    AppShortcut(
      intent: AutonomyIntent(),
      phrases: [
        "What's my autonomy in \(.applicationName)",
        "How long can I stay in \(.applicationName)",
      ],
      shortTitle: "Autonomy",
      systemImageName: "gauge.medium"
    )
    AppShortcut(
      intent: LogIntent(),
      phrases: [
        "Log a \(\.$action) in \(.applicationName)",
        "\(.applicationName) log a \(\.$action)",
      ],
      shortTitle: "Log",
      systemImageName: "plus.circle"
    )
  }
}
