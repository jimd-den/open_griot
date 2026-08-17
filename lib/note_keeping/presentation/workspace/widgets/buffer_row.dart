import 'package:flutter/widgets.dart';

import '../../../../terminal_ui/griot_scheme.dart';
import '../../../../terminal_ui/griot_type.dart';
import '../../../../terminal_ui/widgets/tty_rule.dart';
import '../../../domain/entities/note.dart';

class BufferRow extends StatelessWidget {
  const BufferRow({
    super.key,
    required this.note,
    required this.onOpen,
    required this.onDelete,
  });

  final Note note;
  final VoidCallback onOpen;

  /// Long-press, matching [FolderRow] — one gesture for removal everywhere in
  /// the index.
  final VoidCallback onDelete;

  String get _preview {
    final flattened = note.body.replaceAll(RegExp(r'\s+'), ' ').trim();
    return flattened.isEmpty ? 'EMPTY BUFFER' : flattened;
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onOpen,
      onLongPress: onDelete,
      behavior: HitTestBehavior.opaque,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // The leading glyph is what tells a buffer from a folder now
                // that the two share one list.
                Padding(
                  padding: const EdgeInsets.only(top: 1, right: 10),
                  child: Text(
                    'BUF',
                    style: GriotType.entryMeta(context)
                        .copyWith(color: context.scheme.inkFaint),
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(note.title, style: GriotType.entry(context)),
                      const SizedBox(height: 5),
                      Text(
                        _preview,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GriotType.entryMeta(context).copyWith(
                          color: context.scheme.inkFaint,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  '${note.body.length} B',
                  style: GriotType.entryMeta(context),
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
