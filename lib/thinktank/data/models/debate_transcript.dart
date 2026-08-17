import 'dart:convert';

import '../../../foundation/persona_prompt.dart';
import '../../domain/entities/agent.dart';
import '../../domain/entities/debate_turn.dart';
import '../../domain/policy/debate_action.dart';
import '../../domain/policy/debate_policy.dart';
import '../../domain/policy/turn_redactor.dart';

/// The wire format of one debate turn: what GRIOT asks for, and how it reads
/// what comes back.
///
/// Segments, rather than a wall of text, because the policy judges actions —
/// and an agent that has to name what each paragraph is doing writes fewer
/// paragraphs that are secretly a novel.
abstract final class DebateTranscript {
  /// The turn budget from the SRD's context table: prior turns are trimmed
  /// before the query or the system prompt ever would be.
  static const int _manuscriptCharCap = 2000;
  static const int _priorTurnCharCap = 900;

  /// [persona] is the user's shared default prompt from Settings, laid down
  /// before this particular agent's own — a baseline voice the whole roster
  /// speaks with, under whatever makes each agent distinct. The house rules
  /// and the JSON contract after it are never something either one can edit
  /// away.
  static String systemPrompt(
    Agent agent,
    DebatePolicy policy, {
    String persona = '',
  }) =>
      '''
${personaBlock(persona)}${agent.prompt.trim()}

--- HOUSE RULES (GRIOT thinktank) ---
You are ${agent.name}, one voice on a panel. You are NOT a ghostwriter.
GRIOT enforces the policy below on this device, after you reply. Anything it
denies is replaced with "${TurnRedactor.marker}" in front of the user, so
writing prose wastes your turn and theirs.

${policy.source.trim()}

Answer as JSON and nothing else:

{"segments": [
  {"action": "analyze", "text": "..."},
  {"action": "challenge-prior-turn", "text": "..."}
]}

Permitted actions: analyze, cite-entities, challenge-prior-turn,
ask-socratic-question. Label each segment with what it actually does.

- If a turn came before yours, engage with it by name before adding anything.
- Refer to concepts as [[DOUBLE_BRACKETED]] entities; they become wiki links.
- Never continue, rewrite, or extend the user's manuscript. Interrogate it.
- Two to four segments. Be specific enough to be wrong.
''';

  static String userPrompt({
    required String query,
    required List<String> pins,
    required List<DebateTurn> priorTurns,
    required String manuscript,
  }) {
    final buffer = StringBuffer()
      ..writeln('QUERY FROM THE USER:')
      ..writeln(query.trim());

    if (pins.isNotEmpty) {
      buffer
        ..writeln()
        ..writeln('CONTEXT PINS (the user is thinking about these):')
        ..writeln(pins.map((pin) => '- [[$pin]]').join('\n'));
    }

    if (manuscript.trim().isNotEmpty) {
      buffer
        ..writeln()
        ..writeln("THE USER'S OWN TEXT — analyse it, never continue it:")
        ..writeln(_cap(manuscript.trim(), _manuscriptCharCap));
    }

    if (priorTurns.isEmpty) {
      buffer
        ..writeln()
        ..writeln('You speak first. Nobody has answered yet.');
    } else {
      buffer
        ..writeln()
        ..writeln('THE PANEL SO FAR, in order:');
      for (final turn in priorTurns) {
        buffer
          ..writeln()
          ..writeln('${turn.agentName} (${turn.model}):')
          ..writeln(_cap(turn.content.trim(), _priorTurnCharCap));
      }
      buffer
        ..writeln()
        ..writeln(
          'Reply to ${priorTurns.last.agentName} by name. Agree or disagree '
          'explicitly, then advance the argument.',
        );
    }

    return buffer.toString();
  }

  /// Reads a reply into labelled segments.
  ///
  /// A reply that is not JSON at all is not discarded: it becomes one segment
  /// labelled as prose, which the policy then redacts. That is deliberate —
  /// an agent that ignores the format is exactly the case the guardrail is
  /// for, and silently dropping it would hide that it happened.
  static List<TurnSegment> parse(String reply) {
    final json = _isolateObject(reply);
    if (json == null) {
      return [
        TurnSegment(
          action: DebateAction.generateNarrativeProse,
          text: reply.trim(),
        ),
      ];
    }

    final segments = json['segments'];
    if (segments is! List) {
      return [
        TurnSegment(
          action: DebateAction.generateNarrativeProse,
          text: reply.trim(),
        ),
      ];
    }

    return [
      for (final segment in segments)
        if (segment is Map<String, dynamic> && segment['text'] is String)
          if ((segment['text'] as String).trim().isNotEmpty)
            TurnSegment(
              action: DebateAction.fromLabel(segment['action'] as String?),
              text: (segment['text'] as String).trim(),
            ),
    ];
  }

  /// Models like to wrap JSON in an explanation or a fence. Find the object.
  static Map<String, dynamic>? _isolateObject(String reply) {
    final start = reply.indexOf('{');
    final end = reply.lastIndexOf('}');
    if (start == -1 || end <= start) return null;
    try {
      final decoded = jsonDecode(reply.substring(start, end + 1));
      return decoded is Map<String, dynamic> ? decoded : null;
    } on FormatException {
      return null;
    }
  }

  static String _cap(String text, int limit) =>
      text.length <= limit ? text : '${text.substring(0, limit)}\n[...trimmed]';
}
