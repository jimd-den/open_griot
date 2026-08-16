import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../api_credentials/presentation/credentials_cubit.dart';
import '../api_credentials/presentation/credentials_page.dart';
import '../llm_piping/presentation/pipeline/pipeline_bloc.dart';
import '../llm_piping/presentation/pipeline/pipeline_page.dart';
import '../note_keeping/domain/entities/folder.dart';
import '../note_keeping/domain/entities/note.dart';
import '../note_keeping/presentation/buffer_index/buffer_index_bloc.dart';
import '../note_keeping/presentation/buffer_index/buffer_index_page.dart';
import '../note_keeping/presentation/workspace/workspace_bloc.dart';
import '../note_keeping/presentation/workspace/workspace_page.dart';
import 'injection.dart';

/// Every way to get from one screen to another.
///
/// # Why navigation is gathered here instead of spread across the screens
///
/// Each destination needs two things assembled together: the widget, and the
/// bloc holding what that widget will show. Doing that inline would mean
/// every screen knowing how its neighbours are built — and reaching into
/// other features to do it.
///
/// Collecting the pairings in one file leaves the screens saying only "go to
/// the pipeline for this buffer", which is the only part that is their
/// business.
abstract final class GriotRoutes {
  /// The index of folders — where the app starts.
  static Widget workspace() => BlocProvider(
        create: (_) => WorkspaceBloc(
          listFolders: sl(),
          createFolder: sl(),
          // The very first thing the app does is ask for the index, so the
          // screen never has to remember to.
        )..add(const WorkspaceIndexRequested()),
        child: const WorkspacePage(),
      );

  static Future<void> openFolder(
    BuildContext context, {
    required Folder folder,
  }) async {
    final workspaceBloc = context.read<WorkspaceBloc>();

    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider(
          create: (_) => BufferIndexBloc(
            folderId: folder.id,
            listNotes: sl(),
            createNote: sl(),
          )..add(const BufferIndexRequested()),
          child: BufferIndexPage(folder: folder),
        ),
      ),
    );

    // Buffers may have been added while inside the folder, so the counts on
    // the index behind are refreshed on the way back out.
    if (workspaceBloc.isClosed) return;
    workspaceBloc.add(const WorkspaceIndexRequested());
  }

  static Future<void> openPipeline(
    BuildContext context, {
    required Note note,
  }) =>
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => BlocProvider(
            create: (_) => PipelineBloc(
              note: note,
              saveNoteBody: sl(),
              readCredentials: sl(),
              runExtraction: sl(),
              importArtifact: sl(),
            )..add(const PipelineOpened()),
            child: const PipelinePage(),
          ),
        ),
      );

  static Future<void> openCredentials(BuildContext context) =>
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => BlocProvider(
            create: (_) => CredentialsCubit(
              readCredentials: sl(),
              saveCredentials: sl(),
            )..load(),
            child: const CredentialsPage(),
          ),
        ),
      );
}
