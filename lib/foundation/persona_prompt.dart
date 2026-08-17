/// The user's own default voice, laid in front of a feature's own system
/// prompt.
///
/// Every place GRIOT talks to a model divides its system prompt into two
/// halves: a free voice the user may shape, and a format contract the
/// feature needs in order to parse what comes back (or, for the thinktank,
/// to enforce the no-ghostwriting policy). This is the seam between them —
/// the persona goes first and is entirely optional, the contract after it is
/// neither optional nor touched by what this function does.
///
/// Returns the empty string when there is no persona to add, so a feature
/// with nothing configured reads exactly as it did before this existed.
String personaBlock(String persona) {
  final trimmed = persona.trim();
  if (trimmed.isEmpty) return '';
  return '$trimmed\n\n';
}
