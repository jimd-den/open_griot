/// Told when buffers stop existing.
///
/// # Why deletion is announced rather than performed
///
/// A deleted buffer leaves debris in other features — the story forge keeps
/// chapters, beats, artifacts and provocations keyed to a buffer's id, and
/// none of that should outlive it.
///
/// note_keeping cannot call into those features without depending on them,
/// which would invert the layering and make it impossible to build a workspace
/// without a story forge attached. So it publishes the fact and lets whoever
/// cares subscribe. Adding a fifth feature with its own per-buffer data means
/// registering another listener, and changing nothing here.
abstract interface class BufferDisposalListener {
  Future<void> onBuffersDeleted(List<String> noteIds);
}
