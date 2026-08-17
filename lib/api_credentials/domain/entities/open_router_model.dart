import 'package:equatable/equatable.dart';

/// One entry from OpenRouter's public catalogue.
///
/// A thin read of what OpenRouter actually publishes — this app does not
/// maintain its own list of models, the same reason [PipeCredentials.modelId]
/// stays free text: OpenRouter's catalogue changes far faster than a build of
/// this app would.
class OpenRouterModel extends Equatable {
  const OpenRouterModel({
    required this.id,
    required this.name,
    required this.createdAt,
    required this.isFree,
  });

  /// OpenRouter's own id, e.g. `google/gemini-2.0-flash-001`.
  final String id;

  final String name;

  /// When this model was published on OpenRouter — what "most recent" sorts
  /// by.
  final DateTime createdAt;

  /// True when OpenRouter prices both prompt and completion tokens at zero.
  final bool isFree;

  @override
  List<Object?> get props => [id, name, createdAt, isFree];
}
