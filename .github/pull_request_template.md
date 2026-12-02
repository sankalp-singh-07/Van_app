## What this does

<!-- One paragraph. What changes for the user, or why the change exists if
     nothing changes for the user. -->

## What I did not build

<!-- REQUIRED. This section is the point of the template — do not delete it.

     List what you deliberately left out and when it should be added:
       - the abstraction you didn't introduce because there is one caller
       - the config you didn't add because the value never changes
       - the edge case you knowingly punted, and what breaks if it happens
       - anything you marked with a `ponytail:` comment in this diff

     "Nothing" is a valid answer for a one-line fix. It is not a valid answer
     for a feature. If you cannot name a single thing you left out, you
     probably built more than the task needed. -->

## How this was verified

<!-- The commands you actually ran, and what you saw. Not "tested locally".
     If a criterion was verified by invariant or on CI rather than on a
     device, say so — an honest gap beats an implied guarantee. -->

- [ ] `flutter analyze --fatal-infos` clean
- [ ] `flutter test` passes
- [ ] Ran on a device / simulator (say which, and which flavor)

## Risk

<!-- What is most likely to break, and what would show it. -->
