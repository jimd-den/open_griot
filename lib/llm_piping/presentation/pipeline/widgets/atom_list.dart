import 'package:flutter/widgets.dart';

import '../../../../terminal_ui/griot_palette.dart';
import '../../../../terminal_ui/griot_type.dart';
import '../../../domain/entities/extracted_atom.dart';

/// What came back: `• Spaced Repetition Engine` … `(atom :pedagogy)`.
///
/// # Why the results look like a printed list and not like cards
///
/// These are the output of a program. Presenting them as a bulleted list with
/// their category in Lisp notation on the right keeps them looking like data
/// that could be piped somewhere else — which is exactly what the next stage
/// of this app will do with them.
class AtomList extends StatelessWidget {
  const AtomList({super.key, required this.atoms});

  final List<ExtractedAtom> atoms;

  @override
  Widget build(BuildContext context) {
    if (atoms.isEmpty) {
      return Text(
        'NO ELEMENTS YET. RUN THE PIPELINE.',
        style: GriotType.sectionLabel.copyWith(color: GriotPalette.inkFaint),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final atom in atoms)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '• ',
                  style: GriotType.command.copyWith(color: GriotPalette.ink),
                ),
                Expanded(
                  child: Text(atom.label, style: GriotType.command),
                ),
                const SizedBox(width: 10),
                Text(
                  '(atom :${atom.tag})',
                  style: GriotType.entryMeta.copyWith(
                    // Purple marks anything the user's own future scripts will
                    // be able to select on. The tag is the first such handle.
                    color: GriotPalette.programmable,
                    letterSpacing: 0.4,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
