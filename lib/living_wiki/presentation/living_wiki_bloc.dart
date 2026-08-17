import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../api_credentials/domain/entities/pipe_credentials.dart';
import '../../api_credentials/domain/usecases/read_credentials.dart';
import '../../foundation/failure.dart';
import '../../foundation/result.dart';
import '../../foundation/use_case.dart';
import '../../thinktank/domain/entities/agent.dart';
import '../../thinktank/domain/entities/debate_chain.dart';
import '../../thinktank/domain/usecases/run_debate_chain.dart';
import '../domain/entities/wiki_entity.dart';
import '../domain/entities/wiki_entry.dart';
import '../domain/usecases/attach_context_pin.dart';
import '../domain/usecases/detach_context_pin.dart';
import '../domain/usecases/list_wiki_entries.dart';
import '../domain/usecases/resolve_entity.dart';
import '../domain/usecases/save_entry_body.dart';

sealed class LivingWikiEvent extends Equatable {
  const LivingWikiEvent();

  @override
  List<Object?> get props => const [];
}

final class LivingWikiOpened extends LivingWikiEvent {
  const LivingWikiOpened();
}

final class TabSelected extends LivingWikiEvent {
  const TabSelected(this.tab);

  final LivingWikiTab tab;

  @override
  List<Object?> get props => [tab];
}

final class EntrySelected extends LivingWikiEvent {
  const EntrySelected(this.entry);

  final WikiEntry entry;

  @override
  List<Object?> get props => [entry];
}

final class BodyEdited extends LivingWikiEvent {
  const BodyEdited(this.text);

  final String text;

  @override
  List<Object?> get props => [text];
}

final class BodySaved extends LivingWikiEvent {
  const BodySaved();
}

final class PinAttachRequested extends LivingWikiEvent {
  const PinAttachRequested(this.label);

  final String label;

  @override
  List<Object?> get props => [label];
}

final class PinDetachRequested extends LivingWikiEvent {
  const PinDetachRequested(this.label);

  final String label;

  @override
  List<Object?> get props => [label];
}

/// A `[[LINK]]` was tapped — resolved, or generated on first tap.
final class EntityTapped extends LivingWikiEvent {
  const EntityTapped(this.label);

  final String label;

  @override
  List<Object?> get props => [label];
}

final class InspectorClosed extends LivingWikiEvent {
  const InspectorClosed();
}

final class MainframeAsked extends LivingWikiEvent {
  const MainframeAsked(this.query);

  final String query;

  @override
  List<Object?> get props => [query];
}

final class MainframeKillRequested extends LivingWikiEvent {
  const MainframeKillRequested();
}

/// Clears the error banner without touching anything it was reporting on —
/// dismissing "no key yet" does not pretend a key appeared.
final class FailureDismissed extends LivingWikiEvent {
  const FailureDismissed();
}

enum LivingWikiTab { article, history }

enum LivingWikiStatus { initial, loading, ready, failure }

enum InspectorStatus { closed, resolving, open }

class LivingWikiState extends Equatable {
  const LivingWikiState({
    this.status = LivingWikiStatus.initial,
    this.tab = LivingWikiTab.article,
    this.entries = const [],
    this.selected,
    this.draftBody = '',
    this.askBusy = false,
    this.activeChain,
    this.inspectorStatus = InspectorStatus.closed,
    this.inspectedLabel,
    this.inspectedEntity,
    this.failure,
  });

  final LivingWikiStatus status;
  final LivingWikiTab tab;
  final List<WikiEntry> entries;
  final WikiEntry? selected;

  /// What is in the editor right now, saved or not.
  final String draftBody;

  final bool askBusy;
  final DebateChain? activeChain;

  final InspectorStatus inspectorStatus;
  final String? inspectedLabel;
  final WikiEntity? inspectedEntity;

  final Failure? failure;

  bool get isDirty => selected != null && draftBody != selected!.body;

  LivingWikiState copyWith({
    LivingWikiStatus? status,
    LivingWikiTab? tab,
    List<WikiEntry>? entries,
    WikiEntry? selected,
    String? draftBody,
    bool? askBusy,
    DebateChain? activeChain,
    InspectorStatus? inspectorStatus,
    String? inspectedLabel,
    WikiEntity? inspectedEntity,
    Failure? failure,
    // A persistent banner needs a way to survive every unrelated state
    // change without every call site having to remember to carry it
    // forward — so it does, by default, and only this flag clears it.
    bool clearFailure = false,
  }) =>
      LivingWikiState(
        status: status ?? this.status,
        tab: tab ?? this.tab,
        entries: entries ?? this.entries,
        selected: selected ?? this.selected,
        draftBody: draftBody ?? this.draftBody,
        askBusy: askBusy ?? this.askBusy,
        activeChain: activeChain ?? this.activeChain,
        inspectorStatus: inspectorStatus ?? this.inspectorStatus,
        inspectedLabel: inspectedLabel,
        inspectedEntity: inspectedEntity,
        failure: clearFailure ? null : (failure ?? this.failure),
      );

  @override
  List<Object?> get props => [
        status,
        tab,
        entries,
        selected,
        draftBody,
        askBusy,
        activeChain,
        inspectorStatus,
        inspectedLabel,
        inspectedEntity,
        failure,
      ];
}

/// Drives the living wiki.
///
/// # Why there is no save button
///
/// Every query auto-persists the instant its chain settles — that happens in
/// [WikiChainArchivist], not here. The only thing this bloc ever explicitly
/// "saves" is a body a person edited by hand, which is the one kind of change
/// nothing else would know to write down.
class LivingWikiBloc extends Bloc<LivingWikiEvent, LivingWikiState> {
  LivingWikiBloc({
    required this.listWikiEntries,
    required this.saveEntryBody,
    required this.resolveEntity,
    required this.attachContextPin,
    required this.detachContextPin,
    required this.runDebateChain,
    required this.readCredentials,
  }) : super(const LivingWikiState()) {
    on<LivingWikiOpened>(_onOpened);
    on<TabSelected>(_onTabSelected);
    on<EntrySelected>(_onEntrySelected);
    on<BodyEdited>(_onBodyEdited);
    on<BodySaved>(_onBodySaved);
    on<PinAttachRequested>(_onPinAttachRequested);
    on<PinDetachRequested>(_onPinDetachRequested);
    on<EntityTapped>(_onEntityTapped);
    on<InspectorClosed>(_onInspectorClosed);
    on<MainframeAsked>(_onMainframeAsked);
    on<MainframeKillRequested>(_onMainframeKillRequested);
    on<FailureDismissed>(_onFailureDismissed);
  }

  final ListWikiEntries listWikiEntries;
  final SaveEntryBody saveEntryBody;
  final ResolveEntity resolveEntity;
  final AttachContextPin attachContextPin;
  final DetachContextPin detachContextPin;
  final RunDebateChain runDebateChain;
  final ReadCredentials readCredentials;

  ChainRun? _activeRun;

  Future<void> _onOpened(
    LivingWikiOpened event,
    Emitter<LivingWikiState> emit,
  ) async {
    emit(state.copyWith(status: LivingWikiStatus.loading));
    final result = await listWikiEntries(const NoInput());

    switch (result) {
      case Err(:final failure):
        emit(_fail(failure));
      case Ok(:final value):
        // Land on the newest article, if there was no selection yet — the
        // most recent question is the one worth reading first.
        final selected = state.selected ?? value.firstOrNull;
        emit(state.copyWith(
          status: LivingWikiStatus.ready,
          entries: value,
          selected: selected,
          draftBody: selected?.body ?? state.draftBody,
        ));
    }
  }

  void _onTabSelected(TabSelected event, Emitter<LivingWikiState> emit) {
    emit(state.copyWith(tab: event.tab));
  }

  Future<void> _onEntrySelected(
    EntrySelected event,
    Emitter<LivingWikiState> emit,
  ) async {
    await _commitDraft(emit);
    emit(state.copyWith(
      selected: event.entry,
      draftBody: event.entry.body,
      tab: LivingWikiTab.article,
    ));
  }

  void _onBodyEdited(BodyEdited event, Emitter<LivingWikiState> emit) {
    emit(state.copyWith(draftBody: event.text));
  }

  Future<void> _onBodySaved(
    BodySaved event,
    Emitter<LivingWikiState> emit,
  ) async {
    final saved = await _commitDraft(emit);
    if (saved case Err(:final failure)) emit(_fail(failure));
  }

  Future<void> _onPinAttachRequested(
    PinAttachRequested event,
    Emitter<LivingWikiState> emit,
  ) async {
    final entry = state.selected;
    if (entry == null) return;

    final result = await attachContextPin(
      AttachContextPinInput(entry: entry, label: event.label),
    );
    _applyEntrySave(result, emit);
  }

  Future<void> _onPinDetachRequested(
    PinDetachRequested event,
    Emitter<LivingWikiState> emit,
  ) async {
    final entry = state.selected;
    if (entry == null) return;

    final result = await detachContextPin(
      DetachContextPinInput(entry: entry, label: event.label),
    );
    _applyEntrySave(result, emit);
  }

  Future<void> _onEntityTapped(
    EntityTapped event,
    Emitter<LivingWikiState> emit,
  ) async {
    emit(state.copyWith(
      inspectorStatus: InspectorStatus.resolving,
      inspectedLabel: event.label,
      inspectedEntity: null,
    ));

    final credentials = await readCredentials(const NoInput());
    if (credentials case Err(:final failure)) {
      return emit(_fail(failure).copyWith(inspectorStatus: InspectorStatus.closed));
    }

    final result = await resolveEntity(
      ResolveEntityInput(
        label: event.label,
        context: state.selected?.body ?? '',
        credentials: (credentials as Ok<PipeCredentials>).value,
      ),
    );

    switch (result) {
      case Err(:final failure):
        emit(_fail(failure).copyWith(inspectorStatus: InspectorStatus.closed));
      case Ok(:final value):
        emit(state.copyWith(
          inspectorStatus: InspectorStatus.open,
          inspectedEntity: value,
        ));
    }
  }

  void _onInspectorClosed(InspectorClosed event, Emitter<LivingWikiState> emit) {
    emit(state.copyWith(
      inspectorStatus: InspectorStatus.closed,
      inspectedLabel: null,
      inspectedEntity: null,
    ));
  }

  Future<void> _onMainframeAsked(
    MainframeAsked event,
    Emitter<LivingWikiState> emit,
  ) async {
    final query = event.query.trim();
    if (query.isEmpty) return emit(_fail(const ParseFailure('stderr: empty query')));

    final credentials = await readCredentials(const NoInput());
    if (credentials case Err(:final failure)) return emit(_fail(failure));
    final creds = (credentials as Ok<PipeCredentials>).value;
    if (!creds.isUsable) {
      return emit(_fail(const CredentialFailure('No key yet. Set one in the key panel.')));
    }

    final mainframe = Agent(
      id: 'mainframe',
      name: 'MAINFRAME',
      model: creds.modelId,
      prompt: 'You are the mainframe: a single analytical voice. Analyze '
          "the query and any pinned context. Never draft or continue the "
          "user's prose.",
      role: AgentRole.panelist,
      ordinal: 0,
    );

    final started = runDebateChain.start(
      DebateChainInput(
        query: query,
        roster: [mainframe],
        credentials: creds,
        pins: state.selected?.pins ?? const [],
        kind: ChainKind.soloMainframe,
      ),
    );

    switch (started) {
      case Err(:final failure):
        emit(_fail(failure));
      case Ok(:final value):
        _activeRun = value;
        emit(state.copyWith(askBusy: true));
        await emit.forEach<DebateChain>(
          value.updates,
          onData: (chain) => state.copyWith(activeChain: chain, askBusy: chain.isRunning),
        );
        // The chain has settled, and the archivist has already minted a page
        // for it — reload so it appears at the top of the history.
        add(const LivingWikiOpened());
    }
  }

  void _onMainframeKillRequested(
    MainframeKillRequested event,
    Emitter<LivingWikiState> emit,
  ) {
    _activeRun?.kill();
  }

  void _onFailureDismissed(
    FailureDismissed event,
    Emitter<LivingWikiState> emit,
  ) {
    emit(state.copyWith(clearFailure: true));
  }

  void _applyEntrySave(Result<WikiEntry> result, Emitter<LivingWikiState> emit) {
    switch (result) {
      case Err(:final failure):
        emit(_fail(failure));
      case Ok(:final value):
        emit(state.copyWith(
          selected: value,
          draftBody: value.body,
          entries: [
            for (final entry in state.entries)
              if (entry.id == value.id) value else entry,
          ],
        ));
    }
  }

  Future<Result<WikiEntry>?> _commitDraft([Emitter<LivingWikiState>? emit]) async {
    final entry = state.selected;
    if (entry == null) return null;
    if (entry.body == state.draftBody) return null;

    final saved = await saveEntryBody(
      SaveEntryBodyInput(entry: entry, body: state.draftBody),
    );

    if (saved case Ok(:final value) when emit != null) {
      emit(state.copyWith(
        selected: value,
        entries: [
          for (final row in state.entries)
            if (row.id == value.id) value else row,
        ],
      ));
    }
    return saved;
  }

  /// Flushes an unsaved edit as the screen is dismissed.
  Future<void> flush() => _commitDraft().then((_) {});

  LivingWikiState _fail(Failure failure) =>
      state.copyWith(status: LivingWikiStatus.ready, failure: failure);
}
