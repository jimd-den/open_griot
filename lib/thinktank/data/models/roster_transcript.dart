import 'dart:convert';

import '../../../foundation/persona_prompt.dart';
import '../../domain/entities/agent.dart';
import '../../domain/repositories/debate_repository.dart';

/// Turns a sentence about a panel into agents.
abstract final class RosterTranscript {
  /// [persona] is the user's own default system prompt from Settings, when
  /// they have set one. It is prepended as voice and style — the JSON
  /// contract below it is never negotiable, because a roster that cannot be
  /// parsed is a roster of nobody.
  static String systemPrompt(String defaultModel, {String persona = ''}) => '''
${personaBlock(persona)}You assemble panels of AI agents for a debate console.

The user describes a panel in plain English. Return a roster as JSON and
nothing else:

{"agents": [
  {"name": "ENGINEER_ALPHA",
   "model": "$defaultModel",
   "role": "panelist",
   "prompt": "You are a skeptical systems engineer. You..."}
]}

Rules:
- 2 to 5 agents. Each one must disagree with the others about something.
- "name" is UPPER_SNAKE and describes the stance, not the person.
- "model" must be an OpenRouter model id. Use "$defaultModel" unless the user
  asked for a specific model by name.
- "role" is "panelist", or "synthesizer" for at most one agent, and only if
  the user asked for a summariser or a chair.
- "prompt" is a second-person system prompt, 2-4 sentences, that gives the
  agent a method and a bias — what it looks for first, what it distrusts.
- Never write a prompt that tells an agent to draft, continue, or rewrite the
  user's prose. These agents interrogate; they do not ghostwrite.
''';

  static String userPrompt(String description) =>
      'Assemble a panel from this description:\n\n$description';

  static List<AgentDraft> parse(String reply) {
    final start = reply.indexOf('{');
    final end = reply.lastIndexOf('}');
    if (start == -1 || end <= start) return const [];

    final Object? decoded;
    try {
      decoded = jsonDecode(reply.substring(start, end + 1));
    } on FormatException {
      return const [];
    }

    if (decoded is! Map<String, dynamic>) return const [];
    final agents = decoded['agents'];
    if (agents is! List) return const [];

    return [
      for (final agent in agents)
        if (agent is Map<String, dynamic>)
          if (agent['prompt'] is String &&
              (agent['prompt'] as String).trim().isNotEmpty)
            AgentDraft(
              name: agent['name'] as String? ?? 'AGENT',
              model: agent['model'] as String? ?? '',
              prompt: agent['prompt'] as String,
              // Anything but the exact word is a panelist. A roster that
              // accidentally reads as all-synthesizer would have nobody to
              // synthesise.
              role: (agent['role'] as String?)?.trim().toLowerCase() ==
                      'synthesizer'
                  ? AgentRole.synthesizer
                  : AgentRole.panelist,
            ),
    ];
  }
}
