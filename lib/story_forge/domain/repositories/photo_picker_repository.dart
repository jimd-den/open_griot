import '../../../foundation/result.dart';

/// A file the writer chose, identified but not read.
class PickedPhoto {
  const PickedPhoto({required this.filename, required this.location});

  final String filename;

  /// Where the file is, as a URI string.
  ///
  /// A URI rather than a bare path because a picked file is not always on
  /// local disk — on the web it is a blob — and a nullable path field would
  /// push that platform difference into every caller.
  final String location;
}

/// Opens the operating system's picker so a beat can be grounded in an image.
///
/// Separate from `ArtifactRepository`, which reads a file's *text* into a
/// buffer. This one deliberately never reads the bytes: the shelf stores
/// pointers, so pinning a 40-megapixel photograph costs a filename.
abstract interface class PhotoPickerRepository {
  Future<Result<PickedPhoto?>> pickPhoto();
}
