import '../../../foundation/result.dart';
import '../../../foundation/use_case.dart';
import '../entities/buffer_link.dart';
import '../entities/note.dart';
import '../repositories/note_keeping_repository.dart';

/// Turns the `[[...]]` in a body into links, resolved against every buffer in
/// the workspace.
///
/// # Why names, not ids, are what a link stores
///
/// Storing an id would make links unbreakable and unreadable — the writer
/// would see `[[buf-m3k1x-04af]]` in their own prose. A link is written the
/// way it is meant to be read, and resolution happens each time it is
/// displayed. Renaming a buffer breaks its inbound links, which is the same
/// bargain every wiki makes, and the link still says what was meant.
final class ResolveBufferLinks implements UseCase<List<BufferLink>, String> {
  const ResolveBufferLinks(this._repository);

  final NoteKeepingRepository _repository;

  @override
  Future<Result<List<BufferLink>>> call(String body) async {
    final spans = findLinkSpans(body);
    if (spans.isEmpty) return const Ok([]);

    final all = await _repository.loadAllNotes();
    return all.map((notes) {
      // Case- and space-insensitive, because a link written mid-sentence is
      // rarely typed with the same capitalisation as the buffer's title.
      final byName = <String, Note>{};
      for (final note in notes) {
        byName.putIfAbsent(_key(note.title), () => note);
      }

      return List<BufferLink>.unmodifiable([
        for (final span in spans)
          BufferLink(
            label: span.label,
            targetId: byName[_key(span.label)]?.id,
            start: span.start,
            end: span.end,
          ),
      ]);
    });
  }

  static String _key(String name) =>
      name.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
}
