import '../../domain/entities/agent.dart';
import '../../domain/entities/debate_chain.dart';
import '../../domain/entities/debate_turn.dart';

class AgentModel {
  const AgentModel({
    required this.id,
    required this.name,
    required this.model,
    required this.prompt,
    required this.role,
    required this.ordinal,
  });

  final String id;
  final String name;
  final String model;
  final String prompt;
  final String role;
  final int ordinal;

  factory AgentModel.fromJson(Map<String, dynamic> json) => AgentModel(
        id: json['id'] as String,
        name: json['name'] as String? ?? 'AGENT',
        model: json['model'] as String? ?? '',
        prompt: json['prompt'] as String? ?? '',
        role: json['role'] as String? ?? AgentRole.panelist.name,
        ordinal: json['ordinal'] as int? ?? 0,
      );

  factory AgentModel.fromEntity(Agent agent) => AgentModel(
        id: agent.id,
        name: agent.name,
        model: agent.model,
        prompt: agent.prompt,
        role: agent.role.name,
        ordinal: agent.ordinal,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'model': model,
        'prompt': prompt,
        'role': role,
        'ordinal': ordinal,
      };

  Agent toEntity() => Agent(
        id: id,
        name: name,
        model: model,
        prompt: prompt,
        role: AgentRole.fromName(role),
        ordinal: ordinal,
      );
}

class DebateTurnModel {
  const DebateTurnModel({
    required this.id,
    required this.chainId,
    required this.index,
    required this.agentName,
    required this.model,
    required this.replyTo,
    required this.content,
    required this.status,
    required this.redactionCount,
    required this.latencyMs,
    required this.error,
  });

  final String id;
  final String chainId;
  final int index;
  final String agentName;
  final String model;
  final String? replyTo;
  final String content;
  final String status;
  final int redactionCount;
  final int latencyMs;
  final String? error;

  factory DebateTurnModel.fromJson(Map<String, dynamic> json) =>
      DebateTurnModel(
        id: json['id'] as String,
        chainId: json['chainId'] as String? ?? '',
        index: json['index'] as int? ?? 0,
        agentName: json['agentName'] as String? ?? 'AGENT',
        model: json['model'] as String? ?? '',
        replyTo: json['replyTo'] as String?,
        content: json['content'] as String? ?? '',
        status: json['status'] as String? ?? TurnStatus.complete.name,
        redactionCount: json['redactions'] as int? ?? 0,
        latencyMs: json['latencyMs'] as int? ?? 0,
        error: json['error'] as String?,
      );

  factory DebateTurnModel.fromEntity(DebateTurn turn) => DebateTurnModel(
        id: turn.id,
        chainId: turn.chainId,
        index: turn.index,
        agentName: turn.agentName,
        model: turn.model,
        replyTo: turn.replyTo,
        content: turn.content,
        status: turn.status.name,
        redactionCount: turn.redactionCount,
        latencyMs: turn.latencyMs,
        error: turn.error,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'chainId': chainId,
        'index': index,
        'agentName': agentName,
        'model': model,
        'replyTo': replyTo,
        'content': content,
        'status': status,
        'redactions': redactionCount,
        'latencyMs': latencyMs,
        'error': error,
      };

  DebateTurn toEntity() => DebateTurn(
        id: id,
        chainId: chainId,
        index: index,
        agentName: agentName,
        model: model,
        replyTo: replyTo,
        content: content,
        status: TurnStatus.fromName(status),
        redactionCount: redactionCount,
        latencyMs: latencyMs,
        error: error,
      );
}

class DebateChainModel {
  const DebateChainModel({
    required this.id,
    required this.query,
    required this.pins,
    required this.turns,
    required this.status,
    required this.kind,
    required this.startedAtMillis,
  });

  final String id;
  final String query;
  final List<String> pins;
  final List<DebateTurnModel> turns;
  final String status;
  final String kind;
  final int startedAtMillis;

  factory DebateChainModel.fromJson(Map<String, dynamic> json) =>
      DebateChainModel(
        id: json['id'] as String,
        query: json['query'] as String? ?? '',
        pins: [
          for (final pin in (json['pins'] as List? ?? const []))
            if (pin is String) pin,
        ],
        turns: [
          for (final turn in (json['turns'] as List? ?? const []))
            if (turn is Map<String, dynamic>) DebateTurnModel.fromJson(turn),
        ],
        status: json['status'] as String? ?? ChainStatus.complete.name,
        kind: json['kind'] as String? ?? ChainKind.thinktank.name,
        startedAtMillis: json['startedAt'] as int? ?? 0,
      );

  factory DebateChainModel.fromEntity(DebateChain chain) => DebateChainModel(
        id: chain.id,
        query: chain.query,
        pins: chain.pins,
        turns: chain.turns.map(DebateTurnModel.fromEntity).toList(),
        status: chain.status.name,
        kind: chain.kind.name,
        startedAtMillis: chain.startedAt.millisecondsSinceEpoch,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'query': query,
        'pins': pins,
        'turns': turns.map((turn) => turn.toJson()).toList(),
        'status': status,
        'kind': kind,
        'startedAt': startedAtMillis,
      };

  DebateChain toEntity() => DebateChain(
        id: id,
        query: query,
        pins: List.unmodifiable(pins),
        turns: turns.map((turn) => turn.toEntity()).toList(growable: false),
        status: ChainStatus.fromName(status),
        kind: ChainKind.fromName(kind),
        startedAt: DateTime.fromMillisecondsSinceEpoch(startedAtMillis),
      );
}
