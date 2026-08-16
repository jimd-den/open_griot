import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../foundation/failure.dart';
import '../../foundation/use_case.dart';
import '../domain/entities/pipe_credentials.dart';
import '../domain/usecases/read_credentials.dart';
import '../domain/usecases/save_credentials.dart';

enum CredentialsStatus { loading, ready, saved, failure }

class CredentialsState extends Equatable {
  const CredentialsState({
    this.status = CredentialsStatus.loading,
    this.credentials = PipeCredentials.empty,
    this.failure,
  });

  final CredentialsStatus status;
  final PipeCredentials credentials;
  final Failure? failure;

  CredentialsState copyWith({
    CredentialsStatus? status,
    PipeCredentials? credentials,
    Failure? failure,
  }) =>
      CredentialsState(
        status: status ?? this.status,
        credentials: credentials ?? this.credentials,
        failure: failure,
      );

  @override
  List<Object?> get props => [status, credentials, failure];
}

/// # Why this one is a Cubit and the others are Blocs
///
/// The rest of the app has screens where several different things can be
/// asked, and naming each request as an event is what keeps them legible.
///
/// This screen can be asked exactly two things: load, and save. Wrapping two
/// method calls in an event vocabulary would add ceremony without adding
/// clarity, so it uses the lighter of the two tools. Same library, same
/// discipline, less paperwork.
class CredentialsCubit extends Cubit<CredentialsState> {
  CredentialsCubit({
    required ReadCredentials readCredentials,
    required SaveCredentials saveCredentials,
  })  : _read = readCredentials,
        _save = saveCredentials,
        super(const CredentialsState());

  final ReadCredentials _read;
  final SaveCredentials _save;

  Future<void> load() async {
    final result = await _read(const NoInput());

    emit(
      result.fold(
        onOk: (credentials) => state.copyWith(
          status: CredentialsStatus.ready,
          credentials: credentials,
        ),
        onErr: (failure) => state.copyWith(
          status: CredentialsStatus.failure,
          failure: failure,
        ),
      ),
    );
  }

  Future<void> save({required String apiKey, required String modelId}) async {
    final result = await _save(
      PipeCredentials(apiKey: apiKey, modelId: modelId),
    );

    emit(
      result.fold(
        // `saved` is a moment, not a resting place: the screen uses it to
        // flash a confirmation and then closes itself.
        onOk: (credentials) => state.copyWith(
          status: CredentialsStatus.saved,
          credentials: credentials,
        ),
        onErr: (failure) => state.copyWith(
          status: CredentialsStatus.failure,
          failure: failure,
        ),
      ),
    );
  }
}
