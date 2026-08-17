import '../../../foundation/result.dart';
import '../../../foundation/use_case.dart';
import '../repositories/buffer_disposal_listener.dart';
import '../repositories/note_keeping_repository.dart';

/// Deletes one buffer, and tells everything that kept data about it.
final class DeleteBuffer implements UseCase<void, String> {
  const DeleteBuffer(this._repository, this._listeners);

  final NoteKeepingRepository _repository;

  /// Everyone that keeps data keyed to a buffer id.
  final List<BufferDisposalListener> _listeners;

  @override
  Future<Result<void>> call(String noteId) async {
    final deleted = await _repository.deleteNote(noteId);
    if (deleted case Err()) return deleted;

    await _announce([noteId]);
    return const Ok(null);
  }

  Future<void> _announce(List<String> noteIds) async {
    for (final listener in _listeners) {
      // A listener that fails must not resurrect the buffer or block the
      // others. The buffer is already gone; leftover debris in one feature is
      // the lesser problem, and it is inert.
      try {
        await listener.onBuffersDeleted(noteIds);
      } catch (_) {
        continue;
      }
    }
  }
}

/// Deletes a folder and everything under it.
final class DeleteFolder implements UseCase<void, String> {
  const DeleteFolder(this._repository, this._listeners);

  final NoteKeepingRepository _repository;

  /// Everyone that keeps data keyed to a buffer id.
  final List<BufferDisposalListener> _listeners;

  @override
  Future<Result<void>> call(String folderId) async {
    final deleted = await _repository.deleteFolder(folderId);

    return switch (deleted) {
      Err(:final failure) => Err(failure),
      Ok(:final value) => await () async {
          for (final listener in _listeners) {
            try {
              await listener.onBuffersDeleted(value);
            } catch (_) {
              continue;
            }
          }
          return const Ok<void>(null);
        }(),
    };
  }
}
