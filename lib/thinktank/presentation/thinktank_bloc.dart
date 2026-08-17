import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../api_credentials/domain/entities/pipe_credentials.dart';
import '../../api_credentials/domain/usecases/read_credentials.dart';
import '../../foundation/failure.dart';
import '../../foundation/result.dart';
import '../../foundation/scheme/scheme_policy.dart';
import '../../foundation/use_case.dart';
import '../domain/entities/agent.dart';
import '../domain/entities/debate_chain.dart';
import '../domain/entities/debate_turn.dart';
import '../domain/policy/debate_policy.dart';
import '../domain/usecases/generate_roster.dart';
import '../domain/usecases/manage_roster.dart';
import '../domain/usecases/run_debate_chain.dart';

sealed class ThinktankEvent extends Equatable {
  const ThinktankEvent();

  @override
  List<Object?> get props => const [];
}

final class ThinktankOpened extends ThinktankEvent {
  const ThinktankOpened();
}

final class RosterGenerateRequested extends ThinktankEvent {
  const RosterGenerateRequested(this.description);

  final String description;

  @override
  List<Object?> get props => [description];
}

final class AgentSaveRequested extends ThinktankEvent {
  const AgentSaveRequested({
    this.id,
    required this.name,
    required this.model,
    required this.prompt,
    required this.role,
  });

  final String? id;
  final String name;
  final String model;
  final String prompt;
  final AgentRole role;

  @override
  List<Object?> get props => [id, name, model, prompt, role];
}

final class AgentRemoveRequested extends ThinktankEvent {
  const AgentRemoveRequested(this.id);

  final String id;

  @override
  List<Object?> get props => [id];
}

final class QuerySubmitted extends ThinktankEvent {
  const QuerySubmitted(this.query);

  final String query;

  @override
  List<Object?> get props => [query];
}

final class ChainKillRequested extends ThinktankEvent {
  const ChainKillRequested();
}

final class ChainRetryRequested extends ThinktankEvent {
  const ChainRetryRequested();
}

final class TurnSkipRequested extends ThinktankEvent {
  const TurnSkipRequested(this.turnIndex);

  final int turnIndex;

  @override
  List<Object?> get props => [turnIndex];
}

final class RulesSheetToggled extends ThinktankEvent {
  const RulesSheetToggled();
}

/// Clears the error banner without touching anything it was reporting on.
final class FailureDismissed extends ThinktankEvent {
  const FailureDismissed();
}

enum ThinktankStatus { initial, loading, ready, failure }

class ThinktankState extends Equatable {
  const ThinktankState({
    this.status = ThinktankStatus.initial,
    this.agents = const [],
    this.activeChain,
    this.rulesVisible = false,
    this.failure,
  });

  final ThinktankStatus status;
  final List<Agent> agents;

  /// The chain being watched right now — running, or the last one to settle.
  final DebateChain? activeChain;

  final bool rulesVisible;
  final Failure? failure;

  bool get isRunning => activeChain?.isRunning ?? false;

  bool get canRetry =>
      activeChain != null &&
      !isRunning &&
      activeChain!.turns.any((turn) => turn.status == TurnStatus.failed);

  ThinktankState copyWith({
    ThinktankStatus? status,
    List<Agent>? agents,
    DebateChain? activeChain,
    bool? rulesVisible,
    Failure? failure,
    // A persistent banner needs to survive every unrelated state change
    // without every call site remembering to carry it forward — so it does,
    // by default, and only this flag clears it.
    bool clearFailure = false,
  }) =>
      ThinktankState(
        status: status ?? this.status,
        agents: agents ?? this.agents,
        activeChain: activeChain ?? this.activeChain,
        rulesVisible: rulesVisible ?? this.rulesVisible,
        failure: clearFailure ? null : (failure ?? this.failure),
      );

  @override
  List<Object?> get props =>
      [status, agents, activeChain, rulesVisible, failure];
}

/// Drives the thinktank console.
///
/// # Why the running chain is watched, not awaited
///
/// [RunDebateChain.start] hands back a [ChainRun] the instant the first turn
/// is admitted — it does not wait for the chain to finish. This bloc holds
/// that stream open with `emit.forEach` and re-emits the chain on every turn,
/// which is what lets the debate room grow one bubble at a time instead of
/// appearing all at once when the whole thing is done.
class ThinktankBloc extends Bloc<ThinktankEvent, ThinktankState> {
  ThinktankBloc({
    required this.listAgents,
    required this.saveAgent,
    required this.removeAgent,
    required this.generateRoster,
    required this.runDebateChain,
    required this.readCredentials,
    required this.policy,
  }) : super(const ThinktankState()) {
    on<ThinktankOpened>(_onOpened);
    on<RosterGenerateRequested>(_onRosterGenerateRequested);
    on<AgentSaveRequested>(_onAgentSaveRequested);
    on<AgentRemoveRequested>(_onAgentRemoveRequested);
    on<QuerySubmitted>(_onQuerySubmitted);
    on<ChainKillRequested>(_onChainKillRequested);
    on<ChainRetryRequested>(_onChainRetryRequested);
    on<TurnSkipRequested>(_onTurnSkipRequested);
    on<RulesSheetToggled>(_onRulesSheetToggled);
    on<FailureDismissed>(_onFailureDismissed);
  }

  final ListAgents listAgents;
  final SaveAgent saveAgent;
  final RemoveAgent removeAgent;
  final GenerateRoster generateRoster;
  final RunDebateChain runDebateChain;
  final ReadCredentials readCredentials;
  final DebatePolicy policy;

  /// The query and roster the running chain was started with — kept so
  /// RETRY and SKIP can resume the same chain rather than starting a new one.
  DebateChainInput? _lastInput;
  ChainRun? _activeRun;

  List<PolicyRuling> get rulesSheet => policy.auditAll();

  Future<void> _onOpened(
    ThinktankOpened event,
    Emitter<ThinktankState> emit,
  ) async {
    emit(state.copyWith(status: ThinktankStatus.loading));
    final agents = await listAgents(const NoInput());
    switch (agents) {
      case Err(:final failure):
        emit(_fail(failure));
      case Ok(:final value):
        emit(state.copyWith(
          status: ThinktankStatus.ready,
          agents: value,
          clearFailure: true,
        ));
    }
  }

  Future<void> _onRosterGenerateRequested(
    RosterGenerateRequested event,
    Emitter<ThinktankState> emit,
  ) async {
    final credentials = await _credentials(emit);
    if (credentials == null) return;

    emit(state.copyWith(status: ThinktankStatus.loading));
    final result = await generateRoster(
      GenerateRosterInput(description: event.description, credentials: credentials),
    );

    switch (result) {
      case Err(:final failure):
        emit(_fail(failure));
      case Ok(:final value):
        emit(state.copyWith(
          status: ThinktankStatus.ready,
          agents: value,
          clearFailure: true,
        ));
    }
  }

  Future<void> _onAgentSaveRequested(
    AgentSaveRequested event,
    Emitter<ThinktankState> emit,
  ) async {
    final result = await saveAgent(
      SaveAgentInput(
        id: event.id,
        name: event.name,
        model: event.model,
        prompt: event.prompt,
        role: event.role,
      ),
    );

    switch (result) {
      case Err(:final failure):
        emit(_fail(failure));
      case Ok():
        add(const ThinktankOpened());
    }
  }

  Future<void> _onAgentRemoveRequested(
    AgentRemoveRequested event,
    Emitter<ThinktankState> emit,
  ) async {
    final result = await removeAgent(event.id);
    switch (result) {
      case Err(:final failure):
        emit(_fail(failure));
      case Ok():
        add(const ThinktankOpened());
    }
  }

  Future<void> _onQuerySubmitted(
    QuerySubmitted event,
    Emitter<ThinktankState> emit,
  ) async {
    final query = event.query.trim();
    if (query.isEmpty) return emit(_fail(const ParseFailure('stderr: empty query')));
    if (state.agents.isEmpty) {
      return emit(_fail(const ParseFailure('stderr: roster empty')));
    }

    final credentials = await _credentials(emit);
    if (credentials == null) return;

    final input = DebateChainInput(
      query: query,
      roster: state.agents,
      credentials: credentials,
      kind: ChainKind.thinktank,
    );

    await _run(input, emit);
  }

  Future<void> _onChainKillRequested(
    ChainKillRequested event,
    Emitter<ThinktankState> emit,
  ) async {
    _activeRun?.kill();
  }

  Future<void> _onChainRetryRequested(
    ChainRetryRequested event,
    Emitter<ThinktankState> emit,
  ) async {
    final input = _lastInput;
    final chain = state.activeChain;
    if (input == null || chain == null) return;

    // Resuming drops any turn that did not complete, so simply handing the
    // chain back as `resume` is the whole of retry: the failed turn is gone
    // from the filtered set and the schedule lands on it again.
    await _run(input.copyWith(resume: chain), emit);
  }

  Future<void> _onTurnSkipRequested(
    TurnSkipRequested event,
    Emitter<ThinktankState> emit,
  ) async {
    final input = _lastInput;
    final chain = state.activeChain;
    if (input == null || chain == null) return;

    final target = chain.turns
        .where((turn) => turn.index == event.turnIndex)
        .firstOrNull;
    if (target == null || target.status.isSettled == false) return;

    // A skipped turn is a settled one with nothing said. Resume's filter
    // keeps it, so the schedule steps past this index instead of retrying it.
    final skipped = target.copyWith(
      status: TurnStatus.skipped,
      content: '',
      error: null,
    );
    await _run(input.copyWith(resume: chain.withTurn(skipped)), emit);
  }

  void _onRulesSheetToggled(
    RulesSheetToggled event,
    Emitter<ThinktankState> emit,
  ) {
    emit(state.copyWith(rulesVisible: !state.rulesVisible));
  }

  void _onFailureDismissed(
    FailureDismissed event,
    Emitter<ThinktankState> emit,
  ) {
    emit(state.copyWith(clearFailure: true));
  }

  Future<void> _run(DebateChainInput input, Emitter<ThinktankState> emit) async {
    final started = runDebateChain.start(input);
    switch (started) {
      case Err(:final failure):
        return emit(_fail(failure));
      case Ok(:final value):
        _lastInput = input;
        _activeRun = value;
        // A confirmed new chain supersedes whatever error was showing —
        // later turn-by-turn updates then preserve it by default, so a
        // mid-turn failure still stays visible through to the next chain.
        emit(state.copyWith(clearFailure: true));
        await emit.forEach<DebateChain>(
          value.updates,
          onData: (chain) => state.copyWith(
            status: ThinktankStatus.ready,
            activeChain: chain,
          ),
        );
    }
  }

  Future<PipeCredentials?> _credentials(Emitter<ThinktankState> emit) async {
    final credentials = await readCredentials(const NoInput());
    if (credentials case Err(:final failure)) {
      emit(_fail(failure));
      return null;
    }
    return (credentials as Ok<PipeCredentials>).value;
  }

  ThinktankState _fail(Failure failure) =>
      state.copyWith(status: ThinktankStatus.failure, failure: failure);
}
