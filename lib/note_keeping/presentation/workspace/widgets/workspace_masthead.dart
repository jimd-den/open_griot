import 'package:flutter/widgets.dart';

import '../../../../terminal_ui/griot_scheme.dart';
import '../../../../terminal_ui/griot_type.dart';

/// The title block: `01 / ARCHITECTURE`, then `GRIOT`, then the subtitle.
///
/// # Why the home screen spends this much room on a word
///
/// The rest of the interface is deliberately cold — nine-point labels, hair
/// lines, no colour. A single oversized word at the top gives the eye
/// somewhere to land and tells the user, wordlessly, that this screen is the
/// root of everything. It is the one place the design raises its voice.
class WorkspaceMasthead extends StatelessWidget {
  const WorkspaceMasthead({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '01 / ARCHITECTURE',
          style: GriotType.sectionLabel(context).copyWith(color: context.scheme.danger),
        ),
        const SizedBox(height: 12),
        Text('GRIOT', style: GriotType.display(context)),
        const SizedBox(height: 10),
        Text(
          'PROGRAMMABLE UNIX WORKSPACE',
          style: GriotType.sectionLabel(context),
        ),
      ],
    );
  }
}
