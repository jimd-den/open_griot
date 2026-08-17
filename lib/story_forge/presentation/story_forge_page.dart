import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../terminal_ui/griot_scheme.dart';
import '../../terminal_ui/griot_theme.dart';
import '../../terminal_ui/griot_type.dart';
import '../../terminal_ui/widgets/tty_button.dart';
import '../../terminal_ui/widgets/tty_prompt.dart';
import '../../terminal_ui/widgets/tty_rule.dart';
import '../../terminal_ui/widgets/tty_section_label.dart';
import '../../terminal_ui/widgets/tty_status_bar.dart';
import '../../terminal_ui/widgets/tty_tab_bar.dart';
import '../domain/entities/beat_stage.dart';
import 'story_forge_bloc.dart';
import 'widgets/artifact_shelf.dart';
import 'widgets/beat_rack.dart';
import 'widgets/interrogator_panel.dart';
import 'widgets/manuscript_buffer.dart';
import 'widgets/scheme_rules_sheet.dart';

/// The story forge: chapters, beats, references, manuscript, interrogator.
class StoryForgePage extends StatefulWidget {
  const StoryForgePage({super.key, required this.storyTitle});

  final String storyTitle;

  @override
  State<StoryForgePage> createState() => _StoryForgePageState();
}

class _StoryForgePageState extends State<StoryForgePage> {
  final TextEditingController _manuscript = TextEditingController();

  /// The beat whose text is currently in [_manuscript].
  ///
  /// Tracked so the controller is only rewritten when the beat actually
  /// changes — assigning `text` on every rebuild would move the caret to the
  /// end on every keystroke.
  String? _loadedBeatId;

  @override
  void dispose() {
    _manuscript.dispose();
    super.dispose();
  }

  void _syncController(StoryForgeState state) {
    final beat = state.beat;
    if (beat == null) {
      if (_loadedBeatId != null) {
        _loadedBeatId = null;
        _manuscript.clear();
      }
      return;
    }
    if (_loadedBeatId == beat.id) return;
    _loadedBeatId = beat.id;
    _manuscript.value = TextEditingValue(
      text: state.draft,
      selection: TextSelection.collapsed(offset: state.draft.length),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.scheme;

    return BlocConsumer<StoryForgeBloc, StoryForgeState>(
      listener: (context, state) => _syncController(state),
      builder: (context, state) {
        final bloc = context.read<StoryForgeBloc>();

        return PopScope(
          // Leaving the screen is one of the three moments the draft is
          // committed. Doing it here rather than in dispose means the write
          // is awaited while the bloc is still alive.
          onPopInvokedWithResult: (didPop, _) {
            if (didPop) bloc.flush();
          },
          child: Scaffold(
            body: SafeArea(
              child: Column(
                children: [
                  TtyStatusBar(
                    location: 'STORY_CORE',
                    stateLabel: 'AI',
                    stateValue: 'NO-GHOSTWRITE RULE',
                    live: state.status == StoryForgeStatus.interrogating,
                  ),
                  if (state.chapters.isNotEmpty)
                    TtyTabBar(
                      labels: [
                        for (final chapter in state.chapters)
                          '${chapter.tabLabel}: '
                              '${chapter.title.toUpperCase()}',
                      ],
                      selectedIndex: state.chapterIndex,
                      onSelected: (index) =>
                          bloc.add(ChapterSelected(index)),
                    ),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: GriotTheme.gutter,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: GriotTheme.gapWide),
                          _Masthead(
                            storyTitle: widget.storyTitle,
                            state: state,
                          ),
                          const SizedBox(height: GriotTheme.gapWide),

                          TtySectionLabel(
                            label: 'STORY BEATS (1D CHRONOLOGY)',
                            actionLabel: '+ NEW BEAT',
                            onAction: () => _promptForBeat(context),
                          ),
                          const SizedBox(height: GriotTheme.gapTight),
                          BeatRack(
                            beats: state.beats,
                            selectedIndex: state.beatIndex,
                            onSelected: (index) => bloc.add(BeatSelected(index)),
                          ),
                          const SizedBox(height: GriotTheme.gapWide),

                          TtySectionLabel(
                            label: 'PINNED VISUAL ARTIFACTS',
                            actionLabel: '+ LINK PHOTO',
                            onAction: () =>
                                bloc.add(const ArtifactPinRequested()),
                          ),
                          const SizedBox(height: GriotTheme.gapTight),
                          ArtifactShelf(
                            artifacts: state.artifacts,
                            onAdd: () => bloc.add(const ArtifactPinRequested()),
                          ),
                          const SizedBox(height: GriotTheme.gapWide),

                          Text(
                            state.beat == null
                                ? 'NO BEAT SELECTED'
                                : 'BEAT ${state.beat!.cardNumber} // '
                                    '${state.beat!.title}',
                            style: GriotType.entry(context),
                          ),
                          const SizedBox(height: GriotTheme.gapTight),
                          const TtyRule(),
                          const SizedBox(height: GriotTheme.gapTight),
                          SizedBox(
                            height: 240,
                            child: ManuscriptBuffer(
                              controller: _manuscript,
                              enabled: state.beat != null,
                              onChanged: (text) =>
                                  bloc.add(ManuscriptEdited(text)),
                              onEditingDone: () =>
                                  bloc.add(const ManuscriptSaved()),
                            ),
                          ),
                          const SizedBox(height: GriotTheme.gapWide),

                          TtySectionLabel(
                            label: 'SOCRATIC INTERROGATOR (NO AUTO-WRITE)',
                            actionLabel: 'SCHEME RULES',
                            actionColor: scheme.danger,
                            onAction: () =>
                                showSchemeRules(context, bloc.breakBlock.policy),
                          ),
                          const SizedBox(height: GriotTheme.gapTight),
                          InterrogatorPanel(
                            provocations: state.provocations,
                            verdict: state.verdict,
                            refusedCount: state.refusedCount,
                            busy:
                                state.status == StoryForgeStatus.interrogating,
                          ),
                          const SizedBox(height: GriotTheme.gapWide),

                          _Footer(state: state),
                          const SizedBox(height: GriotTheme.gap),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      GriotTheme.gutter,
                      0,
                      GriotTheme.gutter,
                      GriotTheme.gap,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: TtyButton(
                            label: '⚡ BREAK BLOCK',
                            accent: scheme.danger,
                            enabled: state.beat != null && !state.isBusy,
                            onPressed: () =>
                                bloc.add(const BlockBreakRequested()),
                          ),
                        ),
                        const SizedBox(width: GriotTheme.gapTight),
                        Expanded(
                          child: TtyButton(
                            label: 'SCHEME DSL →',
                            accent: scheme.inkDim,
                            onPressed: () =>
                                showSchemeRules(context, bloc.breakBlock.policy),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _promptForBeat(BuildContext context) async {
    final bloc = context.read<StoryForgeBloc>();

    if (bloc.state.chapters.isEmpty) {
      final title = await showTtyPrompt(
        context,
        title: 'NEW CHAPTER',
        hint: 'awakening',
        confirmLabel: 'CREATE CHAPTER',
      );
      if (title == null) return;
      bloc.add(ChapterCreated(title));
      return;
    }

    final title = await showTtyPrompt(
      context,
      title: 'NEW BEAT',
      hint: 'boot sequence',
      confirmLabel: 'CREATE BEAT',
    );
    if (title == null) return;
    // Stage defaults to rising and is advanced from the beat card; asking for
    // it up front would put a taxonomy decision between the writer and the
    // blank page.
    bloc.add(BeatCreated(title: title, stage: BeatStage.rising));
  }
}

class _Masthead extends StatelessWidget {
  const _Masthead({required this.storyTitle, required this.state});

  final String storyTitle;
  final StoryForgeState state;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '03 / STORY_CORE',
                style: GriotType.sectionLabel(context)
                    .copyWith(color: context.scheme.danger),
              ),
              const SizedBox(height: 12),
              Text(
                storyTitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: GriotType.display(context).copyWith(fontSize: 26),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Text(
            state.chapterBadge,
            style: GriotType.sectionLabel(context),
          ),
        ),
      ],
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer({required this.state});

  final StoryForgeState state;

  @override
  Widget build(BuildContext context) {
    final beat = state.beat;
    final line = state.failure?.message.toUpperCase() ??
        (beat == null
            ? 'NO BEAT SELECTED'
            : '${beat.wordCount} WORDS · '
                '${state.artifacts.length} REFS · '
                '${state.provocations.length} PROVOCATIONS');

    return Text(
      line,
      style: GriotType.sectionLabel(context).copyWith(
        color: state.failure == null
            ? context.scheme.inkDim
            : context.scheme.danger,
      ),
    );
  }
}
