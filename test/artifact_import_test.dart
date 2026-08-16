import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:open_griot/artifact_import/data/datasources/file_picker_artifact_data_source.dart';
import 'package:open_griot/artifact_import/data/repositories/artifact_repository_impl.dart';
import 'package:open_griot/foundation/failure.dart';
import 'package:open_griot/foundation/result.dart';

/// Stands in for the operating system's file browser.
class _FakePicker implements ArtifactPickerDataSource {
  _FakePicker(this.answer);

  final PickedFile? answer;

  @override
  Future<PickedFile?> pick() async => answer;
}

PickedFile _file(String name, String contents) => PickedFile(
      name: name,
      bytes: Uint8List.fromList(utf8.encode(contents)),
    );

void main() {
  test('reads a chosen text file into an artifact', () async {
    final repository = ArtifactRepositoryImpl(
      _FakePicker(_file('notes.md', '# Jazz harmony\nTritone substitution.')),
    );

    final result = await repository.pickTextArtifact();
    final artifact = (result as Ok).value!;

    expect(artifact.name, 'notes.md');
    expect(artifact.text, contains('Tritone substitution'));
  });

  test('treats a cancelled picker as success with nothing', () async {
    final repository = ArtifactRepositoryImpl(_FakePicker(null));

    final result = await repository.pickTextArtifact();

    expect(result, isA<Ok>());
    expect((result as Ok).value, isNull);
  });

  test('refuses a file with no readable text in it', () async {
    final repository = ArtifactRepositoryImpl(_FakePicker(_file('blank', '  ')));

    final result = await repository.pickTextArtifact();

    expect((result as Err).failure, isA<StorageFailure>());
  });

  test('refuses a file too large to pipe', () async {
    final repository = ArtifactRepositoryImpl(
      _FakePicker(_file('dump.log', 'x' * 400001)),
    );

    final result = await repository.pickTextArtifact();

    expect((result as Err).failure.message, contains('too large'));
  });

  test('survives a byte that is not valid text', () async {
    final repository = ArtifactRepositoryImpl(
      _FakePicker(
        PickedFile(
          name: 'mangled.txt',
          bytes: Uint8List.fromList([...utf8.encode('hello'), 0xFF]),
        ),
      ),
    );

    final result = await repository.pickTextArtifact();

    // The bad byte becomes a replacement mark; the real words still arrive.
    expect((result as Ok).value!.text, startsWith('hello'));
  });
}
