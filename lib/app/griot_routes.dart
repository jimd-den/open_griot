import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../api_credentials/presentation/credentials_cubit.dart';
import '../api_credentials/presentation/credentials_page.dart';
import '../living_wiki/presentation/living_wiki_bloc.dart';
import '../living_wiki/presentation/living_wiki_page.dart';
import '../llm_piping/presentation/pipeline/pipeline_bloc.dart';
import '../llm_piping/presentation/pipeline/pipeline_page.dart';
import '../note_keeping/domain/entities/folder.dart';
import '../note_keeping/domain/entities/note.dart';
import '../note_keeping/presentation/workspace/workspace_bloc.dart';
import '../note_keeping/presentation/workspace/workspace_page.dart';
import '../story_forge/presentation/story_forge_bloc.dart';
import '../story_forge/presentation/story_forge_page.dart';
import '../theme_settings/presentation/settings_page.dart';
import '../thinktank/presentation/thinktank_bloc.dart';
import '../thinktank/presentation/thinktank_page.dart';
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
/// Collecting the pairings in one file leaves the screens saying only "open
/// this buffer", which is the only part that is their business.
abstract final class GriotRoutes {
  /// Home — the workspace with nothing above it.
  static Widget workspace() => _workspaceAt(const []);

  /// The settings tab's content. Unlike every `open*` method below, this is
  /// not pushed — [AppShell] keeps it mounted as a permanent sibling of
  /// [workspace] — and it needs no [BlocProvider] of its own: the [ThemeCubit]
  /// it reads from is provided once, above the whole app.
  static Widget settings() => const SettingsPage();

  /// The living wiki tab's content. Kept mounted as a sibling of [workspace]
  /// and [settings], the same reason settings is: switching away and back
  /// must not re-read the whole history from disk, and a chain running when
  /// the user glances at another tab must keep running.
  static Widget livingWiki() => BlocProvider(
        create: (_) => LivingWikiBloc(
          listWikiEntries: sl(),
          saveEntryBody: sl(),
          resolveEntity: sl(),
          attachContextPin: sl(),
          detachContextPin: sl(),
          runDebateChain: sl(),
          readCredentials: sl(),
        )..add(const LivingWikiOpened()),
        child: const LivingWikiPage(),
      );

  /// The thinktank console, pushed on top of whatever asked for it — the
  /// living wiki's dock, or anywhere else a debate is worth starting.
  static Future<void> openThinktank(BuildContext context) =>
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => BlocProvider(
            create: (_) => ThinktankBloc(
              listAgents: sl(),
              saveAgent: sl(),
              removeAgent: sl(),
              generateRoster: sl(),
              runDebateChain: sl(),
              readCredentials: sl(),
              policy: sl(),
            )..add(const ThinktankOpened()),
            child: const ThinktankPage(),
          ),
        ),
      );

  /// Descends into [folder], carrying the path that led there.
  ///
  /// The new level gets its own bloc rather than reusing the caller's, so
  /// going back is just popping — the level behind is still sitting in memory
  /// exactly as it was left.
  static Future<void> openFolder(
    BuildContext context, {
    required Folder folder,
  }) async {
    final parent = context.read<WorkspaceBloc>();

    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _workspaceAt([...parent.trail, folder]),
      ),
    );

    // Something may have been created or deleted a level down, which changes
    // the counts shown here.
    if (parent.isClosed) return;
    parent.add(const WorkspaceIndexRequested());
  }

  /// The buffer editor, assembled but not pushed.
  ///
  /// Exposed because following a `[[link]]` replaces the current editor rather
  /// than stacking another one on top — `pushReplacement` needs the widget,
  /// not a navigation.
  static Widget bufferEditor(Note note) => BlocProvider(
        create: (_) => PipelineBloc(
          note: note,
          saveNoteBody: sl(),
          readCredentials: sl(),
          runExtraction: sl(),
          importArtifact: sl(),
          resolveLinks: sl(),
          findNote: sl(),
          createNote: sl(),
        )..add(const PipelineOpened()),
        child: const PipelinePage(),
      );

  /// Opens a buffer for editing and piping.
  static Future<void> openBuffer(
    BuildContext context, {
    required Note note,
  }) async {
    final workspace = context.read<WorkspaceBloc>();

    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => bufferEditor(note),
      ),
    );

    if (workspace.isClosed) return;
    workspace.add(const WorkspaceIndexRequested());
  }

  /// Opens a buffer as a story — chapters, beats and the interrogator.
  static Future<void> openStoryForge(
    BuildContext context, {
    required Note note,
  }) =>
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => BlocProvider(
            create: (_) => StoryForgeBloc(
              storyId: note.id,
              listChapters: sl(),
              createChapter: sl(),
              listBeats: sl(),
              createBeat: sl(),
              saveManuscript: sl(),
              listArtifacts: sl(),
              pinArtifact: sl(),
              listProvocations: sl(),
              breakBlock: sl(),
              readCredentials: sl(),
            )..add(const StoryForgeOpened()),
            child: StoryForgePage(storyTitle: note.title),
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

  static Widget _workspaceAt(List<Folder> trail) => BlocProvider(
        create: (_) => WorkspaceBloc(
          trail: trail,
          listFolders: sl(),
          listNotes: sl(),
          createFolder: sl(),
          createNote: sl(),
          deleteFolder: sl(),
          deleteBuffer: sl(),
          inspectFolderUseCase: sl(),
          // The very first thing a level does is ask for its contents, so the
          // screen never has to remember to.
        )..add(const WorkspaceIndexRequested()),
        child: const WorkspacePage(),
      );
}
