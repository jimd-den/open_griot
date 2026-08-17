import 'package:flutter/widgets.dart';

import '../griot_scheme.dart';
import '../griot_type.dart';

/// A small heading such as `NOTE SOURCE BUFFER`, optionally with an action
/// word on the far right like `[IMPORT ARTIFACT]`.
///
/// # Why the action lives inside the heading
///
/// Buttons floating loose in a layout have to justify their position. Fusing
/// the verb to the heading of the thing it acts upon removes that question
/// entirely: whatever `[IMPORT ARTIFACT]` does, it obviously does it to the
/// note source buffer sitting directly beneath.
class TtySectionLabel extends StatelessWidget {
  const TtySectionLabel({
    super.key,
    required this.label,
    this.actionLabel,
    this.onAction,
    this.actionColor,
  });

  final String label;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Color? actionColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Expanded(child: Text(label, style: GriotType.sectionLabel(context))),
        if (actionLabel != null)
          GestureDetector(
            onTap: onAction,
            // Without this the tap only registers on the glyphs themselves,
            // which on 9pt type is an unfairly small target.
            behavior: HitTestBehavior.opaque,
            child: Text(
              '[$actionLabel]',
              style: GriotType.sectionLabel(context).copyWith(
                color: actionColor ?? context.scheme.danger,
              ),
            ),
          ),
      ],
    );
  }
}
