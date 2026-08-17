import 'package:flutter_test/flutter_test.dart';
import 'package:open_griot/api_credentials/domain/entities/pipe_credentials.dart';
import 'package:open_griot/foundation/failure.dart';
import 'package:open_griot/foundation/result.dart';
import 'package:open_griot/living_wiki/domain/entities/wiki_entity.dart';
import 'package:open_griot/living_wiki/domain/entities/wiki_entry.dart';
import 'package:open_griot/living_wiki/domain/repositories/entity_oracle.dart';
import 'package:open_griot/living_wiki/domain/repositories/living_wiki_repository.dart';
import 'package:open_griot/living_wiki/domain/usecases/attach_context_pin.dart';
import 'package:open_griot/living_wiki/domain/usecases/detach_context_pin.dart';
import 'package:open_griot/living_wiki/domain/usecases/resolve_entity.dart';

/// Holds entries and entities in memory, exactly the shape
/// [LivingWikiRepositoryImpl] gives them, without touching storage.
class _FakeWikiRepository implements LivingWikiRepository {
  final Map<String, WikiEntity> entities = {};
  WikiEntry? saved;

  @override
  Future<Result<List<WikiEntry>>> loadEntries() async => const Ok([]);

  @override
  Future<Result<WikiEntry>> createEntry({
    required String query,
    required String body,
    required WikiEntryKind kind,
    required List<String> pins,
    String? chainId,
  }) async =>
      throw UnimplementedError();

  @override
  Future<Result<WikiEntry>> saveEntry(WikiEntry entry) async {
    saved = entry;
    return Ok(entry);
  }

  @override
  Future<Result<WikiEntity?>> findEntity(String label) async =>
      Ok(entities[_key(label)]);

  @override
  Future<Result<WikiEntity>> saveEntity(WikiEntity entity) async {
    entities[entity.key] = entity;
    return Ok(entity);
  }

  String _key(String label) =>
      label.trim().toUpperCase().replaceAll(RegExp(r'[\s_]+'), ' ');
}

/// Records whether it was called at all, so a memory hit can be proven to
/// have skipped it entirely.
class _CountingOracle implements EntityOracle {
  int calls = 0;
  Result<WikiEntity> reply = Ok(
    const WikiEntity(
      id: 'wke-1',
      label: 'NEURAL_CORE',
      category: 'OBJECT',
      summary: 'Stores voice signatures from every crew member.',
      crossRefs: ['SECTOR_04'],
    ),
  );

  @override
  Future<Result<WikiEntity>> generate({
    required String label,
    required String context,
    required PipeCredentials credentials,
  }) async {
    calls++;
    return reply;
  }
}

WikiEntry _entry({List<String> pins = const []}) => WikiEntry(
      id: 'ent-1',
      number: '0001',
      title: 'DECK 04 CONDUIT',
      query: 'what is the neural core',
      body: 'The [[NEURAL_CORE]] hums.',
      kind: WikiEntryKind.thinktank,
      pins: pins,
      createdAt: DateTime(2026, 8, 17),
    );

const _usable = PipeCredentials(apiKey: 'sk-or-v1-test', modelId: 'test/model');

void main() {
  group('ResolveEntity', () {
    late _FakeWikiRepository repository;
    late _CountingOracle oracle;
    late ResolveEntity resolveEntity;

    setUp(() {
      repository = _FakeWikiRepository();
      oracle = _CountingOracle();
      resolveEntity = ResolveEntity(repository, oracle);
    });

    test('a memory hit never calls the oracle', () async {
      const existing = WikiEntity(
        id: 'wke-existing',
        label: 'NEURAL_CORE',
        category: 'OBJECT',
        summary: 'Already known.',
        crossRefs: [],
      );
      repository.entities['NEURAL CORE'] = existing;

      final result = await resolveEntity(
        ResolveEntityInput(label: 'neural_core', context: '', credentials: _usable),
      );

      expect(result, isA<Ok<WikiEntity>>());
      expect((result as Ok<WikiEntity>).value.summary, 'Already known.');
      expect(oracle.calls, 0);
    });

    test('a miss generates, saves, and returns the new dossier', () async {
      final result = await resolveEntity(
        ResolveEntityInput(label: 'NEURAL_CORE', context: 'the deck hummed', credentials: _usable),
      );

      expect(result, isA<Ok<WikiEntity>>());
      expect(oracle.calls, 1);
      expect(repository.entities.containsKey('NEURAL CORE'), isTrue);
    });

    test('resolving twice only ever generates once', () async {
      await resolveEntity(
        ResolveEntityInput(label: 'NEURAL_CORE', context: '', credentials: _usable),
      );
      await resolveEntity(
        ResolveEntityInput(label: 'neural core', context: '', credentials: _usable),
      );

      expect(oracle.calls, 1);
    });

    test('no key means no generation attempt', () async {
      final result = await resolveEntity(
        ResolveEntityInput(
          label: 'NEURAL_CORE',
          context: '',
          credentials: PipeCredentials.empty,
        ),
      );

      expect(result, isA<Err<WikiEntity>>());
      expect((result as Err<WikiEntity>).failure, isA<CredentialFailure>());
      expect(oracle.calls, 0);
    });

    test('an empty label is refused before anything is looked up', () async {
      final result = await resolveEntity(
        ResolveEntityInput(label: '   ', context: '', credentials: _usable),
      );
      expect(result, isA<Err<WikiEntity>>());
      expect(oracle.calls, 0);
    });
  });

  group('context pins', () {
    test('attaching a pin adds it, normalised', () async {
      final repository = _FakeWikiRepository();
      final attach = AttachContextPin(repository);

      final result = await attach(
        AttachContextPinInput(entry: _entry(), label: 'sector_4_radar'),
      );

      expect((result as Ok<WikiEntry>).value.pins, ['SECTOR_4_RADAR']);
    });

    test('attaching the same pin twice does not duplicate it', () async {
      final repository = _FakeWikiRepository();
      final attach = AttachContextPin(repository);
      final withOne = _entry(pins: const ['SECTOR_4_RADAR']);

      final result = await attach(
        AttachContextPinInput(entry: withOne, label: 'SECTOR_4_RADAR'),
      );

      expect((result as Ok<WikiEntry>).value.pins, ['SECTOR_4_RADAR']);
      // Nothing changed, so nothing needed to be written.
      expect(repository.saved, isNull);
    });

    test('detaching removes exactly the named pin', () async {
      final repository = _FakeWikiRepository();
      final detach = DetachContextPin(repository);
      final withTwo = _entry(pins: const ['SECTOR_4_RADAR', 'MAYA_CREW_LOG']);

      final result = await detach(
        DetachContextPinInput(entry: withTwo, label: 'SECTOR_4_RADAR'),
      );

      expect((result as Ok<WikiEntry>).value.pins, ['MAYA_CREW_LOG']);
    });
  });
}
