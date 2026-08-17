import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../foundation/failure.dart';
import '../../foundation/use_case.dart';
import '../domain/entities/open_router_model.dart';
import '../domain/entities/pipe_credentials.dart';
import '../domain/usecases/list_available_models.dart';
import '../domain/usecases/read_credentials.dart';
import '../domain/usecases/save_credentials.dart';

enum CredentialsStatus { loading, ready, saved, failure }

enum ModelsStatus { idle, loading, ready, failure }

class CredentialsState extends Equatable {
  const CredentialsState({
    this.status = CredentialsStatus.loading,
    this.credentials = PipeCredentials.empty,
    this.modelsStatus = ModelsStatus.idle,
    this.models = const [],
    this.failure,
    this.modelsFailure,
  });

  final CredentialsStatus status;
  final PipeCredentials credentials;

  final ModelsStatus modelsStatus;

  /// Newest first, as [ListAvailableModels] already sorted them.
  final List<OpenRouterModel> models;

  /// From reading or saving the credentials themselves.
  final Failure? failure;

  /// From fetching the public model catalogue — kept apart from [failure]
  /// deliberately. They are unrelated systems: OpenRouter's catalogue can
  /// be down while a saved key reads back fine, or the reverse, and each
  /// should say so without one clearing the other just because it happened
  /// to succeed at the same moment.
  final Failure? modelsFailure;

  List<OpenRouterModel> get freeModels =>
      models.where((model) => model.isFree).toList(growable: false);

  List<OpenRouterModel> get paidModels =>
      models.where((model) => !model.isFree).toList(growable: false);

  CredentialsState copyWith({
    CredentialsStatus? status,
    PipeCredentials? credentials,
    ModelsStatus? modelsStatus,
    List<OpenRouterModel>? models,
    Failure? failure,
    Failure? modelsFailure,
    // A persistent banner needs to survive every unrelated state change
    // without every call site remembering to carry it forward — so both do,
    // by default, and only these flags clear them.
    bool clearFailure = false,
    bool clearModelsFailure = false,
  }) =>
      CredentialsState(
        status: status ?? this.status,
        credentials: credentials ?? this.credentials,
        modelsStatus: modelsStatus ?? this.modelsStatus,
        models: models ?? this.models,
        failure: clearFailure ? null : (failure ?? this.failure),
        modelsFailure:
            clearModelsFailure ? null : (modelsFailure ?? this.modelsFailure),
      );

  @override
  List<Object?> get props =>
      [status, credentials, modelsStatus, models, failure, modelsFailure];
}

/// # Why this one is a Cubit and the others are Blocs
///
/// The rest of the app has screens where several different things can be
/// asked, and naming each request as an event is what keeps them legible.
///
/// This screen can be asked exactly a handful of things — load, save, list
/// models — not a growing vocabulary of distinct requests, so the lighter of
/// the two tools is the honest one here, same reasoning as [ThemeCubit].
class CredentialsCubit extends Cubit<CredentialsState> {
  CredentialsCubit({
    required ReadCredentials readCredentials,
    required SaveCredentials saveCredentials,
    required ListAvailableModels listAvailableModels,
  })  : _read = readCredentials,
        _save = saveCredentials,
        _listModels = listAvailableModels,
        super(const CredentialsState());

  final ReadCredentials _read;
  final SaveCredentials _save;
  final ListAvailableModels _listModels;

  Future<void> load() async {
    final result = await _read(const NoInput());

    emit(
      result.fold(
        onOk: (credentials) => state.copyWith(
          status: CredentialsStatus.ready,
          credentials: credentials,
          clearFailure: true,
        ),
        onErr: (failure) => state.copyWith(
          status: CredentialsStatus.failure,
          failure: failure,
        ),
      ),
    );
  }

  /// Fetches OpenRouter's catalogue. Needs no key of its own — the listing
  /// is public — so this can run the moment the picker opens, before the
  /// user has necessarily saved anything.
  Future<void> loadModels() async {
    emit(state.copyWith(modelsStatus: ModelsStatus.loading));
    final result = await _listModels(const NoInput());

    emit(
      result.fold(
        onOk: (models) => state.copyWith(
          modelsStatus: ModelsStatus.ready,
          models: models,
          clearModelsFailure: true,
        ),
        onErr: (failure) => state.copyWith(
          modelsStatus: ModelsStatus.failure,
          modelsFailure: failure,
        ),
      ),
    );
  }

  /// Merges whichever fields changed onto what is already saved — a screen
  /// editing the API key does not know or need to know what the system
  /// prompt currently holds, and must not blank it out by omission.
  Future<void> save({
    String? apiKey,
    String? modelId,
    String? systemPrompt,
  }) async {
    final updated = state.credentials.copyWith(
      apiKey: apiKey,
      modelId: modelId,
      systemPrompt: systemPrompt,
    );
    final result = await _save(updated);

    emit(
      result.fold(
        // `saved` is a moment, not a resting place: screens that only care
        // about "did it work" (the key panel) use it to flash a confirmation
        // and close; screens that stay open (Settings) just see `ready`
        // again on their next rebuild.
        onOk: (credentials) => state.copyWith(
          status: CredentialsStatus.saved,
          credentials: credentials,
          clearFailure: true,
        ),
        onErr: (failure) => state.copyWith(
          status: CredentialsStatus.failure,
          failure: failure,
        ),
      ),
    );
  }

  /// Clears the credentials error banner without touching anything it was
  /// reporting on.
  void dismissError() => emit(state.copyWith(clearFailure: true));

  void dismissModelsError() => emit(state.copyWith(clearModelsFailure: true));
}
