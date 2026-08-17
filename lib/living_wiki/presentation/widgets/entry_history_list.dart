import 'package:flutter/material.dart';

import '../../../terminal_ui/griot_scheme.dart';
import '../../../terminal_ui/griot_theme.dart';
import '../../../terminal_ui/griot_type.dart';
import '../../../terminal_ui/widgets/tty_rule.dart';
import '../../domain/entities/wiki_entry.dart';

/// Every query, auto-persisted. This is the wiki's table of contents.
class EntryHistoryList extends StatelessWidget {
  const EntryHistoryList({
    super.key,
    required this.entries,
    required this.selectedId,
    required this.onSelected,
  });

  final List<WikiEntry> entries;
  final String? selectedId;
  final ValueChanged<WikiEntry> onSelected;

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) {
      return Center(
        child: Text(
          'No queries yet. Ask the mainframe something.',
          style: GriotType.command(context).copyWith(color: context.scheme.inkFaint),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(GriotTheme.gutter),
      itemCount: entries.length,
      separatorBuilder: (_, _) => const TtyRule(),
      itemBuilder: (context, index) {
        final entry = entries[index];
        final scheme = context.scheme;
        final selected = entry.id == selectedId;

        return GestureDetector(
          onTap: () => onSelected(entry),
          behavior: HitTestBehavior.opaque,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            color: selected ? scheme.surface : null,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 44,
                  child: Text('#${entry.number}', style: GriotType.entryMeta(context)),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(entry.title, style: GriotType.entry(context)),
                      const SizedBox(height: 2),
                      Text(
                        entry.query,
                        style: GriotType.entryMeta(context),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                Text(
                  entry.kind.badge,
                  style: GriotType.entryMeta(context).copyWith(
                    color: entry.kind.name == 'thinktank' ? scheme.ensemble : scheme.mainframe,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
