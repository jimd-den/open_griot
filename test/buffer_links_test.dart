import 'package:flutter_test/flutter_test.dart';
import 'package:open_griot/foundation/result.dart';
import 'package:open_griot/note_keeping/data/datasources/note_keeping_local_data_source.dart';
import 'package:open_griot/note_keeping/data/repositories/note_keeping_repository_impl.dart';
import 'package:open_griot/note_keeping/domain/entities/buffer_link.dart';
import 'package:open_griot/note_keeping/domain/repositories/note_keeping_repository.dart';
import 'package:open_griot/note_keeping/domain/usecases/create_folder.dart';
import 'package:open_griot/note_keeping/domain/usecases/create_note.dart';
import 'package:open_griot/note_keeping/domain/usecases/resolve_buffer_links.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late NoteKeepingRepository repository;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    repository = NoteKeepingRepositoryImpl(
      SharedPrefsNoteKeepingDataSource(prefs),
    );
  });

  Future<String> makeBuffer(String title, {String? folderId}) async {
    final created = await CreateNote(repository)(
      CreateNoteInput(folderId: folderId, title: title),
    );
    return (created as Ok).value.id;
  }

  group('finding links in text', () {
    test('finds each [[link]] with its position', () {
      final spans = findLinkSpans('see [[alpha]] and also [[beta]].');
      expect(spans.map((s) => s.label), ['alpha', 'beta']);
      expect(spans.first.start, 4);
    });

    test('ignores an unclosed bracket rather than eating the rest', () {
      expect(findLinkSpans('a [[never closed, and more text'), isEmpty);
    });

    test('ignores empty and whitespace-only links', () {
      expect(findLinkSpans('[[]] and [[   ]]'), isEmpty);
    });

    test('does not span a newline', () {
      expect(findLinkSpans('[[start\nend]]'), isEmpty);
    });
  });

  group('resolving links against the workspace', () {
    test('matches a buffer by name, ignoring case and spacing', () async {
      final targetId = await makeBuffer('Spaced Repetition');

      final resolved = await ResolveBufferLinks(repository)(
        'as covered in [[spaced   repetition]].',
      );

      final links = (resolved as Ok<List<BufferLink>>).value;
      expect(links, hasLength(1));
      expect(links.single.targetId, targetId);
      expect(links.single.isResolved, isTrue);
    });

    test('leaves a link to a buffer that does not exist unresolved', () async {
      final resolved =
          await ResolveBufferLinks(repository)('see [[not written yet]]');

      final links = (resolved as Ok<List<BufferLink>>).value;
      expect(links.single.isResolved, isFalse);
      expect(links.single.label, 'not written yet');
    });

    test('resolves across folders — a link does not care where it lives',
        () async {
      final folder = await CreateFolder(repository)(
        const CreateFolderInput(parentId: null, name: 'research'),
      );
      final targetId =
          await makeBuffer('deep note', folderId: (folder as Ok).value.id);

      final resolved =
          await ResolveBufferLinks(repository)('pointing at [[deep note]]');

      expect((resolved as Ok<List<BufferLink>>).value.single.targetId,
          targetId);
    });

    test('text with no links costs no lookup and returns nothing', () async {
      final resolved = await ResolveBufferLinks(repository)('plain prose');
      expect((resolved as Ok<List<BufferLink>>).value, isEmpty);
    });
  });
}
