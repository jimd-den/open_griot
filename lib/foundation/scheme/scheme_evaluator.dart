import 'scheme_environment.dart';
import 'scheme_value.dart';

/// A form the evaluator handles itself, before its arguments are evaluated.
///
/// `if` needs this — it must *not* evaluate the branch it does not take — and
/// so does anything that treats its arguments as syntax rather than values.
typedef SchemeSpecialForm = SchemeValue Function(
  SchemeEvaluator evaluator,
  List<SchemeValue> arguments,
  SchemeEnvironment scope,
);

/// The interpreter proper.
///
/// # Why this is a class and not a top-level `eval` function
///
/// The policy layer needs to add its own syntax — `define-policy`,
/// `allow-action`, `deny-action` — and those forms need somewhere to record
/// what they saw. Instantiating an evaluator with extra forms keeps that
/// bookkeeping out of the general interpreter, so nothing in this file knows
/// what a story policy is.
class SchemeEvaluator {
  SchemeEvaluator({Map<String, SchemeSpecialForm> extraForms = const {}})
      : _forms = {..._coreForms, ...extraForms};

  final Map<String, SchemeSpecialForm> _forms;

  /// A scope holding every builtin procedure, ready to be nested into.
  SchemeEnvironment globalScope() {
    final scope = SchemeEnvironment();
    _installBuiltins(scope);
    return scope;
  }

  /// Evaluates each form in order and returns the last result.
  SchemeValue evaluateAll(List<SchemeValue> forms, SchemeEnvironment scope) {
    SchemeValue last = SchemeList.empty;
    for (final form in forms) {
      last = evaluate(form, scope);
    }
    return last;
  }

  SchemeValue evaluate(SchemeValue form, SchemeEnvironment scope) {
    switch (form) {
      case SchemeNumber() ||
            SchemeString() ||
            SchemeBool() ||
            SchemeBuiltin() ||
            SchemeClosure():
        return form;

      case SchemeSymbol(:final name):
        return scope.lookup(name);

      case SchemeList(:final items):
        if (items.isEmpty) return SchemeList.empty;

        final head = items.first;
        if (head is SchemeSymbol) {
          // A user-defined binding deliberately wins over syntax of the same
          // name, so a policy can shadow a form without the evaluator
          // silently ignoring the definition.
          final special = _forms[head.name];
          if (special != null && !scope.knows(head.name)) {
            return special(this, items.sublist(1), scope);
          }
        }

        final callee = evaluate(head, scope);
        final arguments = [
          for (final argument in items.sublist(1)) evaluate(argument, scope),
        ];
        return apply(callee, arguments);
    }
  }

  SchemeValue apply(SchemeValue callee, List<SchemeValue> arguments) {
    switch (callee) {
      case SchemeBuiltin(:final name, :final arity, :final apply):
        if (arity != null && arguments.length != arity) {
          throw SchemeError(
            '"$name" takes $arity argument(s), got ${arguments.length}.',
          );
        }
        return apply(arguments);

      case SchemeClosure(:final name, :final parameters, :final body):
        if (arguments.length != parameters.length) {
          throw SchemeError(
            '"$name" takes ${parameters.length} argument(s), '
            'got ${arguments.length}.',
          );
        }
        final scope = (callee.scope as SchemeEnvironment).child();
        for (var i = 0; i < parameters.length; i++) {
          scope.define(parameters[i], arguments[i]);
        }
        return evaluateAll(body, scope);

      default:
        throw SchemeError('${callee.display} is not a procedure.');
    }
  }

  // --- Syntax ---------------------------------------------------------------

  static final Map<String, SchemeSpecialForm> _coreForms = {
    'quote': (_, args, _) {
      if (args.length != 1) throw const SchemeError('quote takes one form.');
      return args.single;
    },
    'if': (evaluator, args, scope) {
      if (args.length < 2 || args.length > 3) {
        throw const SchemeError('if takes a test, a consequent, and an '
            'optional alternative.');
      }
      if (evaluator.evaluate(args[0], scope).isTruthy) {
        return evaluator.evaluate(args[1], scope);
      }
      if (args.length == 2) return SchemeList.empty;
      return evaluator.evaluate(args[2], scope);
    },
    'cond': (evaluator, args, scope) {
      for (final clause in args) {
        if (clause is! SchemeList || clause.items.isEmpty) {
          throw const SchemeError('Each cond clause must be a non-empty list.');
        }
        final test = clause.items.first;
        final isElse = test is SchemeSymbol && test.name == 'else';
        if (isElse || evaluator.evaluate(test, scope).isTruthy) {
          return evaluator.evaluateAll(clause.items.sublist(1), scope);
        }
      }
      return SchemeList.empty;
    },
    'define': (evaluator, args, scope) {
      if (args.isEmpty) throw const SchemeError('define needs a target.');
      final target = args.first;

      // (define (name arg ...) body ...)
      if (target is SchemeList) {
        if (target.items.isEmpty || target.items.first is! SchemeSymbol) {
          throw const SchemeError('define needs a procedure name.');
        }
        final name = (target.items.first as SchemeSymbol).name;
        scope.define(
          name,
          SchemeClosure(
            name: name,
            parameters: _parameterNames(target.items.sublist(1)),
            body: args.sublist(1),
            scope: scope,
          ),
        );
        return SchemeSymbol(name);
      }

      // (define name value)
      if (target is SchemeSymbol) {
        final value =
            args.length > 1 ? evaluator.evaluate(args[1], scope) : SchemeList.empty;
        scope.define(target.name, value);
        return target;
      }

      throw const SchemeError('define expects a name or a signature.');
    },
    'lambda': (_, args, scope) {
      if (args.isEmpty) throw const SchemeError('lambda needs a parameter list.');
      final parameters = args.first;
      if (parameters is! SchemeList) {
        throw const SchemeError('lambda parameters must be a list.');
      }
      return SchemeClosure(
        name: 'lambda',
        parameters: _parameterNames(parameters.items),
        body: args.sublist(1),
        scope: scope,
      );
    },
    'let': (evaluator, args, scope) {
      if (args.isEmpty) throw const SchemeError('let needs bindings.');
      final bindings = args.first;
      if (bindings is! SchemeList) {
        throw const SchemeError('let bindings must be a list.');
      }
      final inner = scope.child();
      for (final binding in bindings.items) {
        if (binding is! SchemeList || binding.items.length != 2) {
          throw const SchemeError('Each let binding must be (name value).');
        }
        final name = binding.items.first;
        if (name is! SchemeSymbol) {
          throw const SchemeError('let binding names must be symbols.');
        }
        // Bindings see the outer scope, so `let` stays parallel rather than
        // silently behaving like `let*`.
        inner.define(name.name, evaluator.evaluate(binding.items[1], scope));
      }
      return evaluator.evaluateAll(args.sublist(1), inner);
    },
    'begin': (evaluator, args, scope) => evaluator.evaluateAll(args, scope),
    'and': (evaluator, args, scope) {
      SchemeValue last = SchemeBool.t;
      for (final argument in args) {
        last = evaluator.evaluate(argument, scope);
        if (!last.isTruthy) return SchemeBool.f;
      }
      return last;
    },
    'or': (evaluator, args, scope) {
      for (final argument in args) {
        final value = evaluator.evaluate(argument, scope);
        if (value.isTruthy) return value;
      }
      return SchemeBool.f;
    },
    'set!': (evaluator, args, scope) {
      if (args.length != 2 || args.first is! SchemeSymbol) {
        throw const SchemeError('set! takes a name and a value.');
      }
      scope.set(
        (args.first as SchemeSymbol).name,
        evaluator.evaluate(args[1], scope),
      );
      return SchemeList.empty;
    },
  };

  static List<String> _parameterNames(List<SchemeValue> forms) => [
        for (final form in forms)
          if (form is SchemeSymbol)
            form.name
          else
            throw SchemeError('Parameter names must be symbols, '
                'found ${form.display}.'),
      ];

  // --- Builtins -------------------------------------------------------------

  void _installBuiltins(SchemeEnvironment scope) {
    void put(String name, int? arity, SchemeValue Function(List<SchemeValue>) f) {
      scope.define(name, SchemeBuiltin(name, arity, f));
    }

    List<SchemeValue> listOf(SchemeValue value, String who) => switch (value) {
          SchemeList(:final items) => items,
          _ => throw SchemeError('$who expects a list, got ${value.display}.'),
        };

    double numberOf(SchemeValue value, String who) => switch (value) {
          SchemeNumber(:final value) => value,
          _ => throw SchemeError('$who expects a number, got ${value.display}.'),
        };

    put('eq?', 2, (a) => SchemeBool(a[0] == a[1]));
    put('equal?', 2, (a) => SchemeBool(a[0] == a[1]));
    put('not', 1, (a) => SchemeBool(!a[0].isTruthy));
    put('null?', 1, (a) => SchemeBool(a[0] is SchemeList && (a[0] as SchemeList).isEmpty));
    put('pair?', 1, (a) => SchemeBool(a[0] is SchemeList && !(a[0] as SchemeList).isEmpty));
    put('symbol?', 1, (a) => SchemeBool(a[0] is SchemeSymbol));
    put('string?', 1, (a) => SchemeBool(a[0] is SchemeString));
    put('number?', 1, (a) => SchemeBool(a[0] is SchemeNumber));

    put('car', 1, (a) {
      final items = listOf(a[0], 'car');
      if (items.isEmpty) throw const SchemeError('car of an empty list.');
      return items.first;
    });
    put('cdr', 1, (a) {
      final items = listOf(a[0], 'cdr');
      if (items.isEmpty) throw const SchemeError('cdr of an empty list.');
      return SchemeList(items.sublist(1));
    });
    put('cons', 2, (a) => SchemeList([a[0], ...listOf(a[1], 'cons')]));
    put('list', null, (a) => SchemeList(a));
    put('length', 1, (a) => SchemeNumber(listOf(a[0], 'length').length.toDouble()));
    put('append', null, (a) => SchemeList([
          for (final value in a) ...listOf(value, 'append'),
        ]));
    put('member', 2, (a) {
      final items = listOf(a[1], 'member');
      final at = items.indexOf(a[0]);
      return at < 0 ? SchemeBool.f : SchemeList(items.sublist(at));
    });

    put('+', null, (a) => SchemeNumber(a.fold(0.0, (s, v) => s + numberOf(v, '+'))));
    put('-', null, (a) {
      if (a.isEmpty) throw const SchemeError('- needs at least one number.');
      if (a.length == 1) return SchemeNumber(-numberOf(a[0], '-'));
      return SchemeNumber(
        a.skip(1).fold(numberOf(a[0], '-'), (s, v) => s - numberOf(v, '-')),
      );
    });
    put('*', null, (a) => SchemeNumber(a.fold(1.0, (s, v) => s * numberOf(v, '*'))));
    put('=', 2, (a) => SchemeBool(numberOf(a[0], '=') == numberOf(a[1], '=')));
    put('<', 2, (a) => SchemeBool(numberOf(a[0], '<') < numberOf(a[1], '<')));
    put('>', 2, (a) => SchemeBool(numberOf(a[0], '>') > numberOf(a[1], '>')));

    put('string=?', 2, (a) => SchemeBool(a[0] == a[1]));
    put('string-append', null, (a) => SchemeString(a.map((v) => switch (v) {
          SchemeString(:final value) => value,
          _ => v.display,
        }).join()));
    put('symbol->string', 1, (a) => switch (a[0]) {
          SchemeSymbol(:final name) => SchemeString(name),
          final other =>
            throw SchemeError('symbol->string expects a symbol, got ${other.display}.'),
        });
  }
}
