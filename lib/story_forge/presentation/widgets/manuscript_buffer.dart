import 'package:flutter/widgets.dart';

import '../../../terminal_ui/griot_scheme.dart';
import '../../../terminal_ui/griot_type.dart';
import '../../../terminal_ui/widgets/tty_field.dart';
import '../../../terminal_ui/widgets/tty_panel.dart';

/// The distraction-free typing surface.
///
/// # Why nothing in this widget can write to the controller
///
/// It takes a controller and reports changes. It has no completion, no
/// suggestion overlay, no "continue writing" affordance, and no path by which
/// text could arrive from anywhere but the keyboard. That absence is the
/// feature — this is the one surface in GRIOT where the author's words are the
/// only words.
class ManuscriptBuffer extends StatelessWidget {
  const ManuscriptBuffer({
    super.key,
    required this.controller,
    required this.onChanged,
    required this.onEditingDone,
    this.enabled = true,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  /// Fired when the field loses focus — the moment the draft is committed.
  final VoidCallback onEditingDone;

  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Focus(
      onFocusChange: (hasFocus) {
        if (!hasFocus) onEditingDone();
      },
      child: TtyPanel(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: enabled
            ? TtyField(
                controller: controller,
                expands: true,
                hint: 'Start typing. Nothing here writes but you.',
                style: GriotType.buffer(context),
                onChanged: onChanged,
              )
            : Center(
                child: Text(
                  'NO BEAT SELECTED.',
                  style: GriotType.sectionLabel(context)
                      .copyWith(color: context.scheme.inkFaint),
                ),
              ),
      ),
    );
  }
}
