import '../../../foundation/result.dart';
import '../entities/artifact.dart';

/// The promise that the user can hand the app a text file.
abstract interface class ArtifactRepository {
  /// Opens the device's file browser and reads whatever is chosen.
  ///
  /// # Why success can still mean "nothing"
  ///
  /// Closing the file browser without picking anything is not an error — it
  /// is the user changing their mind, which is a perfectly good outcome. So
  /// this succeeds with `null` rather than failing, and the screen simply
  /// carries on without flashing a red line at someone who did nothing wrong.
  Future<Result<Artifact?>> pickTextArtifact();
}
