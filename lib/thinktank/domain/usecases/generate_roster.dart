import '../../../api_credentials/domain/entities/pipe_credentials.dart';
import '../../../foundation/failure.dart';
import '../../../foundation/result.dart';
import '../../../foundation/use_case.dart';
import '../entities/agent.dart';
import '../repositories/debate_repository.dart';
import '../repositories/thinktank_repository.dart';

class GenerateRosterInput {
  const GenerateRosterInput({
    required this.description,
    required this.credentials,
  });

  final String description;
  final PipeCredentials credentials;
}

/// Turns a sentence into a panel.
///
/// The generated roster **replaces** whatever was there. That is the honest
/// reading of "generate a roster from this description" — merging would leave
/// the user with a panel that matches neither the old description nor the new
/// one, and the old roster is one undo away in the editor anyway.
final class GenerateRoster implements UseCase<List<Agent>, GenerateRosterInput> {
  const GenerateRoster(this._debate, this._thinktank);

  final DebateRepository _debate;
  final ThinktankRepository _thinktank;

  static const int _minimumDescription = 8;

  @override
  Future<Result<List<Agent>>> call(GenerateRosterInput input) async {
    final description = input.description.trim();
    if (description.length < _minimumDescription) {
      return const Err(
        ParseFailure('stderr: describe the panel in a sentence first.'),
      );
    }
    if (!input.credentials.isUsable) {
      return const Err(
        CredentialFailure('No key yet. Set one in the key panel.'),
      );
    }

    final drafted = await _debate.draftRoster(
      RosterBrief(description: description, credentials: input.credentials),
    );

    return switch (drafted) {
      Err(:final failure) => Err(failure),
      Ok(value: final drafts) when drafts.isEmpty => const Err(
          ParseFailure('The mainframe described no agents. Try again.'),
        ),
      Ok(value: final drafts) =>
        await _thinktank.replaceRoster(_agentsFrom(drafts, input.credentials)),
    };
  }

  /// Names are normalised and de-duplicated here rather than at the editor,
  /// because a generator that returns two `ENGINEER`s should not be able to
  /// produce a transcript where `↳ Replying to ENGINEER` is ambiguous.
  List<Agent> _agentsFrom(List<AgentDraft> drafts, PipeCredentials fallback) {
    final taken = <String>{};
    final agents = <Agent>[];
    var synthesizerSeen = false;

    for (var index = 0; index < drafts.length; index++) {
      final draft = drafts[index];

      var name = Agent.normaliseName(draft.name);
      var suffix = 2;
      while (!taken.add(name)) {
        name = '${Agent.normaliseName(draft.name)}_${suffix++}';
      }

      final isSynthesizer = draft.role == AgentRole.synthesizer;
      final role = isSynthesizer && !synthesizerSeen
          ? AgentRole.synthesizer
          : AgentRole.panelist;
      if (role == AgentRole.synthesizer) synthesizerSeen = true;

      agents.add(
        Agent(
          id: 'agt-${DateTime.now().microsecondsSinceEpoch}-$index',
          name: name,
          model: draft.model.trim().isEmpty
              ? fallback.modelId
              : draft.model.trim(),
          prompt: draft.prompt.trim(),
          role: role,
          ordinal: index,
        ),
      );
    }

    return agents;
  }
}
