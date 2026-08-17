import 'package:equatable/equatable.dart';

/// A directory in the workspace.
///
/// # Why the root is `null` rather than a folder
///
/// Home could have been modelled as a real folder that everything else hangs
/// off. That would make [parentId] non-nullable and the tree uniform — but it
/// would also mean a row on disk that the writer can never rename, move or
/// delete, and every query would have to remember not to show it.
///
/// A null parent says "this lives at home" without inventing an object to say
/// it about.
class Folder extends Equatable {
  const Folder({
    required this.id,
    required this.parentId,
    required this.name,
    required this.bufferCount,
    required this.folderCount,
  });

  final String id;

  /// The folder this one sits inside, or `null` when it sits at home.
  final String? parentId;

  final String name;

  /// Buffers directly inside — not counting those in subfolders.
  final int bufferCount;

  /// Subfolders directly inside.
  final int folderCount;

  bool get isAtHome => parentId == null;

  /// `03 BUFFERS` / `02 DIRS · 03 BUFFERS` — what the row prints on the right.
  String get contentsLabel {
    final buffers = '${bufferCount.toString().padLeft(2, '0')} BUFFERS';
    if (folderCount == 0) return buffers;
    return '${folderCount.toString().padLeft(2, '0')} DIRS · $buffers';
  }

  Folder copyWith({String? name, int? bufferCount, int? folderCount}) => Folder(
        id: id,
        parentId: parentId,
        name: name ?? this.name,
        bufferCount: bufferCount ?? this.bufferCount,
        folderCount: folderCount ?? this.folderCount,
      );

  @override
  List<Object?> get props => [id, parentId, name, bufferCount, folderCount];
}
