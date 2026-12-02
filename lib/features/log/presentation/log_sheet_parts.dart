// The log sheet's action list, split out of `log_sheet.dart` purely for size.
//
// A `part`, not a separate library: the widget is private to the log sheet
// and none of it is reusable.
part of 'log_sheet.dart';

/// Step one: the four things people actually log.
class _ActionList extends StatelessWidget {
  const _ActionList({
    required this.actions,
    required this.onPick,
    this.enabled = true,
  });

  final List<LogAction> actions;
  final ValueChanged<LogAction> onPick;

  /// False while a commit is in flight: the tiles stay visible but go inert,
  /// so a second tap cannot start a second write.
  final bool enabled;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (final action in actions)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          // [Pressable], like the back button above: a bare GestureDetector
          // has no focus, no keyboard activation and no ring, on the four
          // controls this sheet exists for.
          child: Pressable(
            onTap: () => onPick(action),
            label: action.label(L.of(context)),
            hint: action.instant ? null : L.of(context).opensAmountEntry,
            enabled: enabled,
            child: Container(
              // The design's 56 is a floor, not a box: at accessibility text
              // sizes a fixed 56 clips the label.
              constraints: const BoxConstraints(minHeight: 56),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: C.sunken,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: C.border),
              ),
              child: Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: resourceColor(action.resourceKey),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      action.label(L.of(context)),
                      style: sans(size: 16),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
    ],
  );
}
