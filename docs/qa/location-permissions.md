# Manual QA — location permission states

Automated coverage of these states lives in `test/onboarding_permission_test.dart`
(behaviour) and `test/onboarding_golden_test.dart` (pixels). Neither can drive a
real system permission dialog, a real Settings app, or a real GPS, which is what
this script is for.

Run it on **one iOS device and one Android device** before any release that
touches onboarding. It takes about fifteen minutes.

## Reset between cases

Automated tests cannot do this, and skipping it is why permission bugs survive
QA — a device that already granted permission never shows the first-run path
again.

| Platform | How to reset |
|---|---|
| iOS | Settings → General → Transfer or Reset iPhone → Reset → Reset Location & Privacy. Resets **all** apps. |
| Android | Settings → Apps → VANTERA → Permissions → Location → *Ask every time*, then Storage → Clear data. |

Deleting and reinstalling the app also works on both, and additionally clears
the profile row — which is what you want when re-testing the primer copy.

## Cases

For each: fresh install, walk onboarding to **Step 4 / 4**, then follow the
"Do" column.

| # | State | Do | Expect |
|---|---|---|---|
| 1 | First ask | Tap **Allow location** → grant "While Using the App" / "Only this time" | Goes straight to *Check this over.* The summary's Location row reads **Using your position**. |
| 2 | Declined once | Tap **Allow location** → Don't Allow | Stays on the screen. Headline *No problem — everything still works.* Buttons: **Try again**, *Continue without it*. Tapping **Try again** shows the system dialog again on Android; on iOS it will not reappear — that is case 3. |
| 3 | Declined permanently | iOS: repeat case 2, relaunch, ask again. Android: Don't Allow twice. | Headline *Location is blocked for this app.* Button reads **Open app settings** and lands on VANTERA's own permission page — not the top-level Settings root, and not the device location screen. |
| 4 | Services off | Turn off Location Services device-wide, then tap **Allow location** | Headline *Location services are off.* **No permission dialog appears at all.** Button reads **Open device settings** and lands on the device location toggle. |
| 5 | Reduced accuracy (iOS 14+ only) | Grant, then Settings → VANTERA → Location → Precise Location **off**. Re-run onboarding. | Proceeds normally. Nothing apologises for the accuracy; the summary reads **Using your position**. |
| 6 | No fix | Airplane mode on, Wi-Fi off, indoors/underground. Grant permission. | After ~10 s: *Couldn't get a fix.* with **Try again**. Never hangs, never shows a spinner with no way out. |
| 7 | Never asked | Tap **Not now** on the primer | No dialog. Goes to the summary. Location row reads **Not shared** with *solar uses a typical shoulder-season day*. |
| 8 | Backgrounded mid-dialog | Tap **Allow location**, then swipe the app away while the system dialog is up | Relaunch resumes on Step 4 / 4. No crash, no duplicate dialog. |

## Cross-cutting checks

- **The app is never blocked.** Every case above must be able to reach the
  reveal and a working home screen. If any state produces a dead end, that is a
  release blocker regardless of how rare it is.
- **Nothing is uploaded.** With a proxy (Charles / mitmproxy) attached, complete
  onboarding *with* location granted and confirm no request body contains a
  latitude. `ProfileRepo.save` deliberately omits it; this is the check that the
  omission is still true.
- **Settings round-trip.** In cases 3 and 4, change the setting and return to the
  app via the app switcher. The app must not fire a permission request on
  resume — the user came back to read, not to be asked again.
- **VoiceOver / TalkBack.** In each case the outcome sentence is announced when
  it appears (it is a live region). Confirm the announcement is not swallowed by
  the system dialog dismissing.
