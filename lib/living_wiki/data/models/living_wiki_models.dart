import '../../domain/entities/wiki_entity.dart';
import '../../domain/entities/wiki_entry.dart';

class WikiEntryModel {
  const WikiEntryModel({
    required this.id,
    required this.number,
    required this.title,
    required this.query,
    required this.body,
    required this.kind,
    required this.pins,
    required this.createdAtMillis,
    required this.chainId,
    required this.edited,
  });

  final String id;
  final String number;
  final String title;
  final String query;
  final String body;
  final String kind;
  final List<String> pins;
  final int createdAtMillis;
  final String? chainId;
  final bool edited;

  factory WikiEntryModel.fromJson(Map<String, dynamic> json) =>
      WikiEntryModel(
        id: json['id'] as String,
        number: json['number'] as String? ?? '0000',
        title: json['title'] as String? ?? 'UNTITLED',
        query: json['query'] as String? ?? '',
        body: json['body'] as String? ?? '',
        kind: json['kind'] as String? ?? WikiEntryKind.manual.name,
        pins: [
          for (final pin in (json['pins'] as List? ?? const []))
            if (pin is String) pin,
        ],
        createdAtMillis: json['createdAt'] as int? ?? 0,
        chainId: json['chainId'] as String?,
        edited: json['edited'] as bool? ?? false,
      );

  factory WikiEntryModel.fromEntity(WikiEntry entry) => WikiEntryModel(
        id: entry.id,
        number: entry.number,
        title: entry.title,
        query: entry.query,
        body: entry.body,
        kind: entry.kind.name,
        pins: entry.pins,
        createdAtMillis: entry.createdAt.millisecondsSinceEpoch,
        chainId: entry.chainId,
        edited: entry.edited,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'number': number,
        'title': title,
        'query': query,
        'body': body,
        'kind': kind,
        'pins': pins,
        'createdAt': createdAtMillis,
        'chainId': chainId,
        'edited': edited,
      };

  WikiEntry toEntity() => WikiEntry(
        id: id,
        number: number,
        title: title,
        query: query,
        body: body,
        kind: WikiEntryKind.fromName(kind),
        pins: List.unmodifiable(pins),
        createdAt: DateTime.fromMillisecondsSinceEpoch(createdAtMillis),
        chainId: chainId,
        edited: edited,
      );
}

class WikiEntityModel {
  const WikiEntityModel({
    required this.id,
    required this.label,
    required this.category,
    required this.summary,
    required this.crossRefs,
    required this.socraticPrompt,
  });

  final String id;
  final String label;
  final String category;
  final String summary;
  final List<String> crossRefs;
  final String? socraticPrompt;

  factory WikiEntityModel.fromJson(Map<String, dynamic> json) =>
      WikiEntityModel(
        id: json['id'] as String,
        label: json['label'] as String? ?? '',
        category: json['category'] as String? ?? 'UNKNOWN',
        summary: json['summary'] as String? ?? '',
        crossRefs: [
          for (final ref in (json['crossRefs'] as List? ?? const []))
            if (ref is String) ref,
        ],
        socraticPrompt: json['socraticPrompt'] as String?,
      );

  factory WikiEntityModel.fromEntity(WikiEntity entity) => WikiEntityModel(
        id: entity.id,
        label: entity.label,
        category: entity.category,
        summary: entity.summary,
        crossRefs: entity.crossRefs,
        socraticPrompt: entity.socraticPrompt,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'label': label,
        'category': category,
        'summary': summary,
        'crossRefs': crossRefs,
        'socraticPrompt': socraticPrompt,
      };

  WikiEntity toEntity() => WikiEntity(
        id: id,
        label: label,
        category: category,
        summary: summary,
        crossRefs: List.unmodifiable(crossRefs),
        socraticPrompt: socraticPrompt,
      );
}
