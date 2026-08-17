import 'package:flutter/material.dart';

import '../../../terminal_ui/griot_scheme.dart';
import '../../../terminal_ui/griot_theme.dart';
import '../../../terminal_ui/griot_type.dart';
import '../../../terminal_ui/widgets/tty_prompt.dart';

/// The evidence corkboard: entities attached to an article, factored into
/// every query made from inside it.
class PinShelf extends StatelessWidget {
  const PinShelf({
    super.key,
    required this.pins,
    required this.onAttach,
    required this.onDetach,
  });

  final List<String> pins;
  final ValueChanged<String> onAttach;
  final ValueChanged<String> onDetach;

  @override
  Widget build(BuildContext context) {
    final scheme = context.scheme;

    return Wrap(
      spacing: GriotTheme.gapTight,
      runSpacing: GriotTheme.gapTight,
      children: [
        for (final pin in pins)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(border: Border.all(color: scheme.resolved)),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('+ $pin', style: GriotType.entryMeta(context).copyWith(color: scheme.resolved)),
                const SizedBox(width: 6),
                GestureDetector(
                  onTap: () => onDetach(pin),
                  behavior: HitTestBehavior.opaque,
                  child: Text('✕', style: GriotType.entryMeta(context).copyWith(color: scheme.danger)),
                ),
              ],
            ),
          ),
        GestureDetector(
          onTap: () async {
            final label = await showTtyPrompt(
              context,
              title: 'ATTACH PIN',
              hint: 'ENTITY_NAME',
              accent: scheme.resolved,
            );
            if (label != null) onAttach(label);
          },
          behavior: HitTestBehavior.opaque,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(border: Border.all(color: scheme.inkFaint)),
            child: Text('+ ATTACH PIN', style: GriotType.entryMeta(context)),
          ),
        ),
      ],
    );
  }
}
