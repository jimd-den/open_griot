import '../../domain/entities/folder.dart';

/// # Why a second, near-identical Folder exists
///
/// The [Folder] in the domain layer is what the app *means* by a folder. This
/// one is what a folder *looks like on disk* — a bag of plain values that can
/// survive being written out as text and read back later.
///
/// Keeping them apart means a change to the storage format cannot ripple into
/// the rest of the app, and the domain never has to carry knowledge of
/// encoding around with it. The translation happens here and nowhere else.
class FolderModel {
  const FolderModel({required this.id, required this.name});

  final String id;
  final String name;

  factory FolderModel.fromJson(Map<String, dynamic> json) => FolderModel(
        id: json['id'] as String,
        name: json['name'] as String,
      );

  Map<String, dynamic> toJson() => {'id': id, 'name': name};

  /// Note that the stored record has no buffer count. A count written to disk
  /// would be a second copy of a fact the buffers themselves already know,
  /// and two copies of a fact eventually disagree. It is tallied at read time
  /// instead, and handed to the domain here.
  Folder toEntity({required int bufferCount}) =>
      Folder(id: id, name: name, bufferCount: bufferCount);
}
