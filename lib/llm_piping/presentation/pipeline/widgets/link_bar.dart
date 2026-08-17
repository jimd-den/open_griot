import 'package:flutter/widgets.dart';

import '../../../../note_keeping/domain/entities/buffer_link.dart';
import '../../../../terminal_ui/griot_scheme.dart';
import '../../../../terminal_ui/griot_type.dart';

/// The outgoing `[[links]]` of the buffer being edited.
///
/// # Why the links are listed rather than made tappable in the text
///
/// The body is a live text field. Turning spans inside it into gestures means
/// competing with the caret for every tap, and the writer loses — a link they
/// meant to edit becomes a link they navigated away through.
///
/// A bar underneath is unambiguous: the field is for writing, the bar is for
/// going somewhere.
class LinkBar extends StatelessWidget {
  const LinkBar({
    super.key,
    required this.links,
    required this.onFollow,
    required this.onCreate,
  });

  final List<BufferLink> links;

  /// Tapping a link that resolves.
  final ValueChanged<String> onFollow;

  /// Tapping one that does not — the label becomes a new buffer's title.
  final ValueChanged<String> onCreate;

  @override
  Widget build(BuildContext context) {
    if (links.isEmpty) return const SizedBox.shrink();

    final scheme = context.scheme;

    // The same buffer linked three times is one destination, not three.
    final seen = <String>{};
    final unique = [
      for (final link in links)
        if (seen.add(link.label.toLowerCase())) link,
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'LINKS OUT',
          style: GriotType.sectionLabel(context)
              .copyWith(color: scheme.inkFaint),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final link in unique)
              GestureDetector(
                onTap: () => link.isResolved
                    ? onFollow(link.targetId!)
                    : onCreate(link.label),
                behavior: HitTestBehavior.opaque,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: link.isResolved ? scheme.rule : scheme.danger,
                    ),
                  ),
                  child: Text(
                    link.isResolved
                        ? '→ ${link.label}'
                        : '+ ${link.label}',
                    style: GriotType.entryMeta(context).copyWith(
                      color: link.isResolved ? scheme.ink : scheme.danger,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
