import 'package:equatable/equatable.dart';

/// A text file the user chose from their device, already read into memory.
///
/// # Why the file itself does not survive this step
///
/// GRIOT copies the words in and then forgets where they came from. There is
/// no link back to the original, no syncing, nothing to break when the file
/// is later moved or deleted.
///
/// A buffer is the user's own working surface. Something imported into it
/// becomes theirs to edit, and behaving otherwise would make an ordinary
/// paste feel dangerous.
class Artifact extends Equatable {
  const Artifact({required this.name, required this.text});

  /// The original filename, printed to the log so the user can see what
  /// landed in their buffer.
  final String name;

  final String text;

  @override
  List<Object?> get props => [name, text];
}
