import 'package:flutter_test/flutter_test.dart';
import 'package:open_griot/living_wiki/data/datasources/living_wiki_local_data_source.dart';
import 'package:open_griot/living_wiki/data/repositories/living_wiki_repository_impl.dart';
import 'package:open_griot/foundation/result.dart';
import 'package:open_griot/living_wiki/domain/entities/wiki_entry.dart';
import 'package:open_griot/living_wiki/domain/services/wiki_chain_archivist.dart';
import 'package:open_griot/thinktank/domain/entities/debate_chain.dart';
import 'package:open_griot/thinktank/domain/entities/debate_turn.dart';
import 'package:shared_preferences/shared_preferences.dart';

DebateTurn _turn({
  required int index,
  required String agent,
  String? replyTo,
  TurnStatus status = TurnStatus.complete,
  String content = 'a considered position',
}) =>
    DebateTurn(
      id: 'trn-$index',
      chainId: 'chn-1',
      index: index,
      agentName: agent,
      model: 'openai/gpt-4o',
      replyTo: replyTo,
      content: content,
      status: status,
    );

void main() {
  late LivingWikiRepositoryImpl repository;
  late WikiChainArchivist archivist;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    repository = LivingWikiRepositoryImpl(SharedPrefsLivingWikiDataSource(prefs));
    archivist = WikiChainArchivist(repository);
  });

  test('a settled chain mints a numbered wiki entry', () async {
    final chain = DebateChain(
      id: 'chn-1',
      query: 'What caused the thermal spike in Sector 4?',
      pins: const ['SECTOR_4_RADAR'],
      turns: [
        _turn(index: 0, agent: 'ENGINEER_ALPHA'),
        _turn(index: 1, agent: 'HISTORIAN_BETA', replyTo: 'ENGINEER_ALPHA'),
      ],
      status: ChainStatus.complete,
      kind: ChainKind.thinktank,
      startedAt: DateTime(2026, 8, 17),
    );

    await archivist.onChainSettled(chain);

    final entries = (await repository.loadEntries() as Ok<List<WikiEntry>>).value;
    expect(entries, hasLength(1));

    final entry = entries.first;
    expect(entry.number, '0001');
    expect(entry.query, chain.query);
    expect(entry.pins, ['SECTOR_4_RADAR']);
    expect(entry.kind, WikiEntryKind.thinktank);
    expect(entry.chainId, 'chn-1');
    expect(entry.edited, isFalse);
    expect(entry.body, contains('ENGINEER_ALPHA'));
    expect(entry.body, contains('HISTORIAN_BETA'));
  });

  test('entry numbers are sequential across separate chains', () async {
    for (final id in ['chn-1', 'chn-2', 'chn-3']) {
      await archivist.onChainSettled(
        DebateChain(
          id: id,
          query: 'query for $id',
          pins: const [],
          turns: [_turn(index: 0, agent: 'MAINFRAME')],
          status: ChainStatus.complete,
          kind: ChainKind.soloMainframe,
          startedAt: DateTime(2026, 8, 17),
        ),
      );
    }

    final entries = (await repository.loadEntries() as Ok<List<WikiEntry>>).value;
    final numbers = entries.map((entry) => entry.number).toSet();
    expect(numbers, {'0001', '0002', '0003'});
  });

  test('a chain killed before any turn completed writes no page', () async {
    final chain = DebateChain(
      id: 'chn-cancelled',
      query: 'abandoned mid-thought',
      pins: const [],
      turns: [_turn(index: 0, agent: 'ENGINEER_ALPHA', status: TurnStatus.cancelled)],
      status: ChainStatus.cancelled,
      kind: ChainKind.thinktank,
      startedAt: DateTime(2026, 8, 17),
    );

    await archivist.onChainSettled(chain);

    final entries = (await repository.loadEntries() as Ok<List<WikiEntry>>).value;
    expect(entries, isEmpty);
  });

  test('a killed chain with one good turn still writes that much', () async {
    final chain = DebateChain(
      id: 'chn-partial',
      query: 'killed after one reply',
      pins: const [],
      turns: [
        _turn(index: 0, agent: 'ENGINEER_ALPHA', content: 'the first word'),
        _turn(index: 1, agent: 'HISTORIAN_BETA', status: TurnStatus.cancelled, content: ''),
      ],
      status: ChainStatus.cancelled,
      kind: ChainKind.thinktank,
      startedAt: DateTime(2026, 8, 17),
    );

    await archivist.onChainSettled(chain);

    final entries = (await repository.loadEntries() as Ok<List<WikiEntry>>).value;
    expect(entries, hasLength(1));
    expect(entries.first.body, contains('the first word'));
    expect(entries.first.body, isNot(contains('HISTORIAN_BETA')));
  });

  test('the title is derived from the query, never invented', () async {
    await archivist.onChainSettled(
      DebateChain(
        id: 'chn-1',
        query: 'What personal voice does Maya dread hearing in the static?',
        pins: const [],
        turns: [_turn(index: 0, agent: 'MAINFRAME')],
        status: ChainStatus.complete,
        kind: ChainKind.soloMainframe,
        startedAt: DateTime(2026, 8, 17),
      ),
    );

    final entries = (await repository.loadEntries() as Ok<List<WikiEntry>>).value;
    expect(
      entries.first.title,
      WikiEntry.titleFromQuery(
        'What personal voice does Maya dread hearing in the static?',
      ),
    );
  });
}
