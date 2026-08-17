import 'package:equatable/equatable.dart';

/// One chapter of a story.
///
/// A story is identified by the buffer it grew out of — [storyId] is a
/// `Note.id` — so opening the story forge from a buffer lands on that buffer's
/// chapters rather than a separate, parallel library the writer has to keep in
/// sync by hand.
class Chapter extends Equatable {
  const Chapter({
    required this.id,
    required this.storyId,
    required this.ordinal,
    required this.title,
  });

  final String id;
  final String storyId;

  /// 1-based position in the book.
  final int ordinal;

  final String title;

  /// `CH.03` — the form used in the tab bar and the status line.
  String get tabLabel => 'CH.${ordinal.toString().padLeft(2, '0')}';

  Chapter copyWith({int? ordinal, String? title}) => Chapter(
        id: id,
        storyId: storyId,
        ordinal: ordinal ?? this.ordinal,
        title: title ?? this.title,
      );

  @override
  List<Object?> get props => [id, storyId, ordinal, title];
}
