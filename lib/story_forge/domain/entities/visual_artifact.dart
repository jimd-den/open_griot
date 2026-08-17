import 'package:equatable/equatable.dart';

/// A reference image pinned above the manuscript.
///
/// Only the path is kept, never the bytes. The shelf is a set of pointers into
/// the writer's own files, so a story that references a hundred photographs
/// costs the same to store as one that references none.
class VisualArtifact extends Equatable {
  const VisualArtifact({
    required this.id,
    required this.beatId,
    required this.filename,
    required this.path,
    required this.pinnedAt,
  });

  final String id;

  /// The beat this artifact grounds.
  final String beatId;

  /// `RADAR_04.PNG` — what the shelf tile prints.
  final String filename;

  /// Where the file actually lives on the device.
  final String path;

  final DateTime pinnedAt;

  /// The extension, uppercased, for the tile's corner tag.
  String get kind {
    final dot = filename.lastIndexOf('.');
    if (dot < 0 || dot == filename.length - 1) return 'FILE';
    return filename.substring(dot + 1).toUpperCase();
  }

  bool get isImage =>
      const {'PNG', 'JPG', 'JPEG', 'GIF', 'WEBP', 'BMP'}.contains(kind);

  @override
  List<Object?> get props => [id, beatId, filename, path, pinnedAt];
}
