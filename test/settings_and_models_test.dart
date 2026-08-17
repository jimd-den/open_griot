import 'package:flutter_test/flutter_test.dart';
import 'package:open_griot/api_credentials/data/datasources/model_catalog_remote_data_source.dart';
import 'package:open_griot/api_credentials/data/repositories/model_catalog_repository_impl.dart';
import 'package:open_griot/api_credentials/domain/entities/open_router_model.dart';
import 'package:open_griot/api_credentials/domain/entities/pipe_credentials.dart';
import 'package:open_griot/api_credentials/domain/repositories/credentials_repository.dart';
import 'package:open_griot/api_credentials/domain/repositories/model_catalog_repository.dart';
import 'package:open_griot/api_credentials/domain/usecases/list_available_models.dart';
import 'package:open_griot/api_credentials/domain/usecases/read_credentials.dart';
import 'package:open_griot/api_credentials/domain/usecases/save_credentials.dart';
import 'package:open_griot/api_credentials/presentation/credentials_cubit.dart';
import 'package:open_griot/foundation/failure.dart';
import 'package:open_griot/foundation/persona_prompt.dart';
import 'package:open_griot/foundation/result.dart';
import 'package:open_griot/foundation/use_case.dart';

/// Holds one [PipeCredentials] in memory, exactly the shape
/// [CredentialsRepositoryImpl] gives it, without touching storage.
class _FakeCredentialsRepository implements CredentialsRepository {
  PipeCredentials stored = PipeCredentials.empty;

  @override
  Future<Result<PipeCredentials>> load() async => Ok(stored);

  @override
  Future<Result<PipeCredentials>> save(PipeCredentials credentials) async {
    stored = credentials;
    return Ok(credentials);
  }
}

class _EmptyModelCatalog implements ModelCatalogRepository {
  @override
  Future<Result<List<OpenRouterModel>>> listModels() async =>
      const Ok(<OpenRouterModel>[]);
}

class _ScriptedDataSource implements ModelCatalogRemoteDataSource {
  _ScriptedDataSource(this.rows);

  final List<Map<String, dynamic>> rows;

  @override
  Future<List<Map<String, dynamic>>> listModels() async => rows;
}

Map<String, dynamic> _row({
  required String id,
  required String name,
  required int createdSeconds,
  String promptPrice = '0.0000001',
  String completionPrice = '0.0000002',
}) =>
    {
      'id': id,
      'name': name,
      'created': createdSeconds,
      'pricing': {'prompt': promptPrice, 'completion': completionPrice},
    };

void main() {
  group('Failure.isTransient', () {
    test('network and timeout are worth retrying as-is', () {
      expect(const NetworkFailure('x').isTransient, isTrue);
      expect(const TimeoutFailure('x').isTransient, isTrue);
    });

    test('credential, storage and parse failures are not', () {
      expect(const CredentialFailure('x').isTransient, isFalse);
      expect(const StorageFailure('x').isTransient, isFalse);
      expect(const ParseFailure('x').isTransient, isFalse);
    });
  });

  group('personaBlock', () {
    test('an empty persona adds nothing at all', () {
      expect(personaBlock(''), '');
      expect(personaBlock('   '), '');
    });

    test('a set persona is trimmed and separated by a blank line', () {
      expect(personaBlock('  Be terse.  '), 'Be terse.\n\n');
    });
  });

  group('ModelCatalogRepositoryImpl', () {
    late ModelCatalogRepository repository;

    test('free and paid are told apart by price, and by the :free suffix', () async {
      repository = ModelCatalogRepositoryImpl(
        _ScriptedDataSource([
          _row(id: 'a/paid-model', name: 'Paid', createdSeconds: 1000, promptPrice: '0.000001', completionPrice: '0.000002'),
          _row(id: 'b/zero-priced', name: 'Zero priced', createdSeconds: 1000, promptPrice: '0', completionPrice: '0'),
          _row(id: 'c/model:free', name: 'Suffixed free', createdSeconds: 1000, promptPrice: '0.000001', completionPrice: '0.000002'),
        ]),
      );

      final result = await repository.listModels();
      final models = (result as Ok<List<OpenRouterModel>>).value;

      final byId = {for (final model in models) model.id: model};
      expect(byId['a/paid-model']!.isFree, isFalse);
      expect(byId['b/zero-priced']!.isFree, isTrue);
      expect(byId['c/model:free']!.isFree, isTrue);
    });

    test('a row with no id is skipped rather than shown blank', () async {
      repository = ModelCatalogRepositoryImpl(
        _ScriptedDataSource([
          {'name': 'nameless'},
          _row(id: 'a/real', name: 'Real', createdSeconds: 1000),
        ]),
      );

      final result = await repository.listModels();
      final models = (result as Ok<List<OpenRouterModel>>).value;
      expect(models, hasLength(1));
      expect(models.single.id, 'a/real');
    });

    test('a catalogue with nothing usable is reported, not silently empty', () async {
      repository = ModelCatalogRepositoryImpl(_ScriptedDataSource([]));
      final result = await repository.listModels();
      expect(result, isA<Err<List<OpenRouterModel>>>());
    });
  });

  group('ListAvailableModels', () {
    test('sorts newest first, regardless of the order the catalogue returned', () async {
      final repository = ModelCatalogRepositoryImpl(
        _ScriptedDataSource([
          _row(id: 'a/oldest', name: 'Oldest', createdSeconds: 1000),
          _row(id: 'b/newest', name: 'Newest', createdSeconds: 3000),
          _row(id: 'c/middle', name: 'Middle', createdSeconds: 2000),
        ]),
      );
      final usecase = ListAvailableModels(repository);

      final result = await usecase(const NoInput());
      final models = (result as Ok<List<OpenRouterModel>>).value;

      expect(models.map((m) => m.id).toList(), ['b/newest', 'c/middle', 'a/oldest']);
    });
  });

  group('CredentialsCubit', () {
    late _FakeCredentialsRepository repository;
    late CredentialsCubit cubit;

    setUp(() {
      repository = _FakeCredentialsRepository();
      cubit = CredentialsCubit(
        readCredentials: ReadCredentials(repository),
        saveCredentials: SaveCredentials(repository),
        listAvailableModels: ListAvailableModels(_EmptyModelCatalog()),
      );
    });

    test('saving only the api key does not blank out an existing system prompt', () async {
      await cubit.load();
      await cubit.save(apiKey: 'k1', modelId: 'm1', systemPrompt: 'Be terse.');
      expect(cubit.state.credentials.systemPrompt, 'Be terse.');

      // The API key panel only ever passes apiKey and modelId — never
      // systemPrompt — and must not be able to erase it by omission.
      await cubit.save(apiKey: 'k2', modelId: 'm1');

      expect(cubit.state.credentials.apiKey, 'k2');
      expect(cubit.state.credentials.systemPrompt, 'Be terse.');
    });

    test('saving only the system prompt does not touch the key or model', () async {
      await cubit.load();
      await cubit.save(apiKey: 'k1', modelId: 'm1');

      await cubit.save(systemPrompt: 'Skeptical of easy answers.');

      expect(cubit.state.credentials.apiKey, 'k1');
      expect(cubit.state.credentials.modelId, 'm1');
      expect(cubit.state.credentials.systemPrompt, 'Skeptical of easy answers.');
    });

    test('a failure persists through an unrelated emission until dismissed', () async {
      // Regression test for the bug an app-wide shared cubit introduced: a
      // status left over from a previous action must not resurface, or
      // silently vanish, just because something unrelated changed state.
      final failing = CredentialsCubit(
        readCredentials: ReadCredentials(_FailingRepository()),
        saveCredentials: SaveCredentials(_FailingRepository()),
        listAvailableModels: ListAvailableModels(_EmptyModelCatalog()),
      );

      await failing.load();
      expect(failing.state.failure, isNotNull);

      await failing.loadModels();
      expect(failing.state.failure, isNotNull, reason: 'an unrelated emission must not clear it');

      failing.dismissError();
      expect(failing.state.failure, isNull);
    });

    test('the two failure channels are independent in both directions', () async {
      final catalog = _SwitchableModelCatalog();
      final cubit = CredentialsCubit(
        readCredentials: ReadCredentials(_FailingRepository()),
        saveCredentials: SaveCredentials(_FailingRepository()),
        listAvailableModels: ListAvailableModels(catalog),
      );

      catalog.shouldFail = true;
      await cubit.load(); // credentials failure
      await cubit.loadModels(); // models failure, independently

      expect(cubit.state.failure, isNotNull);
      expect(cubit.state.modelsFailure, isNotNull);

      // Retrying the catalogue on its own clears only its own failure.
      catalog.shouldFail = false;
      await cubit.loadModels();

      expect(cubit.state.modelsFailure, isNull, reason: 'its own retry succeeded');
      expect(cubit.state.failure, isNotNull, reason: 'credentials were never retried');
    });
  });
}

class _SwitchableModelCatalog implements ModelCatalogRepository {
  bool shouldFail = false;

  @override
  Future<Result<List<OpenRouterModel>>> listModels() async => shouldFail
      ? const Err(NetworkFailure('stderr: no uplink'))
      : const Ok(<OpenRouterModel>[]);
}

class _FailingRepository implements CredentialsRepository {
  @override
  Future<Result<PipeCredentials>> load() async =>
      const Err(StorageFailure('could not read'));

  @override
  Future<Result<PipeCredentials>> save(PipeCredentials credentials) async =>
      const Err(StorageFailure('could not write'));
}
