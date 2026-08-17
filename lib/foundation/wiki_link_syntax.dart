/// `[[DOUBLE_BRACKETED]]` is GRIOT's one linking syntax, and it means the same
/// thing everywhere: in a note buffer it points at another buffer, in a wiki
/// article it points at an entity. The scanner lives here, in foundation, so
/// the two features that read it cannot drift apart on what counts as a link.
library;

/// Where a link sits in the text it was found in. The offsets are what a
/// renderer needs to slice the surrounding prose without re-scanning.
typedef LinkSpan = ({String label, int start, int end});

/// Finds every `[[label]]` in [body], in the order they appear.
///
/// A link never spans a newline: an unclosed `[[` is a typo, and eating the
/// rest of the document because of one would be worse than ignoring it.
/// Empty and whitespace-only labels are skipped for the same reason — there is
/// nothing they could resolve to.
List<LinkSpan> findLinkSpans(String body) {
  final pattern = RegExp(r'\[\[([^\[\]\n]+)\]\]');
  return [
    for (final match in pattern.allMatches(body))
      if (match.group(1)!.trim().isNotEmpty)
        (label: match.group(1)!.trim(), start: match.start, end: match.end),
  ];
}

/// The key two labels must share to be considered the same target.
///
/// Case and internal spacing are noise a writer should not have to think
/// about: `[[Neural Core]]`, `[[neural  core]]` and `[[NEURAL_CORE]]` are one
/// concept.
String linkKey(String label) =>
    label.trim().toUpperCase().replaceAll(RegExp(r'[\s_]+'), ' ');
