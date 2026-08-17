import 'dart:convert';
import 'dart:math';

import '../../../foundation/persona_prompt.dart';
import '../../domain/entities/wiki_entity.dart';

/// The wire format for generating one entity's dossier on first tap.
abstract final class EntityTranscript {
  static const int _contextCharCap = 1600;

  static String systemPrompt({String persona = ''}) => '''
${personaBlock(persona)}You write one dossier entry for a wiki, grounded in the passage the reader
just tapped a link inside. Return JSON and nothing else:

{"category": "PERSON | PLACE | OBJECT | CONCEPT | EVENT",
 "summary": "2-4 sentences, grounded in the passage below. State what is
   known; do not invent detail the passage does not support.",
 "cross_refs": ["OTHER_ENTITY_MENTIONED", "..."],
 "socratic_prompt": "one probing question this entity raises, or null"}

- "summary" reports, it does not narrate. Write about the entity, never as it.
- "cross_refs" are other `[[ENTITIES]]` this one's dossier should link to.
- If the passage gives too little to say anything, category is "CONCEPT" and
  the summary says so plainly rather than inventing detail.
''';

  static String userPrompt({required String label, required String context}) {
    final buffer = StringBuffer()..writeln('ENTITY: $label');
    if (context.trim().isNotEmpty) {
      buffer
        ..writeln()
        ..writeln('PASSAGE IT WAS MENTIONED IN:')
        ..writeln(_cap(context.trim(), _contextCharCap));
    } else {
      buffer
        ..writeln()
        ..writeln('No surrounding passage was supplied.');
    }
    return buffer.toString();
  }

  /// Throws [FormatException] on anything unparseable — a dossier the model
  /// refused to write honestly is worth a visible error, not a placeholder
  /// pretending to know something it does not.
  static WikiEntity parse(String reply, {required String label}) {
    final start = reply.indexOf('{');
    final end = reply.lastIndexOf('}');
    if (start == -1 || end <= start) {
      throw const FormatException('The mainframe returned no dossier.');
    }

    final decoded = jsonDecode(reply.substring(start, end + 1));
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('The mainframe returned no dossier.');
    }

    final summary = decoded['summary'];
    if (summary is! String || summary.trim().isEmpty) {
      throw const FormatException('The dossier came back with no summary.');
    }

    return WikiEntity(
      id: _newId(),
      label: label,
      category: (decoded['category'] as String?)?.trim().toUpperCase().isEmpty ==
              true
          ? 'CONCEPT'
          : (decoded['category'] as String?)?.trim().toUpperCase() ?? 'CONCEPT',
      summary: summary.trim(),
      crossRefs: [
        for (final ref in (decoded['cross_refs'] as List? ?? const []))
          if (ref is String && ref.trim().isNotEmpty) ref.trim(),
      ],
      socraticPrompt: (decoded['socratic_prompt'] as String?)?.trim().isEmpty ==
              true
          ? null
          : (decoded['socratic_prompt'] as String?)?.trim(),
    );
  }

  static String _cap(String text, int max) =>
      text.length <= max ? text : '${text.substring(0, max)}...';

  static String _newId() {
    final stamp = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
    final salt = Random().nextInt(0xFFFF).toRadixString(36).padLeft(4, '0');
    return 'wke-$stamp-$salt';
  }
}
