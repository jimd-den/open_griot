import 'scheme_value.dart';

/// Turns source text into [SchemeValue] trees.
///
/// # Why there is no separate lexer class
///
/// S-expressions have no operator precedence, no statement terminators and no
/// keywords — the grammar is "atom, or parenthesised sequence of forms". A
/// tokeniser and a parser for that end up walking the same string with the
/// same rules, so they are one pass here.
abstract final class SchemeReader {
  /// Reads every top-level form in [source].
  ///
  /// A policy file holds several definitions followed by the policy itself, so
  /// the common case really is a list of forms rather than a single one.
  static List<SchemeValue> readAll(String source) {
    final tokens = _tokenize(source);
    final forms = <SchemeValue>[];
    var cursor = 0;
    while (cursor < tokens.length) {
      final (value, next) = _readForm(tokens, cursor);
      forms.add(value);
      cursor = next;
    }
    return forms;
  }

  /// Reads exactly one form, rejecting anything trailing.
  static SchemeValue read(String source) {
    final forms = readAll(source);
    if (forms.length != 1) {
      throw SchemeError('Expected one form, read ${forms.length}.');
    }
    return forms.single;
  }

  static List<String> _tokenize(String source) {
    final tokens = <String>[];
    var i = 0;
    while (i < source.length) {
      final ch = source[i];

      if (ch == ';') {
        while (i < source.length && source[i] != '\n') {
          i++;
        }
        continue;
      }

      if (ch.trim().isEmpty) {
        i++;
        continue;
      }

      if (ch == '(' || ch == ')' || ch == "'") {
        tokens.add(ch);
        i++;
        continue;
      }

      if (ch == '"') {
        final buffer = StringBuffer('"');
        i++;
        while (true) {
          if (i >= source.length) {
            throw const SchemeError('Unterminated string literal.');
          }
          final c = source[i];
          if (c == r'\' && i + 1 < source.length) {
            buffer.write(switch (source[i + 1]) {
              'n' => '\n',
              't' => '\t',
              final other => other,
            });
            i += 2;
            continue;
          }
          i++;
          if (c == '"') break;
          buffer.write(c);
        }
        buffer.write('"');
        tokens.add(buffer.toString());
        continue;
      }

      final start = i;
      while (i < source.length &&
          source[i].trim().isNotEmpty &&
          !'()"\';'.contains(source[i])) {
        i++;
      }
      tokens.add(source.substring(start, i));
    }
    return tokens;
  }

  static (SchemeValue, int) _readForm(List<String> tokens, int cursor) {
    if (cursor >= tokens.length) {
      throw const SchemeError('Unexpected end of input.');
    }

    final token = tokens[cursor];

    if (token == "'") {
      final (quoted, next) = _readForm(tokens, cursor + 1);
      return (
        SchemeList([const SchemeSymbol('quote'), quoted]),
        next,
      );
    }

    if (token == ')') {
      throw const SchemeError('Unbalanced ")".');
    }

    if (token == '(') {
      final items = <SchemeValue>[];
      var i = cursor + 1;
      while (true) {
        if (i >= tokens.length) {
          throw const SchemeError('Unbalanced "(" — form never closes.');
        }
        if (tokens[i] == ')') return (SchemeList(items), i + 1);
        final (value, next) = _readForm(tokens, i);
        items.add(value);
        i = next;
      }
    }

    return (_atom(token), cursor + 1);
  }

  static SchemeValue _atom(String token) {
    if (token.startsWith('"') && token.endsWith('"') && token.length >= 2) {
      return SchemeString(token.substring(1, token.length - 1));
    }
    if (token == '#t') return SchemeBool.t;
    if (token == '#f') return SchemeBool.f;
    final number = double.tryParse(token);
    if (number != null) return SchemeNumber(number);
    return SchemeSymbol(token);
  }
}
