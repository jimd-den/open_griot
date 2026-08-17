import 'package:equatable/equatable.dart';

/// How an entry came to exist. There is no third kind: everything in the wiki
/// was once a question somebody asked.
enum WikiEntryKind {
  soloMainframe('SOLO MAINFRAME'),
  thinktank('THINKTANK MULTI-AGENT'),
  manual('HAND-WRITTEN');

  const WikiEntryKind(this.badge);

  final String badge;

  static WikiEntryKind fromName(String name) => WikiEntryKind.values.firstWhere(
        (kind) => kind.name == name,
        orElse: () => WikiEntryKind.manual,
      );
}

/// A page of the living wiki, which is also a line of the query history.
///
/// There is no "save" anywhere in GRIOT and no separate chat log: the chain
/// persists the moment it settles, the history card is this object, and
/// tapping that card opens this same object as an editable article. One
/// artifact, two views — which is why [body] is writable and [query] is not.
class WikiEntry extends Equatable {
  const WikiEntry({
    required this.id,
    required this.number,
    required this.title,
    required this.query,
    required this.body,
    required this.kind,
    required this.pins,
    required this.createdAt,
    this.chainId,
    this.edited = false,
  });

  final String id;

  /// The four-digit entry number the header prints: `WIKI ENTRY // #0842`.
  final String number;

  final String title;

  /// What was asked, verbatim. Kept immutable: editing the answer is authoring,
  /// editing the question would be rewriting history.
  final String query;

  /// The article. Starts as the transcript and becomes whatever the user makes
  /// of it.
  final String body;

  final WikiEntryKind kind;

  /// The pins that were attached when the query ran.
  final List<String> pins;

  final DateTime createdAt;

  /// The chain this entry was minted from, when there was one.
  final String? chainId;

  /// True once a human has touched the body. The badge changes to say so —
  /// a transcript and a document a person has worked on are different things.
  final bool edited;

  String get statusBadge => edited ? 'AUTHORED WIKI' : 'HISTORIFIED WIKI';

  /// `#0842 • THINKTANK MULTI-AGENT`
  String get headerLine => '#$number • ${kind.badge}';

  WikiEntry copyWith({
    String? title,
    String? body,
    List<String>? pins,
    bool? edited,
  }) =>
      WikiEntry(
        id: id,
        number: number,
        title: title ?? this.title,
        query: query,
        body: body ?? this.body,
        kind: kind,
        pins: pins ?? this.pins,
        createdAt: createdAt,
        chainId: chainId,
        edited: edited ?? this.edited,
      );

  /// Entry titles are shouted, like every other name in GRIOT, and clipped to
  /// something that fits one line of a history card.
  static String titleFromQuery(String query) {
    final flat = query.replaceAll(RegExp(r'\s+'), ' ').trim().toUpperCase();
    final stripped = flat.replaceAll(RegExp(r'[^A-Z0-9 ]'), '');
    if (stripped.isEmpty) return 'UNTITLED QUERY';
    if (stripped.length <= 34) return stripped;

    // Cut at a word boundary so the title reads as a phrase, not a fragment.
    final cut = stripped.substring(0, 34);
    final lastSpace = cut.lastIndexOf(' ');
    return lastSpace > 12 ? cut.substring(0, lastSpace) : cut;
  }

  @override
  List<Object?> get props =>
      [id, number, title, query, body, kind, pins, createdAt, chainId, edited];
}
