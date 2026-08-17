import '../../../thinktank/domain/entities/debate_chain.dart';
import '../../../thinktank/domain/entities/debate_turn.dart';
import '../../../thinktank/domain/repositories/chain_archivist.dart';
import '../entities/wiki_entry.dart';
import '../repositories/living_wiki_repository.dart';

/// The whole of "every query becomes a wiki page".
///
/// The thinktank publishes [ChainArchivist] without knowing anyone is
/// listening; this is the listener. It depends only on the thinktank's
/// *domain* — an entity and an interface — never on how a chain is run or
/// stored, which is what keeps the dependency one-directional: living_wiki
/// knows about the thinktank, the thinktank has never heard of the wiki.
class WikiChainArchivist implements ChainArchivist {
  const WikiChainArchivist(this._repository);

  final LivingWikiRepository _repository;

  @override
  Future<void> onChainSettled(DebateChain chain) async {
    // A chain with nothing to show is not worth a page. Killing a debate
    // before the first turn lands should feel free, not leave a stub article
    // behind that nobody asked for.
    if (chain.turns.every((turn) => turn.status != TurnStatus.complete)) {
      return;
    }

    await _repository.createEntry(
      query: chain.query,
      body: _transcript(chain),
      kind: switch (chain.kind) {
        ChainKind.soloMainframe => WikiEntryKind.soloMainframe,
        ChainKind.thinktank => WikiEntryKind.thinktank,
      },
      pins: chain.pins,
      chainId: chain.id,
    );
  }

  /// The article's starting body: what was actually said, quoted turn by
  /// turn. Nothing here is invented — a settled chain that was killed after
  /// two turns produces a two-turn article, not a summary pretending to be
  /// more complete than it is.
  String _transcript(DebateChain chain) {
    final buffer = StringBuffer();

    for (final turn in chain.turns) {
      if (turn.status != TurnStatus.complete) continue;
      if (buffer.isNotEmpty) buffer.writeln();
      buffer.writeln('${turn.agentName}:');
      buffer.writeln(turn.content.trim());
    }

    return buffer.toString().trim();
  }
}
