import 'package:equatable/equatable.dart';

/// One buffer: a title and a body of raw text the user wrote or imported.
///
/// # Why this is called a buffer everywhere else
///
/// In the interface it is a "buffer" because that is what it behaves like —
/// a working surface you pipe into a program. In the code it stays a `Note`,
/// because that is the plain word for the thing itself.
///
/// Notice what is absent: nothing here knows about OpenRouter, models or
/// pipes. A note is just text with a name, and it would remain perfectly
/// meaningful if the LLM half of the app were deleted tomorrow.
class Note extends Equatable {
  const Note({
    required this.id,
    required this.folderId,
    required this.title,
    required this.body,
    required this.updatedAt,
  });

  final String id;

  /// Which shelf this buffer sits on.
  final String folderId;

  final String title;

  /// The raw source text. This is the material the pipeline consumes.
  final String body;

  /// Used to sort the buffer list so the thing you were last working on is
  /// the thing you see first — the only ordering that needs no explanation.
  final DateTime updatedAt;

  Note copyWith({String? title, String? body, DateTime? updatedAt}) => Note(
        id: id,
        folderId: folderId,
        title: title ?? this.title,
        body: body ?? this.body,
        updatedAt: updatedAt ?? this.updatedAt,
      );

  @override
  List<Object?> get props => [id, folderId, title, body, updatedAt];
}
