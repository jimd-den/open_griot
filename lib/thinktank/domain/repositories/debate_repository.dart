import '../../../api_credentials/domain/entities/pipe_credentials.dart';
import '../../../foundation/result.dart';
import '../entities/agent.dart';
import '../entities/debate_turn.dart';
import '../policy/turn_redactor.dart';

/// What the roster generator is told.
class RosterBrief {
  const RosterBrief({required this.description, required this.credentials});

  /// Plain English, as the user typed it: *"a skeptical engineer, a creative
  /// historian, and a pragmatic safety officer."*
  final String description;

  final PipeCredentials credentials;
}

/// A generated agent, before it has an id. Every field stays editable
/// afterwards — the generator proposes, it does not decide.
class AgentDraft {
  const AgentDraft({
    required this.name,
    required this.model,
    required this.prompt,
    required this.role,
  });

  final String name;
  final String model;
  final String prompt;
  final AgentRole role;
}

/// What one agent needs in order to take its turn.
class TurnBrief {
  const TurnBrief({
    required this.agent,
    required this.query,
    required this.pins,
    required this.priorTurns,
    required this.credentials,
    this.manuscript = '',
    this.abort,
  });

  final Agent agent;
  final String query;

  /// Entity labels the user pinned. The SRD ranks these below the query and
  /// above the manuscript when the context has to be trimmed.
  final List<String> pins;

  /// Turns 1..N−1, in order. This is the whole difference between an ensemble
  /// and a panel of talking heads, so it is required, not optional.
  final List<DebateTurn> priorTurns;

  final PipeCredentials credentials;

  /// The user's own buffer, when a wiki article is open over one. Sent so the
  /// agent can analyse it — and kept here so the sieve can tell analysis from
  /// continuation.
  final String manuscript;

  /// Completes when the user kills the chain. The gateway cancels the request
  /// in flight rather than waiting for a reply nobody will read.
  final Future<void>? abort;

  DebateTurn? get answering => priorTurns.isEmpty ? null : priorTurns.last;
}

/// One agent's reply, still labelled and not yet judged.
class TurnReply {
  const TurnReply({required this.segments, required this.latencyMs});

  /// Returned unfiltered on purpose: the policy layer is domain logic, and
  /// running it here would put the one rule GRIOT promises inside the layer
  /// that talks to the network.
  final List<TurnSegment> segments;

  final int latencyMs;
}

abstract interface class DebateRepository {
  Future<Result<List<AgentDraft>>> draftRoster(RosterBrief brief);

  Future<Result<TurnReply>> runTurn(TurnBrief brief);
}
