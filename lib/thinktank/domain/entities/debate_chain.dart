import 'package:equatable/equatable.dart';

import 'debate_turn.dart';

enum ChainStatus {
  running('RUNNING'),
  complete('COMPLETE'),
  cancelled('CANCELLED'),
  failed('FAILED');

  const ChainStatus(this.label);

  final String label;

  bool get isSettled => this != ChainStatus.running;

  static ChainStatus fromName(String name) => ChainStatus.values.firstWhere(
        (status) => status.name == name,
        orElse: () => ChainStatus.complete,
      );
}

/// Who was asked.
enum ChainKind {
  soloMainframe('SOLO MAINFRAME'),
  thinktank('THINKTANK MULTI-AGENT');

  const ChainKind(this.label);

  final String label;

  static ChainKind fromName(String name) => ChainKind.values.firstWhere(
        (kind) => kind.name == name,
        orElse: () => ChainKind.thinktank,
      );
}

/// One query, run once against one roster.
///
/// A chain is the unit that persists. It persists on cancellation and on
/// failure too — a killed debate that produced two good turns is worth more
/// than a clean slate, and throwing it away would make killing feel expensive
/// when the whole point is that it should feel free.
class DebateChain extends Equatable {
  const DebateChain({
    required this.id,
    required this.query,
    required this.pins,
    required this.turns,
    required this.status,
    required this.kind,
    required this.startedAt,
  });

  final String id;

  final String query;

  /// Entity labels that were attached to the working context when the query
  /// ran. Stored on the chain, not looked up later, so re-reading an old
  /// entry shows what the mainframe actually saw.
  final List<String> pins;

  final List<DebateTurn> turns;
  final ChainStatus status;
  final ChainKind kind;
  final DateTime startedAt;

  bool get isRunning => status == ChainStatus.running;

  int get redactionCount =>
      turns.fold(0, (total, turn) => total + turn.redactionCount);

  /// The last turn that actually said something — what a history card
  /// summarises, and what a synthesizer's absence falls back to.
  DebateTurn? get lastSpokenTurn {
    for (final turn in turns.reversed) {
      if (turn.status == TurnStatus.complete && turn.content.trim().isNotEmpty) {
        return turn;
      }
    }
    return null;
  }

  /// One line for a history card. Never invents a summary: it quotes.
  String get summary {
    final closing = lastSpokenTurn;
    if (closing == null) return 'No turn completed.';
    final flat = closing.content.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (flat.length <= 96) return flat;
    return '${flat.substring(0, 93)}...';
  }

  DebateChain copyWith({List<DebateTurn>? turns, ChainStatus? status}) =>
      DebateChain(
        id: id,
        query: query,
        pins: pins,
        turns: turns ?? this.turns,
        status: status ?? this.status,
        kind: kind,
        startedAt: startedAt,
      );

  DebateChain withTurn(DebateTurn turn) {
    final next = [...turns];
    final at = next.indexWhere((existing) => existing.id == turn.id);
    if (at == -1) {
      next.add(turn);
    } else {
      next[at] = turn;
    }
    return copyWith(turns: next);
  }

  @override
  List<Object?> get props => [id, query, pins, turns, status, kind, startedAt];
}
