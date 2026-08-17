import 'package:flutter/material.dart';

import '../../../terminal_ui/griot_scheme.dart';
import '../../../terminal_ui/griot_theme.dart';
import '../../../terminal_ui/griot_type.dart';
import '../../../terminal_ui/widgets/tty_rule.dart';
import '../../domain/entities/wiki_entity.dart';

/// The dossier that opens under a tapped `[[LINK]]`.
class EntityInspectorSheet extends StatelessWidget {
  const EntityInspectorSheet({
    super.key,
    required this.label,
    required this.entity,
    required this.onPin,
    required this.onCrossRefTapped,
  });

  final String label;

  /// Null while the mainframe is still generating a first-tap dossier.
  final WikiEntity? entity;

  final VoidCallback onPin;
  final ValueChanged<String> onCrossRefTapped;

  @override
  Widget build(BuildContext context) {
    final scheme = context.scheme;

    return Padding(
      padding: EdgeInsets.only(
        left: GriotTheme.gutter,
        right: GriotTheme.gutter,
        top: GriotTheme.gap,
        bottom: MediaQuery.of(context).viewInsets.bottom + GriotTheme.gapWide,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '[[$label]]',
            style: GriotType.display(context).copyWith(fontSize: 20, color: scheme.resolved),
          ),
          if (entity == null) ...[
            const SizedBox(height: GriotTheme.gap),
            Text(
              'The mainframe is drafting this dossier from what you just read…',
              style: GriotType.command(context).copyWith(color: scheme.inkFaint),
            ),
            const SizedBox(height: GriotTheme.gap),
            const LinearProgressIndicator(minHeight: 2),
          ] else ...[
            const SizedBox(height: 6),
            Text(entity!.category, style: GriotType.entryMeta(context).copyWith(color: scheme.mainframe)),
            const SizedBox(height: GriotTheme.gapTight),
            const TtyRule(),
            const SizedBox(height: GriotTheme.gapTight),
            Text(entity!.summary, style: GriotType.buffer(context)),
            if (entity!.socraticPrompt != null) ...[
              const SizedBox(height: GriotTheme.gap),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(border: Border.all(color: scheme.ensemble)),
                child: Text(
                  entity!.socraticPrompt!,
                  style: GriotType.command(context).copyWith(color: scheme.ensemble),
                ),
              ),
            ],
            if (entity!.crossRefs.isNotEmpty) ...[
              const SizedBox(height: GriotTheme.gap),
              Text('CROSS-REFERENCED', style: GriotType.entryMeta(context)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final ref in entity!.crossRefs)
                    GestureDetector(
                      onTap: () => onCrossRefTapped(ref),
                      behavior: HitTestBehavior.opaque,
                      child: Text(
                        '[[$ref]]',
                        style: GriotType.entry(context).copyWith(color: scheme.resolved),
                      ),
                    ),
                ],
              ),
            ],
            const SizedBox(height: GriotTheme.gap),
            GestureDetector(
              onTap: onPin,
              behavior: HitTestBehavior.opaque,
              child: Text(
                '+ ATTACH TO CONTEXT PINS',
                style: GriotType.action(context).copyWith(color: scheme.resolved, fontSize: 10),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
