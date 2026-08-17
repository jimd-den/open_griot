import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../app/griot_routes.dart';
import '../../terminal_ui/griot_scheme.dart';
import '../../terminal_ui/griot_theme.dart';
import '../../terminal_ui/griot_type.dart';
import '../../terminal_ui/widgets/error_banner.dart';
import '../../terminal_ui/widgets/tty_section_label.dart';
import '../../terminal_ui/widgets/tty_status_bar.dart';
import '../../terminal_ui/widgets/tty_tab_bar.dart';
import 'living_wiki_bloc.dart';
import 'widgets/entity_inspector_sheet.dart';
import 'widgets/entry_history_list.dart';
import 'widgets/pin_shelf.dart';
import 'widgets/query_dock.dart';
import 'widgets/wiki_body.dart';

/// The chat *is* the wiki: every query auto-persists here, every entry is
/// re-openable and editable, and every `[[ENTITY]]` is one tap from its own
/// page.
class LivingWikiPage extends StatelessWidget {
  const LivingWikiPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: BlocBuilder<LivingWikiBloc, LivingWikiState>(
          builder: (context, state) {
            final bloc = context.read<LivingWikiBloc>();

            // The inspector is a modal sheet driven entirely by state, so a
            // tapped link and its eventual dossier stay in sync even if the
            // generation takes a moment.
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (state.inspectorStatus != InspectorStatus.closed &&
                  ModalRoute.of(context)?.isCurrent == true) {
                _presentInspector(context, bloc, state);
              }
            });

            return Column(
              children: [
                TtyStatusBar(
                  location: 'LIVING_WIKI',
                  stateLabel: 'ENTRIES',
                  stateValue: '${state.entries.length}',
                  live: state.askBusy,
                ),
                TtyTabBar(
                  labels: const ['01: CURRENT WIKI PAGE', '02: QUERY HISTORY'],
                  selectedIndex: state.tab.index,
                  onSelected: (index) =>
                      bloc.add(TabSelected(LivingWikiTab.values[index])),
                ),
                if (state.failure != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      GriotTheme.gutter,
                      GriotTheme.gapTight,
                      GriotTheme.gutter,
                      0,
                    ),
                    child: ErrorBanner(
                      failure: state.failure!,
                      onDismiss: () => bloc.add(const FailureDismissed()),
                    ),
                  ),
                Expanded(
                  child: state.tab == LivingWikiTab.article
                      ? _ArticleView(state: state, bloc: bloc)
                      : EntryHistoryList(
                          entries: state.entries,
                          selectedId: state.selected?.id,
                          onSelected: (entry) => bloc.add(EntrySelected(entry)),
                        ),
                ),
                QueryDock(
                  busy: state.askBusy,
                  onAskMainframe: (query) => bloc.add(MainframeAsked(query)),
                  onQueryThinktank: () => GriotRoutes.openThinktank(context),
                  onLinkEntity: () => _promptAttach(context, bloc),
                  onKill: () => bloc.add(const MainframeKillRequested()),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  void _presentInspector(
    BuildContext context,
    LivingWikiBloc bloc,
    LivingWikiState state,
  ) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: context.scheme.surface,
      isScrollControlled: true,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: context.scheme.rule),
        borderRadius: BorderRadius.zero,
      ),
      builder: (_) => BlocBuilder<LivingWikiBloc, LivingWikiState>(
        bloc: bloc,
        builder: (context, current) => EntityInspectorSheet(
          label: current.inspectedLabel ?? '',
          entity: current.inspectedEntity,
          onPin: () {
            final label = current.inspectedLabel;
            if (label != null) bloc.add(PinAttachRequested(label));
          },
          onCrossRefTapped: (ref) => bloc.add(EntityTapped(ref)),
        ),
      ),
    ).whenComplete(() => bloc.add(const InspectorClosed()));
  }

  Future<void> _promptAttach(BuildContext context, LivingWikiBloc bloc) async {
    final scheme = context.scheme;
    final controller = TextEditingController();
    final label = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: scheme.surface,
        shape: RoundedRectangleBorder(
          side: BorderSide(color: scheme.rule),
          borderRadius: BorderRadius.zero,
        ),
        title: Text('LINK ENTITY', style: GriotType.sectionLabel(dialogContext)),
        content: TextField(
          controller: controller,
          autofocus: true,
          style: GriotType.command(dialogContext),
          decoration: const InputDecoration(hintText: 'ENTITY_NAME'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(controller.text.trim()),
            child: const Text('ATTACH'),
          ),
        ],
      ),
    );
    if (label != null && label.isNotEmpty) bloc.add(PinAttachRequested(label));
  }
}

class _ArticleView extends StatefulWidget {
  const _ArticleView({required this.state, required this.bloc});

  final LivingWikiState state;
  final LivingWikiBloc bloc;

  @override
  State<_ArticleView> createState() => _ArticleViewState();
}

class _ArticleViewState extends State<_ArticleView> {
  late final TextEditingController _controller;

  /// Reading and editing are separate modes rather than one field, because a
  /// plain text editor cannot also render `[[LINK]]` spans as tappable —
  /// Flutter has no widget that is both at once. Viewing shows [WikiBody]'s
  /// live links; editing swaps to a plain field and commits on the way out.
  bool _editing = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.state.draftBody);
  }

  @override
  void didUpdateWidget(_ArticleView oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Only overwrite the editor when the underlying selection changed —
    // never mid-type, or every keystroke would fight the cursor.
    if (oldWidget.state.selected?.id != widget.state.selected?.id) {
      _controller.text = widget.state.draftBody;
      _editing = false;
    }
  }

  void _stopEditing() {
    setState(() => _editing = false);
    widget.bloc.add(const BodySaved());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final entry = widget.state.selected;
    final scheme = context.scheme;

    if (entry == null) {
      return Center(
        child: Text(
          'No wiki page yet. Ask the mainframe something below.',
          style: GriotType.command(context).copyWith(color: scheme.inkFaint),
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(GriotTheme.gutter),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('WIKI ENTRY // #${entry.number}', style: GriotType.entryMeta(context)),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  border: Border.all(color: entry.edited ? scheme.highlight : scheme.inkFaint),
                ),
                child: Text(
                  entry.statusBadge,
                  style: GriotType.entryMeta(context).copyWith(
                    color: entry.edited ? scheme.highlight : scheme.inkFaint,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            entry.title,
            style: GriotType.display(context).copyWith(fontSize: 24, color: scheme.highlight),
          ),
          const SizedBox(height: GriotTheme.gap),
          PinShelf(
            pins: entry.pins,
            onAttach: (label) => widget.bloc.add(PinAttachRequested(label)),
            onDetach: (label) => widget.bloc.add(PinDetachRequested(label)),
          ),
          const SizedBox(height: GriotTheme.gap),
          TtySectionLabel(
            label: 'ARTICLE',
            actionLabel: _editing ? 'DONE' : 'EDIT',
            actionColor: scheme.highlight,
            onAction: () {
              if (_editing) {
                _stopEditing();
              } else {
                setState(() => _editing = true);
              }
            },
          ),
          const SizedBox(height: GriotTheme.gapTight),
          if (_editing)
            TextField(
              controller: _controller,
              autofocus: true,
              maxLines: null,
              style: GriotType.buffer(context),
              decoration: const InputDecoration(
                isDense: true,
                border: InputBorder.none,
                hintText: 'Write this article...',
              ),
              onChanged: (text) => widget.bloc.add(BodyEdited(text)),
              onTapOutside: (_) => _stopEditing(),
            )
          else
            WikiBody(
              body: widget.state.draftBody,
              onLinkTapped: (label) => widget.bloc.add(EntityTapped(label)),
            ),
        ],
      ),
    );
  }
}
