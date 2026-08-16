import '../../../api_credentials/domain/entities/pipe_credentials.dart';
import '../../../foundation/result.dart';
import '../entities/extracted_atom.dart';

/// The promise that some intelligence, somewhere, can turn text into atoms.
///
/// # Why OpenRouter is not mentioned here
///
/// This file describes the capability the app depends on. The vendor is an
/// implementation detail living two folders away, which is what makes it
/// possible to run the app's whole pipeline against a canned fake in a test —
/// no network, no key, no cost — and against a different provider tomorrow.
abstract interface class LlmPipingRepository {
  Future<Result<List<ExtractedAtom>>> extractAtoms({
    required String sourceText,
    required PipeCredentials credentials,
  });
}
