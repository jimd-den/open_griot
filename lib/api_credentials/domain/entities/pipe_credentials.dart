import 'package:equatable/equatable.dart';

/// Everything the app needs in order to be allowed to speak to OpenRouter.
///
/// # Why the key and the model travel together
///
/// A key without a chosen model cannot run anything, and a model without a
/// key is a preference the app cannot act on. Treating them as one object
/// means there is exactly one question to ask — "are we configured?" — rather
/// than two half-answers to reconcile at every call site.
class PipeCredentials extends Equatable {
  const PipeCredentials({required this.apiKey, required this.modelId});

  /// The secret from openrouter.ai. It never leaves this device except in the
  /// header of a request to OpenRouter itself.
  final String apiKey;

  /// Which model the pipe runs through, in OpenRouter's own naming, such as
  /// `google/gemini-2.0-flash-001`. Stored as free text rather than a fixed
  /// list, because OpenRouter's catalogue changes far faster than this app
  /// will be updated.
  final String modelId;

  /// The one question the rest of the app asks. Anything else — is the key
  /// well-formed, will the model accept it — can only truly be answered by
  /// OpenRouter, so the app does not pretend to know in advance.
  bool get isUsable => apiKey.isNotEmpty && modelId.isNotEmpty;

  /// What the pipe stage prints on screen: `@gemini`, `@claude`. Showing the
  /// vendor rather than the full model id keeps the conduit rack readable at
  /// nine points of type.
  String get handle {
    if (modelId.isEmpty) return '@none';
    final vendor = modelId.split('/').first;
    return '@$vendor';
  }

  static const PipeCredentials empty =
      PipeCredentials(apiKey: '', modelId: 'google/gemini-2.0-flash-001');

  PipeCredentials copyWith({String? apiKey, String? modelId}) =>
      PipeCredentials(
        apiKey: apiKey ?? this.apiKey,
        modelId: modelId ?? this.modelId,
      );

  @override
  List<Object?> get props => [apiKey, modelId];
}
