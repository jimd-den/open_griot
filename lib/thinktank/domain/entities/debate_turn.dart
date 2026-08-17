import 'package:equatable/equatable.dart';

/// How a turn ended. Every one of these is a state the user can act on, which
/// is why a failure is a status and not an exception that loses the chain.
enum TurnStatus {
  running('RUNNING'),
  complete('COMPLETE'),
  failed('FAILED'),
  timeout('TIMEOUT'),
  skipped('SKIPPED'),
  cancelled('CANCELLED');

  const TurnStatus(this.label);

  final String label;

  bool get isSettled => this != TurnStatus.running;

  static TurnStatus fromName(String name) => TurnStatus.values.firstWhere(
        (status) => status.name == name,
        orElse: () => TurnStatus.complete,
      );
}

/// One agent speaking once.
///
/// The field that makes this an ensemble rather than a panel is [replyTo]:
/// every turn after the first names the turn it is answering, and the agent
/// that produced it was shown that turn's text. Remove it and you have three
/// talking heads.
class DebateTurn extends Equatable {
  const DebateTurn({
    required this.id,
    required this.chainId,
    required this.index,
    required this.agentName,
    required this.model,
    required this.replyTo,
    required this.content,
    required this.status,
    this.redactionCount = 0,
    this.latencyMs = 0,
    this.error,
  });

  final String id;
  final String chainId;

  /// Position in the chain, from zero.
  final int index;

  final String agentName;
  final String model;

  /// The agent this turn answers, or null for the first turn — which answers
  /// the user.
  final String? replyTo;

  /// What the agent said, **after** the policy layer has run over it. Denied
  /// spans have already become visible redaction markers; the raw text is
  /// never kept, so it cannot leak later through a screen that forgot to
  /// filter.
  final String content;

  final TurnStatus status;

  /// How many spans the policy replaced. Shown in the footer, because a
  /// guardrail firing is information the user wants.
  final int redactionCount;

  final int latencyMs;

  /// Set when [status] is failed or timeout; rendered verbatim, per the SRD's
  /// refusal to invent friendlier error text than the gateway gave.
  final String? error;

  bool get wasRedacted => redactionCount > 0;

  /// `↳ Replying to ENGINEER_ALPHA`, or nothing for the opening turn.
  String? get replyLine => replyTo == null ? null : '↳ Replying to $replyTo';

  String get footer {
    final parts = <String>[model, '${latencyMs}ms'];
    if (wasRedacted) parts.add('$redactionCount REDACTED');
    return parts.join(' • ');
  }

  DebateTurn copyWith({
    String? content,
    TurnStatus? status,
    int? redactionCount,
    int? latencyMs,
    String? error,
  }) =>
      DebateTurn(
        id: id,
        chainId: chainId,
        index: index,
        agentName: agentName,
        model: model,
        replyTo: replyTo,
        content: content ?? this.content,
        status: status ?? this.status,
        redactionCount: redactionCount ?? this.redactionCount,
        latencyMs: latencyMs ?? this.latencyMs,
        error: error ?? this.error,
      );

  @override
  List<Object?> get props => [
        id,
        chainId,
        index,
        agentName,
        model,
        replyTo,
        content,
        status,
        redactionCount,
        latencyMs,
        error,
      ];
}
