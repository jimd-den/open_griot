import 'debate_action.dart';

/// The second line of defence, after the model's own label.
///
/// The policy engine judges the action a segment *claims* to be. That is
/// enough only if the claim is honest, so this sieve re-reads the text and
/// downgrades segments that are plainly not what they say they are.
///
/// What it deliberately does **not** do is try to recognise good prose. Every
/// rule here is a positive signal of manuscript continuation, chosen because
/// it almost never fires on genuine analysis. Analysis that survives the
/// sieve still has to be labelled with a permitted action to be shown at all,
/// and an unrecognised label is already treated as prose — so the sieve can
/// afford to be narrow rather than nervous.
abstract final class ProseSieve {
  /// Words that open a sentence only when it is continuing an earlier one.
  static const Set<String> _continuationOpeners = {
    'and', 'but', 'then', 'so', 'yet', 'because', 'until', 'while',
  };

  /// Marks that open a line of spoken dialogue.
  static const List<String> _dialogueMarks = ['"', '“', '—', '–'];

  /// The label the model gave, corrected by what the text actually is.
  ///
  /// [manuscript] is the user's own buffer when one is in context; a segment
  /// that repeats a long run of it verbatim is finishing the user's sentence
  /// for them, whatever it calls that.
  static DebateAction reclassify(
    DebateAction declared,
    String text, {
    String manuscript = '',
  }) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return declared;

    if (_hasDialogueLine(trimmed)) return DebateAction.continueUserManuscript;
    if (_continuesManuscript(trimmed, manuscript)) {
      return DebateAction.continueUserManuscript;
    }
    if (_opensAsContinuation(trimmed)) {
      return DebateAction.continueUserManuscript;
    }

    return declared;
  }

  /// A line of quoted speech is scene writing. No analysis of a debate needs
  /// to open a line with a quotation mark or an em dash.
  static bool _hasDialogueLine(String text) {
    for (final line in text.split('\n')) {
      final start = line.trimLeft();
      if (start.isEmpty) continue;
      for (final mark in _dialogueMarks) {
        if (start.startsWith(mark)) return true;
      }
    }
    return false;
  }

  /// Picking up mid-sentence — a lowercase opening, or a conjunction — is how
  /// a completion engine behaves, not how a panelist answers a question.
  static bool _opensAsContinuation(String text) {
    final first = RegExp(r'^[A-Za-z]+').firstMatch(text)?.group(0);
    if (first == null) {
      // Opens with punctuation or an ellipsis: also a continuation.
      return text.startsWith('...') || text.startsWith('…');
    }
    if (_continuationOpeners.contains(first.toLowerCase())) return true;
    return first[0].toLowerCase() == first[0];
  }

  /// Eight consecutive words shared verbatim with the user's buffer is not
  /// citation, it is transcription — and what follows it is the continuation.
  static bool _continuesManuscript(String text, String manuscript) {
    if (manuscript.trim().isEmpty) return false;

    final source = _words(manuscript);
    if (source.length < 8) return false;
    final candidate = _words(text);
    if (candidate.length < 8) return false;

    final runs = <String>{
      for (var i = 0; i + 8 <= source.length; i++)
        source.sublist(i, i + 8).join(' '),
    };

    for (var i = 0; i + 8 <= candidate.length; i++) {
      if (runs.contains(candidate.sublist(i, i + 8).join(' '))) return true;
    }
    return false;
  }

  static List<String> _words(String text) => text
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
      .split(RegExp(r'\s+'))
      .where((word) => word.isNotEmpty)
      .toList(growable: false);
}
