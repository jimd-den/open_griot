import 'package:flutter_test/flutter_test.dart';
import 'package:open_griot/foundation/result.dart';
import 'package:open_griot/note_keeping/data/datasources/note_keeping_local_data_source.dart';
import 'package:open_griot/note_keeping/data/repositories/note_keeping_repository_impl.dart';
import 'package:open_griot/note_keeping/domain/entities/folder.dart';
import 'package:open_griot/note_keeping/domain/entities/note.dart';
import 'package:open_griot/note_keeping/domain/repositories/buffer_disposal_listener.dart';
import 'package:open_griot/note_keeping/domain/repositories/note_keeping_repository.dart';
import 'package:open_griot/note_keeping/domain/usecases/create_folder.dart';
import 'package:open_griot/note_keeping/domain/usecases/create_note.dart';
import 'package:open_griot/note_keeping/domain/usecases/delete_buffer.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Remembers what it was told, so the cascade can be checked without a second
/// feature's storage being involved.
class _RecordingListener implements BufferDisposalListener {
  final List<String> heard = [];

  @override
  Future<void> onBuffersDeleted(List<String> noteIds) async {
    heard.addAll(noteIds);
  }
}

/// Fails every time. Used to check that a broken listener cannot resurrect a
/// buffer that has already gone.
class _BrokenListener implements BufferDisposalListener {
  @override
  Future<void> onBuffersDeleted(List<String> noteIds) async {
    throw StateError('listener exploded');
  }
}

void main() {
  late NoteKeepingRepository repository;
  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    repository = NoteKeepingRepositoryImpl(
      SharedPrefsNoteKeepingDataSource(prefs),
    );
  });

  Future<Folder> folder(String name, {String? parentId}) async =>
      ((await CreateFolder(repository)(
        CreateFolderInput(parentId: parentId, name: name),
      )) as Ok<Folder>)
          .value;

  Future<Note> buffer(String title, {String? folderId}) async =>
      ((await CreateNote(repository)(
        CreateNoteInput(folderId: folderId, title: title),
      )) as Ok<Note>)
          .value;

  Future<List<Folder>> foldersAt(String? parentId) async =>
      ((await repository.loadFolders(parentId)) as Ok<List<Folder>>).value;

  Future<List<Note>> notesAt(String? folderId) async =>
      ((await repository.loadNotes(folderId)) as Ok<List<Note>>).value;

  group('the tree', () {
    test('a buffer can live at home with no folder above it', () async {
      final loose = await buffer('loose thought');

      expect(loose.folderId, isNull);
      expect(loose.isAtHome, isTrue);
      expect(await notesAt(null), [loose]);
    });

    test('folders nest, and a level shows only its own children', () async {
      final drafts = await folder('drafts');
      final chapter = await folder('chapter one', parentId: drafts.id);
      await buffer('outline', folderId: chapter.id);

      expect((await foldersAt(null)).map((f) => f.name), ['DRAFTS']);
      expect((await foldersAt(drafts.id)).map((f) => f.name), ['CHAPTER_ONE']);
      expect((await notesAt(drafts.id)), isEmpty);
      expect((await notesAt(chapter.id)).map((n) => n.title), ['outline']);
    });

    test('a folder row counts its direct children only', () async {
      final drafts = await folder('drafts');
      await folder('a', parentId: drafts.id);
      await folder('b', parentId: drafts.id);
      await buffer('top level', folderId: drafts.id);
      // Buried a level deeper — should not be counted on the drafts row.
      final a = (await foldersAt(drafts.id)).first;
      await buffer('buried', folderId: a.id);

      final row = (await foldersAt(null)).single;
      expect(row.folderCount, 2);
      expect(row.bufferCount, 1);
      expect(row.contentsLabel, '02 DIRS · 01 BUFFERS');
    });

    test('two folders cannot share a name in the same place', () async {
      await folder('drafts');
      final again = await CreateFolder(repository)(
        const CreateFolderInput(parentId: null, name: 'drafts'),
      );
      expect(again, isA<Err<Folder>>());
    });

    test('the same name is fine in two different places', () async {
      final a = await folder('a');
      final b = await folder('b');
      await folder('notes', parentId: a.id);
      final second = await CreateFolder(repository)(
        CreateFolderInput(parentId: b.id, name: 'notes'),
      );
      expect(second, isA<Ok<Folder>>());
    });
  });

  group('inspecting before deleting', () {
    test('counts the whole subtree, not just the top level', () async {
      final root = await folder('root');
      final mid = await folder('mid', parentId: root.id);
      await folder('leaf', parentId: mid.id);
      await buffer('one', folderId: root.id);
      await buffer('two', folderId: mid.id);

      final subtree = ((await repository.inspectFolder(root.id))
              as Ok<FolderSubtree>)
          .value;

      // mid and leaf — root itself is named by the dialog, not counted.
      expect(subtree.folderCount, 2);
      expect(subtree.bufferCount, 2);
      expect(subtree.description, '2 FOLDERS AND 2 BUFFERS');
    });

    test('an empty folder says so', () async {
      final empty = await folder('empty');
      final subtree = ((await repository.inspectFolder(empty.id))
              as Ok<FolderSubtree>)
          .value;
      expect(subtree.isEmpty, isTrue);
      expect(subtree.description, 'NOTHING');
    });
  });

  group('deleting', () {
    test('a folder takes its whole subtree with it', () async {
      final root = await folder('root');
      final mid = await folder('mid', parentId: root.id);
      final doomed = await buffer('doomed', folderId: mid.id);
      final survivor = await buffer('survivor');

      final listener = _RecordingListener();
      final result = await DeleteFolder(repository, [listener])(root.id);

      expect(result, isA<Ok<void>>());
      expect(await foldersAt(null), isEmpty);
      expect(await notesAt(null), [survivor]);
      expect(listener.heard, [doomed.id]);
    });

    test('deleting a buffer announces exactly that buffer', () async {
      await buffer('kept');
      final gone = await buffer('gone');

      final listener = _RecordingListener();
      await DeleteBuffer(repository, [listener])(gone.id);

      expect((await notesAt(null)).map((n) => n.title), ['kept']);
      expect(listener.heard, [gone.id]);
    });

    test('a listener that throws does not undo the deletion', () async {
      final gone = await buffer('gone');
      final other = _RecordingListener();

      final result =
          await DeleteBuffer(repository, [_BrokenListener(), other])(gone.id);

      expect(result, isA<Ok<void>>());
      expect(await notesAt(null), isEmpty);
      // And the listeners after the broken one were still told.
      expect(other.heard, [gone.id]);
    });
  });

  group('migration', () {
    test('reads v1 rows, keeps every buffer where it was, and stamps v2',
        () async {
      // Storage exactly as an older build left it: no parentId anywhere, and
      // no schema key at all.
      SharedPreferences.setMockInitialValues({
        'griot.note_keeping.folders':
            '[{"id":"fld-1","name":"OLD_FOLDER"}]',
        'griot.note_keeping.notes':
            '[{"id":"buf-1","folderId":"fld-1","title":"old","body":"x",'
                '"updatedAt":1}]',
      });
      final old = await SharedPreferences.getInstance();
      final migrated = NoteKeepingRepositoryImpl(
        SharedPrefsNoteKeepingDataSource(old),
      );

      final home =
          ((await migrated.loadFolders(null)) as Ok<List<Folder>>).value;
      expect(home.single.name, 'OLD_FOLDER');
      expect(home.single.parentId, isNull);
      expect(home.single.bufferCount, 1);

      final inside =
          ((await migrated.loadNotes('fld-1')) as Ok<List<Note>>).value;
      expect(inside.single.title, 'old');

      expect(
        old.getInt('griot.note_keeping.schema'),
        SharedPrefsNoteKeepingDataSource.currentSchema,
      );
    });

    test('runs once, however many operations follow', () async {
      await folder('a');
      await folder('b');
      await notesAt(null);
      expect(prefs.getInt('griot.note_keeping.schema'), 2);
      expect(await foldersAt(null), hasLength(2));
    });
  });
}
