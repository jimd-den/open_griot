import 'package:equatable/equatable.dart';

import '../../../foundation/wiki_link_syntax.dart';

/// The dossier a `[[LINK]]` resolves to.
///
/// # Why there is no `resolved` flag
///
/// A field that could lie is worse than no field. "Unresolved" is not a state
/// an entity can be in — it is the absence of one: [[EMERGENCY_VENT]] is
/// unresolved exactly because no [WikiEntity] with that key exists yet.
/// [[LivingWikiRepository.findEntity]] returning `null` *is* the unresolved
/// state, so nothing here needs to restate it.
class WikiEntity extends Equatable {
  const WikiEntity({
    required this.id,
    required this.label,
    required this.category,
    required this.summary,
    required this.crossRefs,
    this.socraticPrompt,
  });

  final String id;

  /// The `[[LABEL]]` this dossier answers, as first written. Lookups key on
  /// [key], not on this field or on [id] — an entity is found by what it is
  /// called, and two different spellings of the same call should find it.
  final String label;

  final String category;
  final String summary;

  /// Other entities this one's dossier mentions by name — not necessarily
  /// resolved yet themselves.
  final List<String> crossRefs;

  /// A provocation grown from this entity's own dossier, the same idea as the
  /// thinktank's mainframe probe applied to a noun instead of a query.
  final String? socraticPrompt;

  String get key => linkKey(label);

  WikiEntity copyWith({
    String? category,
    String? summary,
    List<String>? crossRefs,
    String? socraticPrompt,
  }) =>
      WikiEntity(
        id: id,
        label: label,
        category: category ?? this.category,
        summary: summary ?? this.summary,
        crossRefs: crossRefs ?? this.crossRefs,
        socraticPrompt: socraticPrompt ?? this.socraticPrompt,
      );

  @override
  List<Object?> get props =>
      [id, label, category, summary, crossRefs, socraticPrompt];
}
