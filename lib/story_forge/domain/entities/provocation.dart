import 'package:equatable/equatable.dart';

import '../policy/story_action.dart';

/// One question the interrogator put to the writer.
///
/// # Why a provocation records which action produced it
///
/// The policy allows three kinds of output and forbids a fourth. Storing the
/// [action] alongside the text means the ruling is auditable after the fact:
/// every provocation on screen can be traced to the clause that permitted it,
/// and anything the policy denied never became a Provocation at all.
class Provocation extends Equatable {
  const Provocation({
    required this.id,
    required this.beatId,
    required this.action,
    required this.text,
    required this.askedAt,
  });

  final String id;
  final String beatId;

  /// The permitted action this line was admitted under.
  final StoryAction action;

  /// The question itself, as the writer reads it.
  final String text;

  final DateTime askedAt;

  /// `[PROVOCATION]` / `[CONTRADICTION]` / `[STAKES]` — the panel's prefix.
  String get tag => switch (action) {
        StoryAction.askSensoryQuestion => 'PROVOCATION',
        StoryAction.surfaceThematicContradiction => 'CONTRADICTION',
        StoryAction.proposeStakesEscalation => 'STAKES',
        StoryAction.generateProse => 'REFUSED',
      };

  @override
  List<Object?> get props => [id, beatId, action, text, askedAt];
}
