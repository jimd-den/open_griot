import 'package:equatable/equatable.dart';

/// The `[[...]]` scanner itself lives in foundation, because the living wiki
/// reads the same syntax. It is re-exported here so callers that only care
/// about buffers keep a single import.
export '../../../foundation/wiki_link_syntax.dart' show LinkSpan, findLinkSpans;

/// A `[[wiki link]]` found in a buffer body, after it has been looked up.
class BufferLink extends Equatable {
  const BufferLink({
    required this.label,
    required this.targetId,
    required this.start,
    required this.end,
  });

  /// The text between the brackets, as the author typed it.
  final String label;

  /// The buffer this link points at, or null when nothing by that name exists
  /// yet. Unresolved is a normal state — writing a link is how you decide the
  /// buffer should exist.
  final String? targetId;

  final int start;
  final int end;

  bool get isResolved => targetId != null;

  @override
  List<Object?> get props => [label, targetId, start, end];
}
