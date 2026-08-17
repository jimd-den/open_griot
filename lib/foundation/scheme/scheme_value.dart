import 'package:equatable/equatable.dart';

/// Everything the interpreter can hold in a variable.
///
/// # Why lists instead of cons pairs
///
/// Real Scheme builds every list out of pairs, and `(a b c)` is only ever
/// shorthand for `(a . (b . (c . ())))`. That machinery earns its keep when a
/// program mutates structure or builds improper lists.
///
/// Nothing here does either. The policies this interpreter runs are read once
/// and evaluated once, so a list is modelled as a list — and `car`/`cdr`/`cons`
/// are implemented on top of that instead of the other way around. The cost is
/// that dotted pairs are not expressible; the saving is that the whole
/// evaluator fits in one readable file.
sealed class SchemeValue extends Equatable {
  const SchemeValue();

  /// How the value prints inside an error message or a `display` call.
  String get display;

  /// Scheme's notion of truth: everything except `#f` counts as true.
  bool get isTruthy => switch (this) {
        SchemeBool(:final value) => value,
        _ => true,
      };

  @override
  String toString() => display;
}

final class SchemeSymbol extends SchemeValue {
  const SchemeSymbol(this.name);

  final String name;

  @override
  String get display => name;

  @override
  List<Object?> get props => [name];
}

final class SchemeString extends SchemeValue {
  const SchemeString(this.value);

  final String value;

  @override
  String get display => '"$value"';

  @override
  List<Object?> get props => [value];
}

final class SchemeNumber extends SchemeValue {
  const SchemeNumber(this.value);

  final double value;

  @override
  String get display {
    if (value == value.roundToDouble() && value.abs() < 1e15) {
      return value.toInt().toString();
    }
    return value.toString();
  }

  @override
  List<Object?> get props => [value];
}

final class SchemeBool extends SchemeValue {
  const SchemeBool(this.value);

  static const SchemeBool t = SchemeBool(true);
  static const SchemeBool f = SchemeBool(false);

  final bool value;

  @override
  String get display => value ? '#t' : '#f';

  @override
  List<Object?> get props => [value];
}

final class SchemeList extends SchemeValue {
  const SchemeList(this.items);

  static const SchemeList empty = SchemeList([]);

  final List<SchemeValue> items;

  bool get isEmpty => items.isEmpty;

  @override
  String get display => '(${items.map((i) => i.display).join(' ')})';

  @override
  List<Object?> get props => [items];
}

/// A procedure implemented in Dart.
final class SchemeBuiltin extends SchemeValue {
  const SchemeBuiltin(this.name, this.arity, this.apply);

  final String name;

  /// How many arguments the builtin takes, or `null` when it is variadic.
  final int? arity;

  final SchemeValue Function(List<SchemeValue> args) apply;

  @override
  String get display => '#<builtin $name>';

  @override
  List<Object?> get props => [name];
}

/// A procedure written in Scheme, closed over the scope it was defined in.
final class SchemeClosure extends SchemeValue {
  const SchemeClosure({
    required this.name,
    required this.parameters,
    required this.body,
    required this.scope,
  });

  final String name;
  final List<String> parameters;
  final List<SchemeValue> body;

  /// The defining scope — held as [Object] because the environment type lives
  /// downstream of this file and importing it back would tie the knot.
  final Object scope;

  @override
  String get display => '#<procedure $name>';

  @override
  List<Object?> get props => [name, parameters];
}

/// Raised for anything the interpreter refuses to do: a bad parse, an unbound
/// name, a wrong argument count.
///
/// Callers translate this into a [Failure] at the repository boundary rather
/// than letting it escape into the UI.
class SchemeError implements Exception {
  const SchemeError(this.message);

  final String message;

  @override
  String toString() => 'SchemeError: $message';
}
