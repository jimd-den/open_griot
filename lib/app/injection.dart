import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../api_credentials/data/datasources/credentials_local_data_source.dart';
import '../api_credentials/data/datasources/model_catalog_remote_data_source.dart';
import '../api_credentials/data/repositories/credentials_repository_impl.dart';
import '../api_credentials/data/repositories/model_catalog_repository_impl.dart';
import '../api_credentials/domain/repositories/credentials_repository.dart';
import '../api_credentials/domain/repositories/model_catalog_repository.dart';
import '../api_credentials/domain/usecases/list_available_models.dart';
import '../api_credentials/domain/usecases/read_credentials.dart';
import '../api_credentials/domain/usecases/save_credentials.dart';
import '../artifact_import/data/datasources/file_picker_artifact_data_source.dart';
import '../artifact_import/data/repositories/artifact_repository_impl.dart';
import '../artifact_import/domain/repositories/artifact_repository.dart';
import '../artifact_import/domain/usecases/import_artifact.dart';
import '../living_wiki/data/datasources/living_wiki_local_data_source.dart';
import '../living_wiki/data/repositories/entity_oracle_impl.dart';
import '../living_wiki/data/repositories/living_wiki_repository_impl.dart';
import '../living_wiki/domain/repositories/entity_oracle.dart';
import '../living_wiki/domain/repositories/living_wiki_repository.dart';
import '../living_wiki/domain/services/wiki_chain_archivist.dart';
import '../living_wiki/domain/usecases/attach_context_pin.dart';
import '../living_wiki/domain/usecases/detach_context_pin.dart';
import '../living_wiki/domain/usecases/list_wiki_entries.dart';
import '../living_wiki/domain/usecases/resolve_entity.dart';
import '../living_wiki/domain/usecases/save_entry_body.dart';
import '../llm_piping/data/datasources/openrouter_remote_data_source.dart';
import '../llm_piping/data/repositories/llm_piping_repository_impl.dart';
import '../llm_piping/domain/repositories/llm_piping_repository.dart';
import '../llm_piping/domain/usecases/run_extraction_pipeline.dart';
import '../note_keeping/data/datasources/note_keeping_local_data_source.dart';
import '../note_keeping/data/repositories/note_keeping_repository_impl.dart';
import '../note_keeping/domain/repositories/buffer_disposal_listener.dart';
import '../note_keeping/domain/repositories/note_keeping_repository.dart';
import '../note_keeping/domain/usecases/create_folder.dart';
import '../note_keeping/domain/usecases/create_note.dart';
import '../note_keeping/domain/usecases/delete_buffer.dart';
import '../note_keeping/domain/usecases/find_note.dart';
import '../note_keeping/domain/usecases/inspect_folder.dart';
import '../note_keeping/domain/usecases/list_folders.dart';
import '../note_keeping/domain/usecases/list_notes_in_folder.dart';
import '../note_keeping/domain/usecases/resolve_buffer_links.dart';
import '../note_keeping/domain/usecases/save_note_body.dart';
import '../story_forge/data/datasources/photo_picker_data_source.dart';
import '../story_forge/data/datasources/story_forge_local_data_source.dart';
import '../story_forge/data/repositories/interrogator_repository_impl.dart';
import '../story_forge/data/repositories/photo_picker_repository_impl.dart';
import '../story_forge/data/repositories/story_forge_disposal_listener.dart';
import '../story_forge/data/repositories/story_forge_repository_impl.dart';
import '../story_forge/domain/policy/story_policy.dart';
import '../story_forge/domain/repositories/interrogator_repository.dart';
import '../story_forge/domain/repositories/photo_picker_repository.dart';
import '../story_forge/domain/repositories/story_forge_repository.dart';
import '../story_forge/domain/usecases/break_block.dart';
import '../story_forge/domain/usecases/create_beat.dart';
import '../story_forge/domain/usecases/create_chapter.dart';
import '../story_forge/domain/usecases/list_artifacts.dart';
import '../story_forge/domain/usecases/list_beats.dart';
import '../story_forge/domain/usecases/list_chapters.dart';
import '../story_forge/domain/usecases/list_provocations.dart';
import '../story_forge/domain/usecases/pin_artifact.dart';
import '../story_forge/domain/usecases/save_manuscript.dart';
import '../theme_settings/data/datasources/theme_local_data_source.dart';
import '../theme_settings/data/repositories/theme_repository_impl.dart';
import '../theme_settings/domain/repositories/theme_repository.dart';
import '../theme_settings/domain/usecases/generate_scheme_from_hue.dart';
import '../theme_settings/domain/usecases/list_preset_schemes.dart';
import '../theme_settings/domain/usecases/read_selected_scheme.dart';
import '../theme_settings/domain/usecases/save_selected_scheme.dart';
import '../thinktank/data/datasources/thinktank_local_data_source.dart';
import '../thinktank/data/repositories/debate_repository_impl.dart';
import '../thinktank/data/repositories/thinktank_repository_impl.dart';
import '../thinktank/domain/policy/debate_policy.dart';
import '../thinktank/domain/repositories/chain_archivist.dart';
import '../thinktank/domain/repositories/debate_repository.dart';
import '../thinktank/domain/repositories/thinktank_repository.dart';
import '../thinktank/domain/usecases/generate_roster.dart';
import '../thinktank/domain/usecases/list_chains.dart';
import '../thinktank/domain/usecases/manage_roster.dart';
import '../thinktank/domain/usecases/run_debate_chain.dart';

/// The service locator every screen reaches into for its capabilities.
final GetIt sl = GetIt.instance;

/// # Why the whole app is assembled in one function
///
/// Everywhere else, a class asks for what it needs and is handed something
/// that satisfies the promise — never something it went and built itself.
/// That is what keeps the layers separable.
///
/// The catch is that *somebody* has to pick the real implementations. This
/// function is that somebody, and it is the only place in the codebase where
/// a screen's dependency on OpenRouter, or on the device's storage, is
/// actually decided.
///
/// Read top to bottom, it is a map of how the app is put together.
Future<void> configureDependencies() async {
  // --- Machinery from outside the app ---------------------------------------
  // Created once, at startup, because both are expensive to build and safe to
  // share.
  final prefs = await SharedPreferences.getInstance();
  sl.registerSingleton<SharedPreferences>(prefs);

  sl.registerLazySingleton<Dio>(
    () => Dio(
      BaseOptions(
        // Language models genuinely take tens of seconds. A default timeout
        // would cancel perfectly healthy requests and blame the network.
        connectTimeout: const Duration(seconds: 20),
        receiveTimeout: const Duration(seconds: 90),
        // Errors are handled deliberately in the repository, so Dio is told
        // not to treat any status as fatal on its own.
        responseType: ResponseType.json,
      ),
    ),
  );

  // --- Where things are kept ------------------------------------------------
  sl.registerLazySingleton<NoteKeepingLocalDataSource>(
    () => SharedPrefsNoteKeepingDataSource(sl()),
  );
  sl.registerLazySingleton<CredentialsLocalDataSource>(
    () => SharedPrefsCredentialsDataSource(sl()),
  );
  sl.registerLazySingleton<OpenRouterRemoteDataSource>(
    () => DioOpenRouterDataSource(sl()),
  );
  sl.registerLazySingleton<ArtifactPickerDataSource>(
    () => const FilePickerArtifactDataSource(),
  );
  sl.registerLazySingleton<ThemeLocalDataSource>(
    () => SharedPrefsThemeDataSource(sl()),
  );
  sl.registerLazySingleton<StoryForgeLocalDataSource>(
    () => SharedPrefsStoryForgeDataSource(sl()),
  );
  sl.registerLazySingleton<PhotoPickerDataSource>(
    () => const FilePickerPhotoDataSource(),
  );
  sl.registerLazySingleton<ThinktankLocalDataSource>(
    () => SharedPrefsThinktankDataSource(sl()),
  );
  sl.registerLazySingleton<LivingWikiLocalDataSource>(
    () => SharedPrefsLivingWikiDataSource(sl()),
  );
  sl.registerLazySingleton<ModelCatalogRemoteDataSource>(
    () => DioModelCatalogDataSource(sl()),
  );

  // --- The promises, fulfilled ----------------------------------------------
  // This is the moment each abstract capability is bound to one concrete
  // answer. Swapping any line here swaps it for the entire app.
  sl.registerLazySingleton<NoteKeepingRepository>(
    () => NoteKeepingRepositoryImpl(sl()),
  );
  sl.registerLazySingleton<CredentialsRepository>(
    () => CredentialsRepositoryImpl(sl()),
  );
  sl.registerLazySingleton<LlmPipingRepository>(
    () => LlmPipingRepositoryImpl(sl()),
  );
  sl.registerLazySingleton<ArtifactRepository>(
    () => ArtifactRepositoryImpl(sl()),
  );
  sl.registerLazySingleton<ThemeRepository>(
    () => ThemeRepositoryImpl(sl()),
  );
  sl.registerLazySingleton<StoryForgeRepository>(
    () => StoryForgeRepositoryImpl(sl()),
  );
  sl.registerLazySingleton<InterrogatorRepository>(
    () => InterrogatorRepositoryImpl(sl(), policy: sl()),
  );
  sl.registerLazySingleton<PhotoPickerRepository>(
    () => PhotoPickerRepositoryImpl(sl()),
  );
  sl.registerLazySingleton<ThinktankRepository>(
    () => ThinktankRepositoryImpl(sl()),
  );
  sl.registerLazySingleton<DebateRepository>(
    () => DebateRepositoryImpl(sl(), policy: sl()),
  );
  sl.registerLazySingleton<LivingWikiRepository>(
    () => LivingWikiRepositoryImpl(sl()),
  );
  sl.registerLazySingleton<EntityOracle>(
    () => EntityOracleImpl(sl()),
  );
  sl.registerLazySingleton<ModelCatalogRepository>(
    () => ModelCatalogRepositoryImpl(sl()),
  );

  // The no-ghostwriting rule, read and evaluated by the app itself. Registered
  // once so the screen, the use case and the repository are all judged by the
  // same source text.
  sl.registerLazySingleton<StoryPolicy>(StoryPolicy.new);

  // The debate policy — the thinktank's equivalent — read the same way, so
  // the console's rules sheet and the redactor are judged by the source it
  // actually shows.
  sl.registerLazySingleton<DebatePolicy>(DebatePolicy.new);

  // --- Who cares when a buffer is deleted -----------------------------------
  // note_keeping announces deletions without knowing who is listening; this is
  // where the listeners are named. A new feature with per-buffer data adds one
  // line here.
  sl.registerLazySingleton<List<BufferDisposalListener>>(
    () => [StoryForgeDisposalListener(sl())],
  );

  // --- Who cares when a debate chain settles ---------------------------------
  // The thinktank publishes ChainArchivist without knowing who is listening;
  // this is where the listener is named. "Every query becomes a wiki page" is
  // this one line.
  sl.registerLazySingleton<List<ChainArchivist>>(
    () => [WikiChainArchivist(sl())],
  );

  // --- Everything the app can do --------------------------------------------
  sl.registerLazySingleton(() => ListFolders(sl()));
  sl.registerLazySingleton(() => CreateFolder(sl()));
  sl.registerLazySingleton(() => ListNotesInFolder(sl()));
  sl.registerLazySingleton(() => CreateNote(sl()));
  sl.registerLazySingleton(() => SaveNoteBody(sl()));
  sl.registerLazySingleton(() => ResolveBufferLinks(sl()));
  sl.registerLazySingleton(() => FindNote(sl()));
  sl.registerLazySingleton(() => InspectFolder(sl()));
  sl.registerLazySingleton(() => DeleteBuffer(sl(), sl()));
  sl.registerLazySingleton(() => DeleteFolder(sl(), sl()));
  sl.registerLazySingleton(() => ReadCredentials(sl()));
  sl.registerLazySingleton(() => SaveCredentials(sl()));
  sl.registerLazySingleton(() => ListAvailableModels(sl()));
  sl.registerLazySingleton(() => RunExtractionPipeline(sl()));
  sl.registerLazySingleton(() => ImportArtifact(sl()));
  sl.registerLazySingleton(() => const ListPresetSchemes());
  sl.registerLazySingleton(() => ReadSelectedScheme(sl()));
  sl.registerLazySingleton(() => SaveSelectedScheme(sl()));
  sl.registerLazySingleton(() => const GenerateSchemeFromHue());

  sl.registerLazySingleton(() => ListChapters(sl()));
  sl.registerLazySingleton(() => CreateChapter(sl()));
  sl.registerLazySingleton(() => ListBeats(sl()));
  sl.registerLazySingleton(() => CreateBeat(sl()));
  sl.registerLazySingleton(() => SaveManuscript(sl()));
  sl.registerLazySingleton(() => ListArtifacts(sl()));
  sl.registerLazySingleton(() => PinArtifact(sl(), sl()));
  sl.registerLazySingleton(() => ListProvocations(sl()));
  sl.registerLazySingleton(() => BreakBlock(sl(), sl(), policy: sl()));

  sl.registerLazySingleton(() => ListAgents(sl()));
  sl.registerLazySingleton(() => SaveAgent(sl()));
  sl.registerLazySingleton(() => RemoveAgent(sl()));
  sl.registerLazySingleton(() => GenerateRoster(sl(), sl()));
  sl.registerLazySingleton(() => ListChains(sl()));
  sl.registerLazySingleton(() => RunDebateChain(sl(), sl(), sl(), policy: sl()));

  sl.registerLazySingleton(() => ListWikiEntries(sl()));
  sl.registerLazySingleton(() => SaveEntryBody(sl()));
  sl.registerLazySingleton(() => ResolveEntity(sl(), sl()));
  sl.registerLazySingleton(() => AttachContextPin(sl()));
  sl.registerLazySingleton(() => DetachContextPin(sl()));
}
