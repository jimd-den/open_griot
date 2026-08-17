import 'dart:math';

import '../../../foundation/failure.dart';
import '../../../foundation/result.dart';
import '../../../foundation/wiki_link_syntax.dart';
import '../../domain/entities/wiki_entity.dart';
import '../../domain/entities/wiki_entry.dart';
import '../../domain/repositories/living_wiki_repository.dart';
import '../datasources/living_wiki_local_data_source.dart';
import '../models/living_wiki_models.dart';

class LivingWikiRepositoryImpl implements LivingWikiRepository {
  LivingWikiRepositoryImpl(this._local);

  final LivingWikiLocalDataSource _local;
  final Random _random = Random();

  /// History is a wiki, not a disk-filling log: the oldest article falls off
  /// rather than the newest failing to save.
  static const int entryCeiling = 500;

  Future<Result<T>> _guard<T>(Future<T> Function() body) async {
    try {
      return Ok(await body());
    } catch (error) {
      return Err(StorageFailure('Living wiki storage failed ($error).'));
    }
  }

  @override
  Future<Result<List<WikiEntry>>> loadEntries() => _guard(() async {
        final rows = await _local.readEntries();
        final entries = rows.map((row) => row.toEntity()).toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
        return List<WikiEntry>.unmodifiable(entries);
      });

  @override
  Future<Result<WikiEntry>> createEntry({
    required String query,
    required String body,
    required WikiEntryKind kind,
    required List<String> pins,
    String? chainId,
  }) =>
      _guard(() async {
        final rows = [...await _local.readEntries()];

        final entry = WikiEntry(
          id: _newId('ent'),
          // Sequential and four digits wide, per the SRD's `#0842` header —
          // the count of what already exists is the honest source for it.
          number: (rows.length + 1).toString().padLeft(4, '0'),
          title: WikiEntry.titleFromQuery(query),
          query: query,
          body: body,
          kind: kind,
          pins: List.unmodifiable(pins),
          createdAt: DateTime.now(),
          chainId: chainId,
        );

        rows.add(WikiEntryModel.fromEntity(entry));
        final kept = rows.length <= entryCeiling
            ? rows
            : rows.sublist(rows.length - entryCeiling);

        await _local.writeEntries(kept);
        return entry;
      });

  @override
  Future<Result<WikiEntry>> saveEntry(WikiEntry entry) => _guard(() async {
        final rows = [...await _local.readEntries()];
        final at = rows.indexWhere((row) => row.id == entry.id);
        final row = WikiEntryModel.fromEntity(entry);

        if (at == -1) {
          rows.add(row);
        } else {
          rows[at] = row;
        }

        await _local.writeEntries(rows);
        return entry;
      });

  @override
  Future<Result<WikiEntity?>> findEntity(String label) => _guard(() async {
        final key = linkKey(label);
        final rows = await _local.readEntities();
        for (final row in rows) {
          if (linkKey(row.label) == key) return row.toEntity();
        }
        return null;
      });

  @override
  Future<Result<WikiEntity>> saveEntity(WikiEntity entity) => _guard(() async {
        final rows = [...await _local.readEntities()];
        final key = entity.key;
        final at = rows.indexWhere((row) => linkKey(row.label) == key);
        final row = WikiEntityModel.fromEntity(entity);

        if (at == -1) {
          rows.add(row);
        } else {
          rows[at] = row;
        }

        await _local.writeEntities(rows);
        return entity;
      });

  String _newId(String prefix) {
    final stamp = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
    final salt = _random.nextInt(0xFFFF).toRadixString(36).padLeft(4, '0');
    return '$prefix-$stamp-$salt';
  }
}
