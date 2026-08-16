import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/griot_routes.dart';
import '../../../terminal_ui/griot_palette.dart';
import '../../../terminal_ui/griot_theme.dart';
import '../../../terminal_ui/griot_type.dart';
import '../../../terminal_ui/widgets/tty_add_button.dart';
import '../../../terminal_ui/widgets/tty_prompt.dart';
import '../../../terminal_ui/widgets/tty_rule.dart';
import '../../../terminal_ui/widgets/tty_section_label.dart';
import '../../../terminal_ui/widgets/tty_status_bar.dart';
import 'widgets/folder_row.dart';
import 'widgets/workspace_masthead.dart';
import 'workspace_bloc.dart';

/// The root screen: the directory index of the whole notebook.
///
/// # Why this file contains almost no thinking
///
/// It reads the current state, chooses which arrangement of widgets matches
/// it, and reports taps back as events. Every decision about *what is true* —
/// which folders exist, whether one could be created — was made before the
/// state arrived here.
///
/// A screen written this way can be looked at and understood without knowing
/// anything about storage, and can be re-skinned entirely without endangering
/// a single rule of the product.
class WorkspacePage extends StatelessWidget {
  const WorkspacePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: BlocBuilder<WorkspaceBloc, WorkspaceState>(
          builder: (context, state) {
            return Column(
              children: [
                TtyStatusBar(
                  location: 'OS_1980',
                  stateLabel: 'BUFFER',
                  stateValue: switch (state.status) {
                    WorkspaceStatus.loading => 'READING',
                    WorkspaceStatus.failure => 'FAULT',
                    _ => 'READY',
                  },
                  live: state.status == WorkspaceStatus.loading,
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: GriotTheme.gutter,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: GriotTheme.gapWide),
                        const WorkspaceMasthead(),
                        const SizedBox(height: GriotTheme.gapWide),
                        TtySectionLabel(
                          label: 'INDEX',
                          actionLabel: 'API KEY',
                          onAction: () => GriotRoutes.openCredentials(context),
                        ),
                        const SizedBox(height: GriotTheme.gapTight),
                        const TtyRule(),

                        // The list takes whatever vertical space is left, so
                        // the footer and the create button stay pinned to the
                        // bottom edge no matter how full the notebook is.
                        Expanded(child: _IndexBody(state: state)),

                        _Footer(state: state),
                        const SizedBox(height: GriotTheme.gap),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(right: 4, bottom: 4),
        child: TtyAddButton(
          onPressed: () => _promptForFolder(context),
        ),
      ),
    );
  }

  /// Asks for a name, then hands it to the bloc.
  ///
  /// The screen does not validate or reshape the answer — normalising a
  /// folder name is a product rule, and it lives in the use case where it can
  /// be tested and where every future caller inherits it for free.
  Future<void> _promptForFolder(BuildContext context) async {
    final bloc = context.read<WorkspaceBloc>();

    final name = await showTtyPrompt(
      context,
      title: 'NEW FOLDER',
      hint: 'voxel_core',
      confirmLabel: 'CREATE FOLDER',
    );

    if (name == null) return;
    bloc.add(WorkspaceFolderCreated(name));
  }
}

/// The middle of the screen, which is one of four different things.
class _IndexBody extends StatelessWidget {
  const _IndexBody({required this.state});

  final WorkspaceState state;

  @override
  Widget build(BuildContext context) {
    // Loading shows nothing rather than a spinner. The status bar has already
    // turned red and said READING; a second, spinning announcement of the
    // same fact would be noise.
    if (state.status == WorkspaceStatus.loading && state.folders.isEmpty) {
      return const SizedBox.shrink();
    }

    if (state.status == WorkspaceStatus.failure && state.folders.isEmpty) {
      return _Notice(
        text: state.failure?.message ?? 'Something went wrong.',
        color: GriotPalette.danger,
      );
    }

    if (state.folders.isEmpty) {
      return const _Notice(
        text: 'NO FOLDERS.\nPRESS + TO CREATE ONE.',
        color: GriotPalette.inkFaint,
      );
    }

    return ListView.builder(
      padding: EdgeInsets.zero,
      itemCount: state.folders.length,
      itemBuilder: (context, index) {
        final folder = state.folders[index];

        return FolderRow(
          folder: folder,
          onOpen: () => GriotRoutes.openFolder(context, folder: folder),
        );
      },
    );
  }
}

/// A centred line of type used for both "nothing here" and "it broke".
class _Notice extends StatelessWidget {
  const _Notice({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Center(
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: GriotType.sectionLabel.copyWith(color: color, height: 2),
        ),
      );
}

/// The two dim lines at the very bottom of the index.
class _Footer extends StatelessWidget {
  const _Footer({required this.state});

  final WorkspaceState state;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'INDEX: ${state.folderCountLabel} FOLDERS',
          style: GriotType.sectionLabel,
        ),
        const SizedBox(height: 4),
        Text(
          state.failure?.message.toUpperCase() ?? 'AWAITING PIPELINE',
          style: GriotType.sectionLabel.copyWith(
            color: state.failure == null
                ? GriotPalette.inkDim
                : GriotPalette.danger,
          ),
        ),
      ],
    );
  }
}
