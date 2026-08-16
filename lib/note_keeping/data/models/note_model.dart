import '../../domain/entities/note.dart';

/// The on-disk shape of a buffer. See [FolderModel] for why this twin exists.
class NoteModel {
  const NoteModel({
    required this.id,
    required this.folderId,
    required this.title,
    required this.body,
    required this.updatedAtMillis,
  });

  final String id;
  final String folderId;
  final String title;
  final String body;

  /// Time is stored as a plain count of milliseconds rather than a formatted
  /// date. Formatted dates carry a language and a timezone with them, and
  /// both of those can change between the write and the read.
  final int updatedAtMillis;

  factory NoteModel.fromJson(Map<String, dynamic> json) => NoteModel(
        id: json['id'] as String,
        folderId: json['folderId'] as String,
        title: json['title'] as String,
        body: json['body'] as String? ?? '',
        updatedAtMillis: json['updatedAt'] as int? ?? 0,
      );

  factory NoteModel.fromEntity(Note note) => NoteModel(
        id: note.id,
        folderId: note.folderId,
        title: note.title,
        body: note.body,
        updatedAtMillis: note.updatedAt.millisecondsSinceEpoch,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'folderId': folderId,
        'title': title,
        'body': body,
        'updatedAt': updatedAtMillis,
      };

  Note toEntity() => Note(
        id: id,
        folderId: folderId,
        title: title,
        body: body,
        updatedAt: DateTime.fromMillisecondsSinceEpoch(updatedAtMillis),
      );
}
