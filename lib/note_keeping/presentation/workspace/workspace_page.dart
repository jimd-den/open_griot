import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/griot_routes.dart';
import '../../../terminal_ui/griot_scheme.dart';
import '../../../terminal_ui/griot_theme.dart';
import '../../../terminal_ui/griot_type.dart';
import '../../../terminal_ui/widgets/tty_button.dart';
import '../../../terminal_ui/widgets/tty_confirm.dart';
import '../../../terminal_ui/widgets/tty_prompt.dart';
import '../../../terminal_ui/widgets/tty_rule.dart';
import '../../../terminal_ui/widgets/tty_section_label.dart';
import '../../../terminal_ui/widgets/tty_status_bar.dart';
import '../../domain/entities/folder.dart';
import '../../domain/entities/note.dart';
import 'widgets/buffer_row.dart';
import 'widgets/folder_row.dart';
import 'widgets/workspace_masthead.dart';
import 'workspace_bloc.dart';

/// One level of the workspace — home, or any folder inside it.
///
/// # Why there is no separate screen for buffers
///
/// There used to be: folders lived here and buffers lived on a second screen
/// reached by tapping one. That split is what made a buffer at home
/// unrepresentable — the only route to the buffer screen went through a
/// folder — and it meant two pages slowly growing the same features.
///
/// One screen showing both, recursing into itself, has neither problem. Home
/// is not a special case of this page; it is this page with an empty trail.
class WorkspacePage extends StatelessWidget {
  const WorkspacePage({super.key});

  @override
  Widget build(BuildContext context) {
    final bloc = context.watch<WorkspaceBloc>();
    final state = bloc.state;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            TtyStatusBar(
              location: bloc.isAtHome ? 'OS_1980' : bloc.path,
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
                padding:
                    const EdgeInsets.symmetric(horizontal: GriotTheme.gutter),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: GriotTheme.gapWide),
                    if (bloc.isAtHome)
                      const WorkspaceMasthead()
                    else
                      _PathMasthead(path: bloc.path),
                    const SizedBox(height: GriotTheme.gapWide),
                    TtySectionLabel(
                      label: 'INDEX',
                      actionLabel: bloc.isAtHome ? 'API KEY' : '.. UP',
                      actionColor:
                          bloc.isAtHome ? null : context.scheme.inkDim,
                      onAction: bloc.isAtHome
                          ? () => GriotRoutes.openCredentials(context)
                          : () => Navigator.of(context).pop(),
                    ),
                    const SizedBox(height: GriotTheme.gapTight),
                    const TtyRule(),
                    Expanded(child: _IndexBody(state: state)),
                    _Footer(state: state),
                    const SizedBox(height: GriotTheme.gapTight),
                    const _NewRow(),
                    const SizedBox(height: GriotTheme.gap),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The two ways to add something to the level being shown.
///
/// A single `+` button used to be enough because there was only one thing a
/// level could contain. Now that a level holds both, the choice is made before
/// the prompt rather than inside it.
class _NewRow extends StatelessWidget {
  const _NewRow();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: TtyButton(
            label: '+ NEW DIR',
            accent: context.scheme.inkDim,
            onPressed: () => _promptForFolder(context),
          ),
        ),
        const SizedBox(width: GriotTheme.gapTight),
        Expanded(
          child: TtyButton(
            label: '+ NEW BUF',
            onPressed: () => _promptForBuffer(context),
          ),
        ),
      ],
    );
  }

  Future<void> _promptForFolder(BuildContext context) async {
    final bloc = context.read<WorkspaceBloc>();
    final name = await showTtyPrompt(
      context,
      title: bloc.isAtHome ? 'NEW FOLDER AT /' : 'NEW FOLDER IN ${bloc.path}',
      hint: 'voxel_core',
      confirmLabel: 'CREATE FOLDER',
    );
    if (name == null) return;
    bloc.add(WorkspaceFolderCreated(name));
  }

  Future<void> _promptForBuffer(BuildContext context) async {
    final bloc = context.read<WorkspaceBloc>();
    final title = await showTtyPrompt(
      context,
      title: bloc.isAtHome ? 'NEW BUFFER AT /' : 'NEW BUFFER IN ${bloc.path}',
      hint: 'griot pedagogy',
      confirmLabel: 'CREATE BUFFER',
    );
    if (title == null) return;
    bloc.add(WorkspaceBufferCreated(title));
  }
}

class _PathMasthead extends StatelessWidget {
  const _PathMasthead({required this.path});

  final String path;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '02 / DIRECTORY',
          style: GriotType.sectionLabel(context)
              .copyWith(color: context.scheme.danger),
        ),
        const SizedBox(height: 12),
        Text(
          path,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: GriotType.display(context).copyWith(fontSize: 26),
        ),
      ],
    );
  }
}

class _IndexBody extends StatelessWidget {
  const _IndexBody({required this.state});

  final WorkspaceState state;

  @override
  Widget build(BuildContext context) {
    if (state.status == WorkspaceStatus.loading && state.isEmpty) {
      return const SizedBox.shrink();
    }
    if (state.status == WorkspaceStatus.failure && state.isEmpty) {
      return _Notice(
        text: state.failure?.message ?? 'Something went wrong.',
        color: context.scheme.danger,
      );
    }
    if (state.isEmpty) {
      return _Notice(
        text: 'NOTHING HERE.\nMAKE A DIR OR A BUFFER.',
        color: context.scheme.inkFaint,
      );
    }

    // Folders first, then buffers — directories are the navigational half of
    // the list, and burying them under a long buffer index would make going
    // deeper harder than staying put.
    return ListView.builder(
      padding: EdgeInsets.zero,
      itemCount: state.folders.length + state.notes.length,
      itemBuilder: (context, index) {
        if (index < state.folders.length) {
          final folder = state.folders[index];
          return FolderRow(
            folder: folder,
            onOpen: () => GriotRoutes.openFolder(context, folder: folder),
            onDelete: () => _confirmFolderDelete(context, folder),
          );
        }
        final note = state.notes[index - state.folders.length];
        return BufferRow(
          note: note,
          onOpen: () => GriotRoutes.openBuffer(context, note: note),
          onDelete: () => _confirmBufferDelete(context, note),
        );
      },
    );
  }

  Future<void> _confirmFolderDelete(BuildContext context, Folder folder) async {
    final bloc = context.read<WorkspaceBloc>();

    // Counted before asking, so the dialog can say what is actually at stake
    // rather than a generic warning about subfolders that may not exist.
    final inspected = await bloc.inspectFolder(folder.id);
    if (!context.mounted) return;

    final detail = inspected.isEmpty
        ? 'DELETES /${folder.name}/, WHICH IS EMPTY.'
        : 'DELETES /${folder.name}/ AND EVERYTHING IN IT: '
            '${inspected.description}.';

    final confirmed = await showTtyConfirm(
      context,
      title: 'DELETE FOLDER',
      detail: detail,
      confirmLabel: 'DELETE ALL',
    );
    if (!confirmed) return;

    bloc.add(WorkspaceFolderDeleted(folder.id));
  }

  Future<void> _confirmBufferDelete(BuildContext context, Note note) async {
    final bloc = context.read<WorkspaceBloc>();

    final confirmed = await showTtyConfirm(
      context,
      title: 'DELETE BUFFER',
      detail: 'DELETES "${note.title}" (${note.body.length} BYTES) '
          'AND ANY STORY BUILT ON IT.',
    );
    if (!confirmed) return;

    bloc.add(WorkspaceBufferDeleted(note.id));
  }
}

class _Notice extends StatelessWidget {
  const _Notice({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Center(
        child: Text(
          text,
          textAlign: TextAlign.center,
          style:
              GriotType.sectionLabel(context).copyWith(color: color, height: 2),
        ),
      );
}

class _Footer extends StatelessWidget {
  const _Footer({required this.state});

  final WorkspaceState state;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('INDEX: ${state.indexLabel}', style: GriotType.sectionLabel(context)),
        const SizedBox(height: 4),
        Text(
          state.failure?.message.toUpperCase() ?? 'AWAITING PIPELINE',
          style: GriotType.sectionLabel(context).copyWith(
            color: state.failure == null
                ? context.scheme.inkDim
                : context.scheme.danger,
          ),
        ),
      ],
    );
  }
}
