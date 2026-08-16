import '../../../api_credentials/domain/entities/pipe_credentials.dart';
import '../../../foundation/failure.dart';
import '../../../foundation/result.dart';
import '../../../foundation/use_case.dart';
import '../entities/extracted_atom.dart';
import '../repositories/llm_piping_repository.dart';

class RunExtractionPipelineInput {
  const RunExtractionPipelineInput({
    required this.sourceText,
    required this.credentials,
  });

  final String sourceText;
  final PipeCredentials credentials;
}

/// Send the buffer through the model and come back with atoms.
///
/// # Why the refusals live here and not in the screen
///
/// Two things make a run pointless before it starts: no key, and no text.
/// Both are caught here, in front of the network, because the rule "a run
/// needs a key and some text" is a fact about the product — not about
/// buttons. Put it in the button and it has to be repeated for every other
/// way a run might one day be triggered.
///
/// Catching them here also means the user gets a straight answer instantly,
/// instead of waiting for a server to say the same thing less clearly.
final class RunExtractionPipeline
    implements UseCase<List<ExtractedAtom>, RunExtractionPipelineInput> {
  const RunExtractionPipeline(this._repository);

  final LlmPipingRepository _repository;

  /// Below this, there is not enough material for extraction to mean
  /// anything, and the model will invent atoms to fill the silence.
  static const int _minimumSourceLength = 12;

  @override
  Future<Result<List<ExtractedAtom>>> call(
    RunExtractionPipelineInput input,
  ) async {
    if (!input.credentials.isUsable) {
      return const Err(
        CredentialFailure('No API key set. Open the key panel first.'),
      );
    }

    final source = input.sourceText.trim();

    if (source.length < _minimumSourceLength) {
      return const Err(
        ParseFailure('Buffer is too short to extract anything from.'),
      );
    }

    return _repository.extractAtoms(
      sourceText: source,
      credentials: input.credentials,
    );
  }
}
