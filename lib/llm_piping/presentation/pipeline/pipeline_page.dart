import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/griot_routes.dart';
import '../../../terminal_ui/griot_scheme.dart';
import '../../../terminal_ui/griot_theme.dart';
import '../../../terminal_ui/griot_type.dart';
import '../../../terminal_ui/widgets/tty_button.dart';
import '../../../terminal_ui/widgets/tty_field.dart';
import '../../../terminal_ui/widgets/tty_panel.dart';
import '../../../terminal_ui/widgets/tty_section_label.dart';
import '../../../terminal_ui/widgets/tty_status_bar.dart';
import '../../../terminal_ui/widgets/tty_tab_bar.dart';
import 'pipeline_bloc.dart';
import 'widgets/atom_list.dart';
import '../../../note_keeping/domain/entities/note.dart';
import 'widgets/conduit_rack.dart';
import 'widgets/link_bar.dart';
import 'widgets/stdout_monitor.dart';

/// The workbench: write a buffer, pipe it through a model, read the atoms.
///
/// # Why this screen owns a text controller
///
/// Every other piece of information in this app lives in a bloc. A text field
/// is the exception, because it holds something the bloc genuinely should not
/// know about: the cursor. Storing the caret position in application state
/// and pushing it back into the field on every keystroke is the classic way
/// to make an editor jump around under someone's thumb.
///
/// So the field owns the caret, the bloc owns the text, and they are
/// synchronised in one direction only — from the field outward.
class PipelinePage extends StatefulWidget {
  const PipelinePage({super.key});

  @override
  State<PipelinePage> createState() => _PipelinePageState();
}

class _PipelinePageState extends State<PipelinePage> {
  late final TextEditingController _source;

  @override
  void initState() {
    super.initState();
    // Seeded once, from whatever was on disk when the bloc was built. From
    // this moment the field is the authority on its own contents.
    _source = TextEditingController(
      text: context.read<PipelineBloc>().state.sourceText,
    );
  }

  @override
  void dispose() {
    _source.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: BlocConsumer<PipelineBloc, PipelineState>(
          // The only moment text is allowed to flow back into the field. The
          // counter — rather than the text itself — is what is watched, so a
          // buffer that happens to match what was typed cannot trigger a
          // spurious cursor jump.
          listenWhen: (previous, current) =>
              previous.importCount != current.importCount,
          listener: (context, state) {
            _source.text = state.sourceText;
          },
          builder: (context, state) {
            final piping = state.status == PipelineStatus.piping;

            return Column(
              children: [
                TtyStatusBar(
                  location: 'SCHEME_REPL',
                  stateLabel: 'EVAL',
                  stateValue: switch (state.status) {
                    PipelineStatus.piping => 'LIVE',
                    PipelineStatus.failure => 'FAULT',
                    PipelineStatus.complete => 'DONE',
                    PipelineStatus.idle => 'IDLE',
                  },
                  live: piping,
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(
                      GriotTheme.gutter,
                      GriotTheme.gap,
                      GriotTheme.gutter,
                      GriotTheme.gapWide,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const _BackRow(),
                        const SizedBox(height: GriotTheme.gap),
                        TtyTabBar(
                          labels: const [
                            '01:SOURCE',
                            '02:API PIPE',
                            '03:SCHEME',
                          ],
                          selectedIndex: state.stageIndex,
                          // The third stage is drawn but refuses the tap. It
                          // is on screen so the shape of the finished machine
                          // is visible from the first day.
                          enabledFlags: const [true, true, false],
                          onSelected: (index) => context
                              .read<PipelineBloc>()
                              .add(PipelineStageSelected(index)),
                        ),
                        const SizedBox(height: GriotTheme.gapWide),

                        if (state.stageIndex == 0) ...[
                          _SourceStage(
                            controller: _source,
                            title: state.note.title,
                            failure: state.failure?.message.toUpperCase(),
                          ),
                          if (state.links.isNotEmpty) ...[
                            const SizedBox(height: GriotTheme.gapWide),
                            LinkBar(
                              links: state.links,
                              onFollow: (targetId) =>
                                  _follow(context, targetId),
                              onCreate: (label) => _create(context, label),
                            ),
                          ],
                          const SizedBox(height: GriotTheme.gapWide),
                          _StoryForgeRow(note: state.note),
                        ] else
                          _PipeStage(state: state),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// A single dim line back to the buffer listing.
///
/// # Why it sits above the stage selector
///
/// Leaving is not one of the stages, so it does not belong among them. Given
/// its own line above, it reads as an exit from the whole workbench — the
/// same way `cd ..` is not a step in whatever you were doing.
/// Opens the buffer this link points at, in place of the current one.
///
/// Replaces rather than stacks: following a chain of five links and then
/// tapping back five times to leave is worse than landing where you came from.
Future<void> _follow(BuildContext context, String targetId) async {
  final bloc = context.read<PipelineBloc>();
  final resolved = await bloc.followLink(targetId);
  if (resolved == null || !context.mounted) return;

  await Navigator.of(context).pushReplacement(
    MaterialPageRoute<void>(
      builder: (_) => GriotRoutes.bufferEditor(resolved),
    ),
  );
}

/// A link that resolves to nothing is an intention. Following it makes the
/// buffer it named, in the same folder as the one linking to it.
Future<void> _create(BuildContext context, String label) async {
  final bloc = context.read<PipelineBloc>();
  final created = await bloc.createLinkedBuffer(label);
  if (created == null || !context.mounted) return;

  await Navigator.of(context).pushReplacement(
    MaterialPageRoute<void>(
      builder: (_) => GriotRoutes.bufferEditor(created),
    ),
  );
}

/// The way into the story forge.
class _StoryForgeRow extends StatelessWidget {
  const _StoryForgeRow({required this.note});

  final Note note;

  @override
  Widget build(BuildContext context) => TtyButton(
        label: 'OPEN AS STORY →',
        accent: context.scheme.danger,
        onPressed: () => GriotRoutes.openStoryForge(context, note: note),
      );
}

class _BackRow extends StatelessWidget {
  const _BackRow();

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: () => Navigator.of(context).pop(),
        behavior: HitTestBehavior.opaque,
        child: Text('‹ BACK', style: GriotType.sectionLabel(context)),
      );
}

/// Stage one: the raw text.
class _SourceStage extends StatelessWidget {
  const _SourceStage({
    required this.controller,
    required this.title,
    required this.failure,
  });

  final TextEditingController controller;
  final String title;

  /// Shown beneath the buffer when an import was refused. It lives here
  /// rather than in a popup because the user's next move is to pick a
  /// different file, and a dialog would only stand in the way of that.
  final String? failure;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TtySectionLabel(
          label: 'NOTE SOURCE BUFFER',
          actionLabel: 'IMPORT ARTIFACT',
          onAction: () => context
              .read<PipelineBloc>()
              .add(const PipelineArtifactRequested()),
        ),
        const SizedBox(height: GriotTheme.gapTight),
        Text(
          title.toUpperCase(),
          style: GriotType.entry(context).copyWith(color: context.scheme.inkDim),
        ),
        const SizedBox(height: GriotTheme.gapTight),

        // Tall enough to feel like a place to think, short enough that the
        // stage selector above it never scrolls out of reach.
        TtyPanel(
          height: 340,
          child: TtyField(
            controller: controller,
            expands: true,
            hint: '# start writing, or paste something long',
            onChanged: (text) =>
                context.read<PipelineBloc>().add(PipelineSourceEdited(text)),
          ),
        ),
        const SizedBox(height: GriotTheme.gapTight),
        Text(
          failure ?? 'AUTOSAVES A MOMENT AFTER YOU STOP TYPING',
          style: GriotType.sectionLabel(context).copyWith(
            color: failure == null
                ? context.scheme.inkFaint
                : context.scheme.danger,
          ),
        ),
      ],
    );
  }
}

/// Stage two: the conduit, the run command, the results and the log.
class _PipeStage extends StatelessWidget {
  const _PipeStage({required this.state});

  final PipelineState state;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<PipelineBloc>();
    final piping = state.status == PipelineStatus.piping;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TtySectionLabel(
          label: 'CONDUIT RACK',
          actionLabel: 'SWAP API',
          onAction: () async {
            await GriotRoutes.openCredentials(context);
            // The key panel may have changed the model or the key, so the
            // pipe re-reads them the instant the user comes back.
            bloc.add(const PipelineOpened());
          },
        ),
        const SizedBox(height: GriotTheme.gap),
        ConduitRack(spec: state.spec),
        const SizedBox(height: GriotTheme.gapWide),

        TtyButton(
          label: piping ? '· PIPING ·' : '› 01. RUN API PIPELINE',
          enabled: state.canRun,
          onPressed: () => bloc.add(const PipelineRunRequested()),
        ),

        if (!state.credentials.isUsable) ...[
          const SizedBox(height: GriotTheme.gapTight),
          Text(
            'NO API KEY. TAP [SWAP API] TO ADD ONE.',
            style: GriotType.sectionLabel(context).copyWith(color: context.scheme.danger),
          ),
        ],

        const SizedBox(height: GriotTheme.gapWide),
        const TtySectionLabel(label: 'EXTRACTED NOTE ELEMENTS [AST]'),
        const SizedBox(height: GriotTheme.gap),
        AtomList(atoms: state.atoms),

        const SizedBox(height: GriotTheme.gapWide),
        const TtySectionLabel(label: 'SYSTEM STDOUT MONITOR'),
        const SizedBox(height: GriotTheme.gapTight),
        StdoutMonitor(lines: state.stdout),
      ],
    );
  }
}
