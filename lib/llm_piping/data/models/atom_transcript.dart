import 'dart:convert';

import '../../../foundation/persona_prompt.dart';
import '../../domain/entities/extracted_atom.dart';

/// Turns whatever the model actually said into a list of atoms.
///
/// # Why this needs to be forgiving
///
/// The model is asked for clean JSON. It will usually comply. It will also,
/// occasionally, wrap the JSON in a code fence, preface it with "Sure! Here
/// are the atoms:", or add a trailing remark.
///
/// None of that is a real failure — the data is right there. Treating it as
/// one would make the app feel broken for reasons the user cannot see or fix,
/// so this class does the small amount of digging required and only gives up
/// when there is genuinely nothing usable.
abstract final class AtomTranscript {
  /// The instruction sent as the system message. The format contract below
  /// lives beside the parser on purpose: the prompt and the parser are two
  /// halves of one agreement about format, and they must be changed
  /// together. [persona] — the user's own default prompt from Settings —
  /// goes in front of it, and can shape voice, but can never remove it: a
  /// buffer that returns unparseable prose helps nobody.
  static String systemPrompt({String persona = ''}) =>
      '${personaBlock(persona)}$_formatContract';

  static const String _formatContract = '''
You extract atomic concepts from source notes.
Reply with ONLY a JSON array, no prose, no code fences.
Each element: {"label": "<3-6 word concept name>", "tag": "<one lowercase word>"}
Produce between 3 and 12 elements. Use the source's own terminology.''';

  static String userPromptFor(String sourceText) =>
      'Extract the atomic concepts from this buffer:\n\n$sourceText';

  /// Returns the atoms found, or an empty list if the reply held none.
  static List<ExtractedAtom> parse(String reply) {
    final payload = _isolateJsonArray(reply);
    if (payload == null) return const [];

    final Object? decoded;
    try {
      decoded = jsonDecode(payload);
    } on FormatException {
      return const [];
    }

    if (decoded is! List) return const [];

    return decoded
        .whereType<Map>()
        .map(_atomFrom)
        .whereType<ExtractedAtom>()
        .toList(growable: false);
  }

  /// Finds the outermost `[ ... ]` in the reply and discards everything
  /// around it — the greeting, the fence, the closing pleasantry.
  static String? _isolateJsonArray(String reply) {
    final start = reply.indexOf('[');
    final end = reply.lastIndexOf(']');

    if (start == -1 || end == -1 || end <= start) return null;
    return reply.substring(start, end + 1);
  }

  /// One row, defended against the model's improvisations.
  ///
  /// A row with no label is discarded: an atom without a name is not
  /// something the user could ever act on. A missing tag is tolerated,
  /// because the label alone is still useful.
  static ExtractedAtom? _atomFrom(Map row) {
    final label = (row['label'] as Object?)?.toString().trim() ?? '';
    if (label.isEmpty) return null;

    final tag = (row['tag'] as Object?)?.toString().trim().toLowerCase() ?? '';

    return ExtractedAtom(label: label, tag: tag.isEmpty ? 'atom' : tag);
  }
}
