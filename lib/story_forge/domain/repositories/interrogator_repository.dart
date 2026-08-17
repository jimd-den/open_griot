import '../../../api_credentials/domain/entities/pipe_credentials.dart';
import '../../../foundation/result.dart';
import '../entities/beat_stage.dart';
import '../entities/provocation.dart';

/// What the interrogator sees before it is allowed to ask anything.
class InterrogationBrief {
  const InterrogationBrief({
    required this.beatId,
    required this.beatTitle,
    required this.stage,
    required this.manuscript,
    required this.artifactNames,
    required this.credentials,
  });

  final String beatId;
  final String beatTitle;
  final BeatStage stage;

  /// The author's prose. Sent as context, never as something to continue.
  final String manuscript;

  /// Filenames only — the shelf's contents are named, not uploaded.
  final List<String> artifactNames;

  final PipeCredentials credentials;
}

/// The one capability that talks to a model.
///
/// It returns [Provocation]s and nothing else. There is no method here that
/// could return prose, so no caller can accidentally ask for it — the
/// restriction is in the shape of the interface, not only in the prompt.
abstract interface class InterrogatorRepository {
  Future<Result<List<Provocation>>> interrogate(InterrogationBrief brief);
}
