import 'package:flutter/widgets.dart';

import '../../../terminal_ui/griot_scheme.dart';
import '../../../terminal_ui/griot_type.dart';
import '../../domain/entities/story_beat.dart';

/// The chronological track of beat cards.
///
/// # Why one dimension
///
/// A story is a sequence before it is anything else, and a beat's only
/// structural relationship to its neighbours is "before" or "after". A
/// free-placement canvas would let a writer arrange cards into a shape the
/// data cannot represent, and then quietly lose it. A single scrolling track
/// can only express the order — which is the thing that is actually true.
class BeatRack extends StatelessWidget {
  const BeatRack({
    super.key,
    required this.beats,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<StoryBeat> beats;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final scheme = context.scheme;

    if (beats.isEmpty) {
      return SizedBox(
        height: 62,
        child: Align(
          alignment: Alignment.centerLeft,
          child: Text(
            'NO BEATS YET. ADD ONE TO START THE CHAPTER.',
            style: GriotType.sectionLabel(context)
                .copyWith(color: scheme.inkFaint),
          ),
        ),
      );
    }

    return SizedBox(
      height: 62,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.zero,
        itemCount: beats.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final beat = beats[index];
          final selected = index == selectedIndex;
          return GestureDetector(
            onTap: () => onSelected(index),
            behavior: HitTestBehavior.opaque,
            child: Container(
              width: 148,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
              decoration: BoxDecoration(
                color: selected ? scheme.surface : null,
                border: Border.all(
                  color: selected ? scheme.inkBright : scheme.rule,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    beat.cardLabel,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GriotType.entryMeta(context).copyWith(
                      color: selected ? scheme.inkBright : scheme.ink,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                  Text(
                    '[${beat.stage.label}]',
                    style: GriotType.sectionLabel(context).copyWith(
                      color: selected ? scheme.danger : scheme.inkFaint,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
