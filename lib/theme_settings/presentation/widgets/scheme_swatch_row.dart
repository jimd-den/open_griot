import 'package:flutter/material.dart';

import '../../../terminal_ui/griot_scheme.dart';
import '../../../terminal_ui/griot_type.dart';
import '../../domain/entities/terminal_scheme.dart';
import '../terminal_scheme_x_griot_scheme.dart';

/// One row in the preset list: a name, four small chips of what it actually
/// looks like, and — if it is the one currently in force — a mark saying so.
///
/// # Why chips instead of one big colour bar
///
/// A single bar of the background colour would tell the user almost
/// nothing; two dark schemes can look identical as a flat rectangle. Four
/// small chips — screen, ink, danger, programmable — show the *relationship*
/// between the roles, which is the actual thing being chosen.
class SchemeSwatchRow extends StatelessWidget {
  const SchemeSwatchRow({
    super.key,
    required this.preset,
    required this.selected,
    required this.onSelect,
  });

  final TerminalScheme preset;
  final bool selected;
  final VoidCallback onSelect;

  @override
  Widget build(BuildContext context) {
    final live = context.scheme;
    final chips = preset.toGriotScheme();

    return GestureDetector(
      onTap: onSelect,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          border: Border.all(color: selected ? live.programmable : live.rule),
          color: live.surface,
        ),
        child: Row(
          children: [
            _Chip(color: chips.screen),
            _Chip(color: chips.ink),
            _Chip(color: chips.danger),
            _Chip(color: chips.programmable),
            const SizedBox(width: 12),
            Expanded(
              child: Text(preset.name, style: GriotType.entry(context)),
            ),
            Text(
              selected ? '[ACTIVE]' : '',
              style: GriotType.entryMeta(context)
                  .copyWith(color: live.programmable),
            ),
          ],
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        width: 14,
        height: 14,
        margin: const EdgeInsets.only(right: 4),
        color: color,
      );
}
