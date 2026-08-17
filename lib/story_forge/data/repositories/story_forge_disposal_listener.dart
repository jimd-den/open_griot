import '../../../note_keeping/domain/repositories/buffer_disposal_listener.dart';
import '../../domain/repositories/story_forge_repository.dart';

/// Clears a story when the buffer it grew out of is deleted.
///
/// This class is the only place story_forge and note_keeping meet, and the
/// dependency points the right way: story_forge knows about buffers, buffers
/// know nothing about stories.
class StoryForgeDisposalListener implements BufferDisposalListener {
  const StoryForgeDisposalListener(this._forge);

  final StoryForgeRepository _forge;

  @override
  Future<void> onBuffersDeleted(List<String> noteIds) async {
    await _forge.purgeStories(noteIds);
  }
}
