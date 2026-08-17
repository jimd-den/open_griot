import '../../domain/entities/folder.dart';

class FolderModel {
  const FolderModel({
    required this.id,
    required this.parentId,
    required this.name,
  });

  final String id;
  final String? parentId;
  final String name;

  factory FolderModel.fromJson(Map<String, dynamic> json) => FolderModel(
        id: json['id'] as String,
        // Absent and explicit-null mean the same thing — at home. Rows written
        // before folders could nest decode correctly through this path.
        parentId: json['parentId'] as String?,
        name: json['name'] as String,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'parentId': parentId,
        'name': name,
      };

  FolderModel copyWith({String? parentId}) =>
      FolderModel(id: id, parentId: parentId ?? this.parentId, name: name);

  Folder toEntity({required int bufferCount, required int folderCount}) =>
      Folder(
        id: id,
        parentId: parentId,
        name: name,
        bufferCount: bufferCount,
        folderCount: folderCount,
      );
}
