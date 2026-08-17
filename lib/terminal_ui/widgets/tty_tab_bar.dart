import 'package:flutter/widgets.dart';

import '../griot_scheme.dart';
import '../griot_type.dart';

/// The numbered stage selector: `01:SOURCE  02:API PIPE  03:SCHEME`.
///
/// # Why the stages are numbered
///
/// These are not interchangeable tabs; they are steps in an order. You write
/// a note, then you pipe it, then you reshape what came back. Numbering makes
/// the dependency legible, so a user landing on stage two understands that
/// something was supposed to happen first.
class TtyTabBar extends StatelessWidget {
  const TtyTabBar({
    super.key,
    required this.labels,
    required this.selectedIndex,
    required this.onSelected,
    this.enabledFlags,
  });

  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  /// Stages that are not reachable yet stay on screen but refuse the tap.
  /// Removing them would hide the shape of the workflow; greying them out
  /// teaches it.
  final List<bool>? enabledFlags;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(border: Border.all(color: context.scheme.rule)),
      child: Row(
        children: List<Widget>.generate(labels.length, (index) {
          final selected = index == selectedIndex;
          final enabled = enabledFlags?[index] ?? true;

          return Expanded(
            child: GestureDetector(
              onTap: enabled ? () => onSelected(index) : null,
              behavior: HitTestBehavior.opaque,
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                // The selected stage inverts to white-on-black. Inversion is
                // the strongest signal available on a monochrome screen, and
                // it costs no extra colour.
                color: selected ? context.scheme.inkBright : null,
                alignment: Alignment.center,
                child: Text(
                  labels[index],
                  style: GriotType.status(context).copyWith(
                    color: selected
                        ? context.scheme.screen
                        : enabled
                            ? context.scheme.inkDim
                            : context.scheme.inkFaint,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}
