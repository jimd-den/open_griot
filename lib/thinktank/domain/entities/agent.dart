import 'package:equatable/equatable.dart';

/// What an agent is for in a chain.
enum AgentRole {
  /// Speaks in turn order, answering the query and the turns before it.
  panelist('PANELIST'),

  /// Speaks last, and only compresses what the panel said into a position.
  /// At most one synthesizer per roster — two would each be summarising a
  /// summary.
  synthesizer('SYNTHESIZER');

  const AgentRole(this.label);

  final String label;

  static AgentRole fromName(String name) => AgentRole.values.firstWhere(
        (role) => role.name == name,
        orElse: () => AgentRole.panelist,
      );
}

/// One voice in the ensemble.
///
/// An agent is deliberately thin: a name, a model, and a prompt. The
/// personality lives entirely in the prompt, which is why a roster generated
/// from a sentence is worth as much as one assembled by hand — and why every
/// generated field stays editable.
class Agent extends Equatable {
  const Agent({
    required this.id,
    required this.name,
    required this.model,
    required this.prompt,
    required this.role,
    required this.ordinal,
  });

  final String id;

  /// Normalised to `UPPER_SNAKE` on the way in, so turn headers line up in a
  /// monospace column and two agents cannot differ by whitespace alone.
  final String name;

  /// Free text. GRIOT does not keep a whitelist of models; the gateway will
  /// say soon enough if the id is wrong, and a whitelist would go stale.
  final String model;

  final String prompt;
  final AgentRole role;

  /// Turn order within the roster. Synthesizers are sorted last regardless.
  final int ordinal;

  bool get isSynthesizer => role == AgentRole.synthesizer;

  /// What the roster shelf shows under the name — enough to recognise the
  /// agent, not enough to need scrolling.
  String get promptPreview {
    final flat = prompt.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (flat.length <= 68) return flat;
    return '${flat.substring(0, 65)}...';
  }

  Agent copyWith({
    String? name,
    String? model,
    String? prompt,
    AgentRole? role,
    int? ordinal,
  }) =>
      Agent(
        id: id,
        name: name ?? this.name,
        model: model ?? this.model,
        prompt: prompt ?? this.prompt,
        role: role ?? this.role,
        ordinal: ordinal ?? this.ordinal,
      );

  /// `engineer alpha` and `Engineer-Alpha` are the same agent. Normalising on
  /// the way in means the duplicate check has one thing to compare.
  static String normaliseName(String raw) {
    final cleaned = raw
        .trim()
        .toUpperCase()
        .replaceAll(RegExp(r'[^A-Z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    return cleaned.isEmpty ? 'AGENT' : cleaned;
  }

  @override
  List<Object?> get props => [id, name, model, prompt, role, ordinal];
}
