import 'dart:convert';

import '../../domain/entities/beat_stage.dart';
import '../../domain/policy/story_action.dart';
import '../../domain/policy/story_policy.dart';

/// One candidate line from the model, before the policy has ruled on it.
class ProvocationDraft {
  const ProvocationDraft({required this.action, required this.text});

  final StoryAction action;
  final String text;
}

/// The conversation with the interrogator: what it is told, and how its reply
/// is read back.
///
/// # Why the policy source is pasted into the system prompt
///
/// The Dart-side check is what actually enforces the rule, and it would work
/// with no prompt at all — every prose line would simply be refused. Showing
/// the model the policy it is being judged against just makes refusal rarer.
/// The prompt is the courtesy; the interpreter is the guarantee.
abstract final class ProvocationTranscript {
  static String systemPrompt(StoryPolicy policy) => '''
You are the interrogator in GRIOT, a writing tool. You are NOT a ghostwriter.

You will be shown a passage of a novel in progress. You must never continue it,
rewrite it, suggest wording, or produce any narrative prose whatsoever. Not one
sentence of story text, not even as an example.

You ask questions. That is all you do.

The rule you are judged against is evaluated on the writer's device before
anything you say reaches them:

${policy.source}

Reply with ONLY a JSON array, no prose outside it, no code fences.
Each element: {"kind": "<one of: sensory | contradiction | stakes>",
               "text": "<a single sharp question, under 30 words>"}

  sensory       — a question about concrete physical detail in this moment.
  contradiction — a thematic tension the passage has set up but not faced.
  stakes        — a question about what it would cost if this went wrong.

Produce between 2 and 5 elements. Every "text" MUST end in a question mark.
Use the writer's own names and terminology. Never propose an answer.''';

  static String userPromptFor({
    required String beatTitle,
    required BeatStage stage,
    required List<String> artifactNames,
    required String manuscript,
  }) {
    final shelf = artifactNames.isEmpty
        ? 'None pinned.'
        : artifactNames.join(', ');
    return '''
BEAT: $beatTitle
STAGE: ${stage.label}
PINNED REFERENCES: $shelf

The passage the writer is stuck on:

$manuscript''';
  }

  static List<ProvocationDraft> parse(String reply) {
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
        .map(_draftFrom)
        .whereType<ProvocationDraft>()
        .toList(growable: false);
  }

  static String? _isolateJsonArray(String reply) {
    final start = reply.indexOf('[');
    final end = reply.lastIndexOf(']');
    if (start == -1 || end == -1 || end <= start) return null;
    return reply.substring(start, end + 1);
  }

  static ProvocationDraft? _draftFrom(Map row) {
    final text = (row['text'] as Object?)?.toString().trim() ?? '';
    if (text.isEmpty) return null;

    final kind = (row['kind'] as Object?)?.toString().trim().toLowerCase();
    final action = switch (kind) {
      'sensory' => StoryAction.askSensoryQuestion,
      'contradiction' => StoryAction.surfaceThematicContradiction,
      'stakes' => StoryAction.proposeStakesEscalation,
      // An unrecognised kind is not given the benefit of the doubt. It is
      // classified as prose, which the policy denies — so a model that invents
      // a new category gets refused rather than waved through.
      _ => StoryAction.generateProse,
    };

    // A line that is not a question is prose, whatever the model labelled it.
    // This is the check that catches "Maya reached for the terminal." arriving
    // under the "sensory" tag.
    if (!text.endsWith('?')) {
      return ProvocationDraft(action: StoryAction.generateProse, text: text);
    }

    return ProvocationDraft(action: action, text: text);
  }
}
