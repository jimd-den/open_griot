import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../api_credentials/data/datasources/credentials_local_data_source.dart';
import '../api_credentials/data/repositories/credentials_repository_impl.dart';
import '../api_credentials/domain/repositories/credentials_repository.dart';
import '../api_credentials/domain/usecases/read_credentials.dart';
import '../api_credentials/domain/usecases/save_credentials.dart';
import '../artifact_import/data/datasources/file_picker_artifact_data_source.dart';
import '../artifact_import/data/repositories/artifact_repository_impl.dart';
import '../artifact_import/domain/repositories/artifact_repository.dart';
import '../artifact_import/domain/usecases/import_artifact.dart';
import '../llm_piping/data/datasources/openrouter_remote_data_source.dart';
import '../llm_piping/data/repositories/llm_piping_repository_impl.dart';
import '../llm_piping/domain/repositories/llm_piping_repository.dart';
import '../llm_piping/domain/usecases/run_extraction_pipeline.dart';
import '../note_keeping/data/datasources/note_keeping_local_data_source.dart';
import '../note_keeping/data/repositories/note_keeping_repository_impl.dart';
import '../note_keeping/domain/repositories/note_keeping_repository.dart';
import '../note_keeping/domain/usecases/create_folder.dart';
import '../note_keeping/domain/usecases/create_note.dart';
import '../note_keeping/domain/usecases/list_folders.dart';
import '../note_keeping/domain/usecases/list_notes_in_folder.dart';
import '../note_keeping/domain/usecases/save_note_body.dart';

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

  // --- Everything the app can do --------------------------------------------
  sl.registerLazySingleton(() => ListFolders(sl()));
  sl.registerLazySingleton(() => CreateFolder(sl()));
  sl.registerLazySingleton(() => ListNotesInFolder(sl()));
  sl.registerLazySingleton(() => CreateNote(sl()));
  sl.registerLazySingleton(() => SaveNoteBody(sl()));
  sl.registerLazySingleton(() => ReadCredentials(sl()));
  sl.registerLazySingleton(() => SaveCredentials(sl()));
  sl.registerLazySingleton(() => RunExtractionPipeline(sl()));
  sl.registerLazySingleton(() => ImportArtifact(sl()));
}
