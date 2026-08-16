import 'package:equatable/equatable.dart';

/// A named shelf holding buffers, shown on the home index as `/PEDAGOGY/`.
///
/// # Why folders carry their own count
///
/// The index screen wants to print `12 BUFFERS` next to each shelf. If the
/// count were not carried here, drawing one screen would mean opening every
/// folder to tally its contents — the app doing far more work than the
/// question deserves.
///
/// The count is therefore part of what a folder *is* from the app's point of
/// view, not something to be recomputed on demand.
class Folder extends Equatable {
  const Folder({
    required this.id,
    required this.name,
    required this.bufferCount,
  });

  /// A permanent, never-shown handle. Names can be edited; this cannot, which
  /// is what lets a buffer keep pointing at the right shelf after a rename.
  final String id;

  /// What the user typed, e.g. `PEDAGOGY`. Stored without the slashes — those
  /// belong to the presentation, not to the data.
  final String name;

  final int bufferCount;

  @override
  List<Object?> get props => [id, name, bufferCount];
}
