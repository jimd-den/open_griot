import 'scheme_value.dart';

/// A scope: a set of bindings, plus the scope it was created inside.
///
/// # Why lookup walks a chain instead of a flat map
///
/// A closure has to keep seeing the bindings that existed where it was
/// written, even after it is called somewhere else entirely. Flattening scopes
/// into one map would lose that — the recursive helpers in a policy prelude
/// would stop being able to call themselves once a caller shadowed a name.
class SchemeEnvironment {
  SchemeEnvironment([this._parent]);

  /// The scope this one was created inside — null only for the global scope.
  final SchemeEnvironment? _parent;
  final Map<String, SchemeValue> _bindings = {};

  /// Introduces or overwrites a binding in *this* scope.
  void define(String name, SchemeValue value) => _bindings[name] = value;

  /// Reassigns an existing binding wherever it was defined.
  void set(String name, SchemeValue value) {
    if (_bindings.containsKey(name)) {
      _bindings[name] = value;
      return;
    }
    final parent = _parent;
    if (parent == null) throw SchemeError('Cannot set unbound name "$name".');
    parent.set(name, value);
  }

  SchemeValue lookup(String name) {
    final local = _bindings[name];
    if (local != null) return local;
    final parent = _parent;
    if (parent == null) throw SchemeError('Unbound name "$name".');
    return parent.lookup(name);
  }

  bool knows(String name) =>
      _bindings.containsKey(name) || (_parent?.knows(name) ?? false);

  /// A fresh scope nested inside this one — one per procedure call.
  SchemeEnvironment child() => SchemeEnvironment(this);
}
