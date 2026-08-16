import 'package:flutter_test/flutter_test.dart';
import 'package:open_griot/api_credentials/domain/entities/pipe_credentials.dart';
import 'package:open_griot/foundation/failure.dart';
import 'package:open_griot/foundation/result.dart';
import 'package:open_griot/llm_piping/domain/entities/extracted_atom.dart';
import 'package:open_griot/llm_piping/domain/repositories/llm_piping_repository.dart';
import 'package:open_griot/llm_piping/domain/usecases/run_extraction_pipeline.dart';

/// A stand-in for OpenRouter that costs nothing and never fails.
///
/// # This is the payoff of the whole architecture
///
/// The rules about when a pipeline may run are tested here without a network,
/// a key, or a penny spent — because the use case was written against a
/// promise rather than against a vendor. Swapping in this fake is a
/// three-line class.
class _FakeRepository implements LlmPipingRepository {
  bool wasCalled = false;

  @override
  Future<Result<List<ExtractedAtom>>> extractAtoms({
    required String sourceText,
    required PipeCredentials credentials,
  }) async {
    wasCalled = true;
    return const Ok([ExtractedAtom(label: 'A Concept', tag: 'test')]);
  }
}

void main() {
  const goodCredentials = PipeCredentials(
    apiKey: 'sk-or-test',
    modelId: 'google/gemini-2.0-flash-001',
  );

  late _FakeRepository repository;
  late RunExtractionPipeline runPipeline;

  setUp(() {
    repository = _FakeRepository();
    runPipeline = RunExtractionPipeline(repository);
  });

  test('refuses to spend a request when there is no key', () async {
    final result = await runPipeline(
      const RunExtractionPipelineInput(
        sourceText: 'A buffer with plenty of material in it.',
        credentials: PipeCredentials.empty,
      ),
    );

    expect(result, isA<Err<List<ExtractedAtom>>>());
    expect((result as Err).failure, isA<CredentialFailure>());
    expect(repository.wasCalled, isFalse);
  });

  test('refuses to spend a request on a near-empty buffer', () async {
    final result = await runPipeline(
      const RunExtractionPipelineInput(
        sourceText: 'hi',
        credentials: goodCredentials,
      ),
    );

    expect((result as Err).failure, isA<ParseFailure>());
    expect(repository.wasCalled, isFalse);
  });

  test('runs when there is both a key and something to read', () async {
    final result = await runPipeline(
      const RunExtractionPipelineInput(
        sourceText: 'The pipe operator connects text streams to models.',
        credentials: goodCredentials,
      ),
    );

    expect(result, isA<Ok<List<ExtractedAtom>>>());
    expect((result as Ok).value, hasLength(1));
    expect(repository.wasCalled, isTrue);
  });
}
