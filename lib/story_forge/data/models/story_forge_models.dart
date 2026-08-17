import '../../domain/entities/beat_stage.dart';
import '../../domain/entities/chapter.dart';
import '../../domain/entities/provocation.dart';
import '../../domain/entities/story_beat.dart';
import '../../domain/entities/visual_artifact.dart';
import '../../domain/policy/story_action.dart';

/// The four row shapes the story forge keeps on disk.
///
/// Gathered in one file because they are one schema: nothing reads a beat
/// without its chapter, or an artifact without the beat it is pinned to, and
/// four files of thirty lines each would only obscure that.

class ChapterModel {
  const ChapterModel({
    required this.id,
    required this.storyId,
    required this.ordinal,
    required this.title,
  });

  final String id;
  final String storyId;
  final int ordinal;
  final String title;

  factory ChapterModel.fromJson(Map<String, dynamic> json) => ChapterModel(
        id: json['id'] as String,
        storyId: json['storyId'] as String,
        ordinal: json['ordinal'] as int? ?? 1,
        title: json['title'] as String? ?? 'UNTITLED',
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'storyId': storyId,
        'ordinal': ordinal,
        'title': title,
      };

  Chapter toEntity() =>
      Chapter(id: id, storyId: storyId, ordinal: ordinal, title: title);
}

class StoryBeatModel {
  const StoryBeatModel({
    required this.id,
    required this.chapterId,
    required this.ordinal,
    required this.title,
    required this.stage,
    required this.manuscript,
    required this.updatedAtMillis,
  });

  final String id;
  final String chapterId;
  final int ordinal;
  final String title;
  final String stage;
  final String manuscript;
  final int updatedAtMillis;

  factory StoryBeatModel.fromJson(Map<String, dynamic> json) => StoryBeatModel(
        id: json['id'] as String,
        chapterId: json['chapterId'] as String,
        ordinal: json['ordinal'] as int? ?? 1,
        title: json['title'] as String? ?? 'UNTITLED',
        stage: json['stage'] as String? ?? BeatStage.rising.name,
        manuscript: json['manuscript'] as String? ?? '',
        updatedAtMillis: json['updatedAt'] as int? ?? 0,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'chapterId': chapterId,
        'ordinal': ordinal,
        'title': title,
        'stage': stage,
        'manuscript': manuscript,
        'updatedAt': updatedAtMillis,
      };

  StoryBeatModel copyWith({String? manuscript, int? updatedAtMillis}) =>
      StoryBeatModel(
        id: id,
        chapterId: chapterId,
        ordinal: ordinal,
        title: title,
        stage: stage,
        manuscript: manuscript ?? this.manuscript,
        updatedAtMillis: updatedAtMillis ?? this.updatedAtMillis,
      );

  StoryBeat toEntity() => StoryBeat(
        id: id,
        chapterId: chapterId,
        ordinal: ordinal,
        title: title,
        stage: BeatStage.fromName(stage),
        manuscript: manuscript,
        updatedAt: DateTime.fromMillisecondsSinceEpoch(updatedAtMillis),
      );
}

class VisualArtifactModel {
  const VisualArtifactModel({
    required this.id,
    required this.beatId,
    required this.filename,
    required this.path,
    required this.pinnedAtMillis,
  });

  final String id;
  final String beatId;
  final String filename;
  final String path;
  final int pinnedAtMillis;

  factory VisualArtifactModel.fromJson(Map<String, dynamic> json) =>
      VisualArtifactModel(
        id: json['id'] as String,
        beatId: json['beatId'] as String,
        filename: json['filename'] as String? ?? 'UNTITLED',
        path: json['path'] as String? ?? '',
        pinnedAtMillis: json['pinnedAt'] as int? ?? 0,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'beatId': beatId,
        'filename': filename,
        'path': path,
        'pinnedAt': pinnedAtMillis,
      };

  VisualArtifact toEntity() => VisualArtifact(
        id: id,
        beatId: beatId,
        filename: filename,
        path: path,
        pinnedAt: DateTime.fromMillisecondsSinceEpoch(pinnedAtMillis),
      );
}

class ProvocationModel {
  const ProvocationModel({
    required this.id,
    required this.beatId,
    required this.action,
    required this.text,
    required this.askedAtMillis,
  });

  final String id;
  final String beatId;
  final String action;
  final String text;
  final int askedAtMillis;

  factory ProvocationModel.fromJson(Map<String, dynamic> json) =>
      ProvocationModel(
        id: json['id'] as String,
        beatId: json['beatId'] as String,
        action: json['action'] as String? ?? StoryAction.askSensoryQuestion.symbol,
        text: json['text'] as String? ?? '',
        askedAtMillis: json['askedAt'] as int? ?? 0,
      );

  factory ProvocationModel.fromEntity(Provocation provocation) =>
      ProvocationModel(
        id: provocation.id,
        beatId: provocation.beatId,
        action: provocation.action.symbol,
        text: provocation.text,
        askedAtMillis: provocation.askedAt.millisecondsSinceEpoch,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'beatId': beatId,
        'action': action,
        'text': text,
        'askedAt': askedAtMillis,
      };

  /// Returns null for a row naming an action this build no longer knows —
  /// a stored provocation whose clause has been removed from the policy is
  /// not something to resurrect.
  Provocation? toEntity() {
    final resolved = StoryAction.bySymbol(action);
    if (resolved == null || text.isEmpty) return null;
    return Provocation(
      id: id,
      beatId: beatId,
      action: resolved,
      text: text,
      askedAt: DateTime.fromMillisecondsSinceEpoch(askedAtMillis),
    );
  }
}
