import 'package:equatable/equatable.dart';

/// One idea pulled out of a wall of text.
///
/// # Why the result of an LLM call is this small
///
/// The model could return paragraphs. Deliberately, it is asked for a list of
/// short labels instead, because the whole point of the pipeline is to turn
/// prose into *countable things* — items that can be listed, filtered,
/// reshaped into quiz cards, or fed onward into another program.
///
/// Prose cannot be piped. Atoms can.
class ExtractedAtom extends Equatable {
  const ExtractedAtom({required this.label, required this.tag});

  /// The concept itself, in a handful of words: `Spaced Repetition Engine`.
  final String label;

  /// A one-word category the model assigns — `pedagogy`, `graphics`, `unix`.
  /// It is shown dimmed at the end of the row and exists so a later stage can
  /// group or filter without re-reading the source.
  final String tag;

  @override
  List<Object?> get props => [label, tag];
}
