import 'package:file_picker/file_picker.dart';

/// A file the writer chose, identified by where it is rather than by content.
class PickedReference {
  const PickedReference({required this.name, required this.uri});

  final String name;
  final String uri;
}

abstract interface class PhotoPickerDataSource {
  Future<PickedReference?> pickImage();
}

class FilePickerPhotoDataSource implements PhotoPickerDataSource {
  const FilePickerPhotoDataSource();

  @override
  Future<PickedReference?> pickImage() async {
    final file = await FilePicker.pickFile(
      dialogTitle: 'LINK PHOTO',
      type: FileType.image,
    );
    if (file == null) return null;

    // The URI, not the path. `PlatformFile.path` is null whenever the file is
    // not on local disk — a blob on the web, a provider-backed document on
    // Android — and a shelf that silently dropped those would be a shelf that
    // works differently per platform.
    return PickedReference(name: file.name, uri: file.uri.toString());
  }
}
