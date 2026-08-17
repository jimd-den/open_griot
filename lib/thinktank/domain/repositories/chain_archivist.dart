import '../entities/debate_chain.dart';

/// Told about every chain that has stopped moving, however it stopped.
///
/// The thinktank publishes this port and the living wiki implements it. That
/// direction matters: "every query becomes a wiki page" is a promise the wiki
/// makes about the thinktank, not a dependency the thinktank should carry. The
/// executor knows only that something, somewhere, wants to hear about a
/// settled chain.
abstract interface class ChainArchivist {
  Future<void> onChainSettled(DebateChain chain);
}
