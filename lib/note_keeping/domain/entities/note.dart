import 'package:equatable/equatable.dart';

/// A buffer — a named piece of text the writer owns.
class Note extends Equatable {
  const Note({
    required this.id,
    required this.folderId,
    required this.title,
    required this.body,
    required this.updatedAt,
  });

  final String id;

  /// The folder holding this buffer, or `null` when it sits at home.
  ///
  /// Home is where a thought goes before it has somewhere to belong. Requiring
  /// a folder first is the reason that used to be impossible.
  final String? folderId;

  final String title;
  final String body;
  final DateTime updatedAt;

  bool get isAtHome => folderId == null;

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
