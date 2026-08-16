import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

/// What came back from the operating system's file browser: a name and the
/// file's raw bytes.
class PickedFile {
  const PickedFile({required this.name, required this.bytes});

  final String name;
  final Uint8List bytes;
}

/// # Why this asks for bytes rather than a path
///
/// On a phone, a "file" chosen from cloud storage may have no path on this
/// device at all, and in a browser there are no paths whatsoever. Asking for
/// the contents directly is the one request that means the same thing
/// everywhere the app can run.
abstract interface class ArtifactPickerDataSource {
  /// Returns null when the user closed the browser without choosing.
  Future<PickedFile?> pick();
}

class FilePickerArtifactDataSource implements ArtifactPickerDataSource {
  const FilePickerArtifactDataSource();

  @override
  Future<PickedFile?> pick() async {
    // One file at a time. Merging several artifacts into one buffer is a
    // different idea, and a picker that quietly allows it would produce a
    // result the rest of the app has no way to describe.
    final file = await FilePicker.pickFile(
      dialogTitle: 'IMPORT ARTIFACT',
      type: FileType.any,
    );

    if (file == null) return null;

    // Reading the contents rather than the path is what keeps this working
    // identically on a phone, a desktop and in a browser.
    return PickedFile(name: file.name, bytes: await file.readAsBytes());
  }
}

/// Turns bytes into text without insisting the file was well-formed.
///
/// # Why a lenient decode
///
/// Notes accumulate from everywhere — an old export, a copy-pasted transcript
/// with a stray byte in it. Refusing the whole file over one malformed
/// character would be pedantry; the offending byte becomes a replacement mark
/// and the other ten thousand words arrive intact.
String decodeArtifactText(Uint8List bytes) =>
    const Utf8Decoder(allowMalformed: true).convert(bytes);
