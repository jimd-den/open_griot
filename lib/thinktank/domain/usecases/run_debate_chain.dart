import 'dart:async';
import 'dart:math';

import '../../../api_credentials/domain/entities/pipe_credentials.dart';
import '../../../foundation/failure.dart';
import '../../../foundation/result.dart';
import '../entities/agent.dart';
import '../entities/debate_chain.dart';
import '../entities/debate_turn.dart';
import '../policy/debate_policy.dart';
import '../policy/turn_redactor.dart';
import '../repositories/chain_archivist.dart';
import '../repositories/debate_repository.dart';
import '../repositories/thinktank_repository.dart';

/// Everything one run of the ensemble needs.
class DebateChainInput {
  const DebateChainInput({
    required this.query,
    required this.roster,
    required this.credentials,
    this.pins = const [],
    this.manuscript = '',
    this.rounds = 1,
    this.kind = ChainKind.thinktank,
    this.resume,
  });

  final String query;
  final List<Agent> roster;
  final PipeCredentials credentials;
  final List<String> pins;
  final String manuscript;

  /// 1–3. Extra rounds re-run the panelists with everything said so far, which
  /// is how a debate converges instead of just ending.
  final int rounds;

  final ChainKind kind;

  /// A chain being continued after a failure — its settled turns are kept and
  /// the schedule picks up at the first gap.
  final DebateChain? resume;

  /// Used by RETRY and SKIP, which run the same query and roster again with
  /// only [resume] changed — the failed turn dropped, or replaced with a
  /// skipped placeholder, respectively.
  DebateChainInput copyWith({DebateChain? resume}) => DebateChainInput(
        query: query,
        roster: roster,
        credentials: credentials,
        pins: pins,
        manuscript: manuscript,
        rounds: rounds,
        kind: kind,
        resume: resume ?? this.resume,
      );
}

/// A chain that is running now.
class ChainRun {
  ChainRun._(this._updates, this._kill);

  final Stream<DebateChain> _updates;
  final void Function() _kill;

  /// Emits the whole chain each time a turn lands. The last emission is always
  /// a settled chain.
  Stream<DebateChain> get updates => _updates;

  /// SIGPIPE. Aborts the request in flight, skips every remaining turn, and
  /// persists what was already said as CANCELLED. Safe to call more than once.
  void kill() => _kill();
}

/// Runs the roster against a query, one agent at a time.
///
/// The rule that defines this feature is in [_briefFor]: agent N is handed
/// turns 1..N−1. Everything else here — the schedule, the kill switch, the
/// archiving — exists to serve that one sequential read.
class RunDebateChain {
  RunDebateChain(
    this._debate,
    this._thinktank,
    this._archivists, {
    DebatePolicy? policy,
  }) : policy = policy ?? DebatePolicy();

  final DebateRepository _debate;
  final ThinktankRepository _thinktank;
  final List<ChainArchivist> _archivists;

  /// Exposed so the rules sheet shows the policy that is actually running.
  final DebatePolicy policy;

  static const int maxTurns = 12;

  final Random _random = Random();

  /// Pre-flight. Everything that can be known to be wrong before a single
  /// token is spent is refused here, so the dock can say why.
  Result<ChainRun> start(DebateChainInput input) {
    if (input.query.trim().isEmpty) {
      return const Err(ParseFailure('stderr: empty query'));
    }
    if (input.roster.isEmpty) {
      return const Err(ParseFailure('stderr: roster empty'));
    }
    if (!input.credentials.isUsable) {
      return const Err(
        CredentialFailure('stderr: no key. Set one in the key panel.'),
      );
    }

    final abort = Completer<void>();
    final controller = StreamController<DebateChain>();

    void kill() {
      if (!abort.isCompleted) abort.complete();
    }

    controller.onCancel = kill;

    unawaited(_drive(input, controller, abort));

    return Ok(ChainRun._(controller.stream, kill));
  }

  /// Panelists in order, once per round, with any synthesizer last and only
  /// once — a synthesizer that spoke every round would be summarising itself.
  List<Agent> _schedule(List<Agent> roster, int rounds) {
    final panelists = [...roster.where((a) => !a.isSynthesizer)]
      ..sort((a, b) => a.ordinal.compareTo(b.ordinal));
    final synthesizer =
        roster.where((agent) => agent.isSynthesizer).firstOrNull;

    final plan = <Agent>[
      for (var round = 0; round < rounds.clamp(1, 3); round++) ...panelists,
      ?synthesizer,
    ];

    return plan.length <= maxTurns
        ? plan
        : plan.sublist(0, maxTurns);
  }

  Future<void> _drive(
    DebateChainInput input,
    StreamController<DebateChain> controller,
    Completer<void> abort,
  ) async {
    final plan = _schedule(input.roster, input.rounds);

    var chain = input.resume?.copyWith(status: ChainStatus.running) ??
        DebateChain(
          id: _newId('chn'),
          query: input.query.trim(),
          pins: List.unmodifiable(input.pins),
          turns: const [],
          status: ChainStatus.running,
          kind: input.kind,
          startedAt: DateTime.now(),
        );

    // A resumed chain keeps only what it finished. A failed turn is dropped so
    // the schedule re-runs it with identical context — that is what RETRY is.
    chain = chain.copyWith(
      turns: [
        for (final turn in chain.turns)
          if (turn.status == TurnStatus.complete ||
              turn.status == TurnStatus.skipped)
            turn,
      ],
    );

    controller.add(chain);

    var halted = false;

    for (var index = 0; index < plan.length; index++) {
      if (chain.turns.any((turn) => turn.index == index)) continue;

      if (abort.isCompleted) {
        chain = chain.copyWith(status: ChainStatus.cancelled);
        halted = true;
        break;
      }

      final agent = plan[index];
      final reply = await _debate.runTurn(
        _briefFor(input, agent, chain, abort.future),
      );

      if (abort.isCompleted) {
        chain = chain.copyWith(status: ChainStatus.cancelled);
        halted = true;
        break;
      }

      final turn = reply.fold(
        onOk: (value) {
          final redacted = TurnRedactor.apply(
            value.segments,
            policy: policy,
            manuscript: input.manuscript,
            role: agent.role.name,
          );
          return _turn(
            chain: chain,
            index: index,
            agent: agent,
            content: redacted.isEmpty
                ? TurnRedactor.marker
                : redacted.content,
            status: TurnStatus.complete,
            redactionCount: redacted.redactionCount,
            latencyMs: value.latencyMs,
          );
        },
        onErr: (failure) => _turn(
          chain: chain,
          index: index,
          agent: agent,
          content: '',
          status: failure is TimeoutFailure
              ? TurnStatus.timeout
              : TurnStatus.failed,
          error: '${failure.code}: ${failure.message}',
        ),
      );

      chain = chain.withTurn(turn);
      controller.add(chain);

      // A failed turn stops the chain where it stands. Auto-advancing would
      // hand the next agent a hole in the argument it cannot see.
      if (turn.status != TurnStatus.complete) {
        chain = chain.copyWith(status: ChainStatus.failed);
        halted = true;
        break;
      }
    }

    if (!halted) {
      chain = chain.copyWith(
        status: abort.isCompleted ? ChainStatus.cancelled : ChainStatus.complete,
      );
    }

    await _settle(chain);

    controller.add(chain);
    await controller.close();
  }

  TurnBrief _briefFor(
    DebateChainInput input,
    Agent agent,
    DebateChain chain,
    Future<void> abort,
  ) =>
      TurnBrief(
        agent: agent,
        query: chain.query,
        pins: chain.pins,
        // Everything said so far, in order. Not a summary, not the last turn
        // alone: the ensemble only works if each agent hears the whole set.
        priorTurns: [
          for (final turn in chain.turns)
            if (turn.status == TurnStatus.complete) turn,
        ],
        credentials: input.credentials,
        manuscript: input.manuscript,
        abort: abort,
      );

  DebateTurn _turn({
    required DebateChain chain,
    required int index,
    required Agent agent,
    required String content,
    required TurnStatus status,
    int redactionCount = 0,
    int latencyMs = 0,
    String? error,
  }) {
    final spoken = [
      for (final turn in chain.turns)
        if (turn.status == TurnStatus.complete) turn,
    ];

    return DebateTurn(
      id: _newId('trn'),
      chainId: chain.id,
      index: index,
      agentName: agent.name,
      model: agent.model,
      replyTo: spoken.isEmpty ? null : spoken.last.agentName,
      content: content,
      status: status,
      redactionCount: redactionCount,
      latencyMs: latencyMs,
      error: error,
    );
  }

  /// Persist first, then tell the archivists. A wiki entry pointing at a chain
  /// that was never stored would be worse than a chain nobody indexed.
  Future<void> _settle(DebateChain chain) async {
    await _thinktank.saveChain(chain);

    for (final archivist in _archivists) {
      try {
        await archivist.onChainSettled(chain);
      } catch (_) {
        // An archivist that breaks must not take the transcript with it. The
        // chain is already saved; indexing is the part that can be retried.
      }
    }
  }

  String _newId(String prefix) {
    final stamp = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
    final salt = _random.nextInt(0xFFFF).toRadixString(36).padLeft(4, '0');
    return '$prefix-$stamp-$salt';
  }
}
