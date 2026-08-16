import 'package:flutter/widgets.dart';

import '../../../../terminal_ui/griot_palette.dart';
import '../../../../terminal_ui/griot_type.dart';
import '../../../../terminal_ui/widgets/tty_rule.dart';
import '../../../domain/entities/note.dart';

/// One buffer in a folder listing: its name, a scrap of its contents, and its
/// size in characters.
///
/// # Why the preview line is here at all
///
/// Buffers named in a hurry are hard to tell apart a week later. One dim line
/// of the actual text turns the listing from a set of labels into a set of
/// recognisable things, at the cost of nothing the user has to do.
class BufferRow extends StatelessWidget {
  const BufferRow({super.key, required this.note, required this.onOpen});

  final Note note;
  final VoidCallback onOpen;

  /// Newlines in a preview would break the single-line rhythm of the list, so
  /// the excerpt is flattened before it is shown.
  String get _preview {
    final flattened = note.body.replaceAll(RegExp(r'\s+'), ' ').trim();
    return flattened.isEmpty ? 'EMPTY BUFFER' : flattened;
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onOpen,
      behavior: HitTestBehavior.opaque,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(note.title, style: GriotType.entry),
                      const SizedBox(height: 5),
                      Text(
                        _preview,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GriotType.entryMeta.copyWith(
                          color: GriotPalette.inkFaint,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  '${note.body.length} B',
                  style: GriotType.entryMeta,
                ),
              ],
            ),
          ),
          const TtyRule(),
        ],
      ),
    );
  }
}
