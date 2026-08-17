import 'package:flutter/widgets.dart';

import '../../../../terminal_ui/griot_scheme.dart';
import '../../../../terminal_ui/griot_type.dart';
import '../../../../terminal_ui/widgets/tty_rule.dart';
import '../../../domain/entities/folder.dart';

class FolderRow extends StatelessWidget {
  const FolderRow({
    super.key,
    required this.folder,
    required this.onOpen,
    required this.onDelete,
  });

  final Folder folder;
  final VoidCallback onOpen;

  /// Long-press. Deliberately not a swipe and not a visible button: deleting a
  /// folder takes everything inside it, and it should be hard to do by
  /// brushing the screen.
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onOpen,
      onLongPress: onDelete,
      behavior: HitTestBehavior.opaque,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 18),
            child: Row(
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: Text(
                    'DIR',
                    style: GriotType.entryMeta(context)
                        .copyWith(color: context.scheme.inkDim),
                  ),
                ),
                Expanded(
                  child:
                      Text('${folder.name}/', style: GriotType.entry(context)),
                ),
                Text(
                  folder.contentsLabel,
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
