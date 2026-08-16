import 'package:flutter/widgets.dart';

import '../../../../terminal_ui/griot_type.dart';
import '../../../../terminal_ui/widgets/tty_rule.dart';
import '../../../domain/entities/folder.dart';

/// One line of the index: `/PEDAGOGY/` on the left, `03 BUFFERS` on the right.
///
/// # Why it is a line and not a card
///
/// Cards ask the eye to consider each item as a separate object. A directory
/// listing wants the opposite: a column you can scan straight down, where
/// only the names differ. The hairline underneath is the only separation the
/// design needs, and the whole row is tappable so the target is generous even
/// though the type is small.
class FolderRow extends StatelessWidget {
  const FolderRow({super.key, required this.folder, required this.onOpen});

  final Folder folder;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onOpen,
      behavior: HitTestBehavior.opaque,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 18),
            child: Row(
              children: [
                Expanded(
                  // The enclosing slashes are added at the moment of drawing.
                  // They are how a folder is *presented*, not part of its
                  // name, so they never end up saved to disk.
                  child: Text('/${folder.name}/', style: GriotType.entry),
                ),
                Text(
                  '${folder.bufferCount.toString().padLeft(2, '0')} BUFFERS',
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
