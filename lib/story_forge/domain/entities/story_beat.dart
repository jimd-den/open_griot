import 'package:equatable/equatable.dart';

import 'beat_stage.dart';

/// A single beat, and the prose the author has written for it.
///
/// # Why the manuscript hangs off the beat
///
/// The alternative is one long document with beats as markers into it. That
/// reads better as a finished book, but it makes the central gesture of this
/// screen — tap a beat, see only that beat — a scroll operation instead of a
/// switch, and it gives the interrogator no natural boundary for "the passage
/// you are stuck on".
class StoryBeat extends Equatable {
  const StoryBeat({
    required this.id,
    required this.chapterId,
    required this.ordinal,
    required this.title,
    required this.stage,
    required this.manuscript,
    required this.updatedAt,
  });

  final String id;
  final String chapterId;

  /// 1-based position within the chapter.
  final int ordinal;

  final String title;
  final BeatStage stage;

  /// The author's words. Nothing else ever writes to this field.
  final String manuscript;

  final DateTime updatedAt;

  /// `01` — the number printed on the beat card.
  String get cardNumber => ordinal.toString().padLeft(2, '0');

  /// `01. BOOT SEQUENCE` — card heading.
  String get cardLabel => '$cardNumber. ${title.toUpperCase()}';

  int get wordCount =>
      manuscript.trim().isEmpty ? 0 : manuscript.trim().split(RegExp(r'\s+')).length;

  StoryBeat copyWith({
    int? ordinal,
    String? title,
    BeatStage? stage,
    String? manuscript,
    DateTime? updatedAt,
  }) =>
      StoryBeat(
        id: id,
        chapterId: chapterId,
        ordinal: ordinal ?? this.ordinal,
        title: title ?? this.title,
        stage: stage ?? this.stage,
        manuscript: manuscript ?? this.manuscript,
        updatedAt: updatedAt ?? this.updatedAt,
      );

  @override
  List<Object?> get props =>
      [id, chapterId, ordinal, title, stage, manuscript, updatedAt];
}
