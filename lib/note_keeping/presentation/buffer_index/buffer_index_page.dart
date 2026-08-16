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
import '../../domain/entities/folder.dart';
import 'buffer_index_bloc.dart';
import 'widgets/buffer_row.dart';

/// The contents of one shelf.
///
/// # Why this screen is a near-copy of the home index
///
/// It is the same idea one level down: a masthead, a listing, a create
/// button. Keeping the layout identical means the user learns the pattern
/// once and it holds everywhere — which is exactly how moving through
/// directories in a terminal feels.
class BufferIndexPage extends StatelessWidget {
  const BufferIndexPage({super.key, required this.folder});

  final Folder folder;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: BlocBuilder<BufferIndexBloc, BufferIndexState>(
          builder: (context, state) {
            return Column(
              children: [
                TtyStatusBar(
                  location: folder.name,
                  stateLabel: 'BUFFER',
                  stateValue: switch (state.status) {
                    BufferIndexStatus.loading => 'READING',
                    BufferIndexStatus.failure => 'FAULT',
                    _ => 'READY',
                  },
                  live: state.status == BufferIndexStatus.loading,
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
                        _Masthead(folder: folder),
                        const SizedBox(height: GriotTheme.gapWide),
                        TtySectionLabel(
                          label: 'BUFFERS',
                          actionLabel: 'BACK',
                          actionColor: GriotPalette.inkDim,
                          onAction: () => Navigator.of(context).pop(),
                        ),
                        const SizedBox(height: GriotTheme.gapTight),
                        const TtyRule(),
                        Expanded(child: _BufferList(state: state)),
                        Text(
                          state.failure?.message.toUpperCase() ??
                              'INDEX: ${state.countLabel} BUFFERS',
                          style: GriotType.sectionLabel.copyWith(
                            color: state.failure == null
                                ? GriotPalette.inkDim
                                : GriotPalette.danger,
                          ),
                        ),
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
        child: TtyAddButton(onPressed: () => _promptForBuffer(context)),
      ),
    );
  }

  Future<void> _promptForBuffer(BuildContext context) async {
    final bloc = context.read<BufferIndexBloc>();

    final title = await showTtyPrompt(
      context,
      title: 'NEW BUFFER',
      hint: 'griot pedagogy',
      confirmLabel: 'CREATE BUFFER',
    );

    if (title == null) return;
    bloc.add(BufferCreated(title));
  }
}

class _Masthead extends StatelessWidget {
  const _Masthead({required this.folder});

  final Folder folder;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '02 / DIRECTORY',
          style: GriotType.sectionLabel.copyWith(color: GriotPalette.danger),
        ),
        const SizedBox(height: 12),
        // The folder name is the headline here, so it takes the same
        // oversized treatment `GRIOT` gets one level up — but scaled down,
        // because a folder is subordinate to the machine that holds it.
        Text(
          '/${folder.name}/',
          style: GriotType.display.copyWith(fontSize: 26),
        ),
      ],
    );
  }
}

class _BufferList extends StatelessWidget {
  const _BufferList({required this.state});

  final BufferIndexState state;

  @override
  Widget build(BuildContext context) {
    if (state.notes.isEmpty) {
      final loading = state.status == BufferIndexStatus.loading;
      if (loading) return const SizedBox.shrink();

      return Center(
        child: Text(
          'NO BUFFERS.\nPRESS + TO START ONE.',
          textAlign: TextAlign.center,
          style: GriotType.sectionLabel
              .copyWith(color: GriotPalette.inkFaint, height: 2),
        ),
      );
    }

    return ListView.builder(
      padding: EdgeInsets.zero,
      itemCount: state.notes.length,
      itemBuilder: (context, index) {
        final note = state.notes[index];

        return BufferRow(
          note: note,
          // Coming back from the pipeline, the listing is asked to refresh:
          // the buffer's size and preview will have changed while it was
          // being edited.
          onOpen: () async {
            final bloc = context.read<BufferIndexBloc>();
            await GriotRoutes.openPipeline(context, note: note);
            bloc.add(const BufferIndexRequested());
          },
        );
      },
    );
  }
}
