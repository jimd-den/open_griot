import 'scheme_environment.dart';
import 'scheme_evaluator.dart';
import 'scheme_reader.dart';
import 'scheme_value.dart';

/// Runs a user-readable Scheme policy and reports what it permits.
///
/// GRIOT makes one promise — the AI never writes the user's prose — and this
/// is where that promise is actually kept. The prompt sent to a model is a
/// courtesy; this evaluator is the guarantee, because it runs on the device
/// after the model has already spoken.
///
/// The engine knows nothing about stories or debates. It knows symbols, an
/// allow list, a deny list, and one rule that outranks both: **an action the
/// policy never mentions is denied**. Silence is not consent.
class SchemePolicy {
  SchemePolicy({
    required this.source,
    required Set<String> knownSymbols,
  }) : _known = knownSymbols;

  /// The policy text itself. Kept verbatim so a rules screen can show the user
  /// exactly what is running rather than a prose paraphrase of it.
  final String source;

  /// Symbols `allow-action` / `deny-action` are permitted to name. A policy
  /// naming anything else is a typo, and a typo in a guardrail must be loud.
  final Set<String> _known;

  /// Judges one [action], with [state] handed to the policy as an association
  /// list — `((role interrogator) (action ask-sensory-question))`.
  PolicyRuling rule({
    required String action,
    Map<String, String> state = const {},
  }) {
    final run = _PolicyRun(_known);
    final evaluator = SchemeEvaluator(extraForms: _formsFor(run));
    final scope = evaluator.globalScope();
    _installActionBuiltins(run, scope);

    try {
      evaluator.evaluateAll(SchemeReader.readAll(source), scope);

      final ruleName = run.policyName;
      if (ruleName == null) {
        return PolicyRuling._(
          action: action,
          allowed: false,
          reason: 'The policy defines no rule to consult.',
        );
      }

      evaluator.apply(scope.lookup(ruleName), [_alist(state)]);
    } on SchemeError catch (error) {
      return PolicyRuling._(
        action: action,
        allowed: false,
        reason: 'Policy failed to evaluate: ${error.message}',
      );
    }

    return run.verdictOn(action);
  }

  void _installActionBuiltins(_PolicyRun run, SchemeEnvironment scope) {
    scope.define(
      'allow-action',
      SchemeBuiltin('allow-action', 1, (args) {
        run.record(args.single, run.allowed, 'allow');
        return SchemeList.empty;
      }),
    );
    scope.define(
      'deny-action',
      SchemeBuiltin('deny-action', 1, (args) {
        run.record(args.single, run.denied, 'deny');
        return SchemeList.empty;
      }),
    );
  }

  static SchemeValue _alist(Map<String, String> state) => SchemeList([
        for (final entry in state.entries)
          SchemeList([SchemeSymbol(entry.key), SchemeSymbol(entry.value)]),
      ]);

  Map<String, SchemeSpecialForm> _formsFor(_PolicyRun run) => {
        'define-policy': (evaluator, args, scope) {
          if (args.isEmpty || args.first is! SchemeList) {
            throw const SchemeError(
              'define-policy needs a signature: '
              '(define-policy (name state) ...)',
            );
          }
          final signature = (args.first as SchemeList).items;
          if (signature.isEmpty || signature.first is! SchemeSymbol) {
            throw const SchemeError('define-policy needs a policy name.');
          }
          final name = (signature.first as SchemeSymbol).name;
          scope.define(
            name,
            SchemeClosure(
              name: name,
              parameters: [
                for (final parameter in signature.sublist(1))
                  if (parameter is SchemeSymbol)
                    parameter.name
                  else
                    throw const SchemeError(
                      'define-policy parameters must be symbols.',
                    ),
              ],
              body: args.sublist(1),
              scope: scope,
            ),
          );
          run.policyName = name;
          return SchemeSymbol(name);
        },

        // A failed assertion does not throw. It is recorded, the rest of the
        // policy still runs, and the verdict names the expression that failed —
        // so the rules screen can explain a refusal instead of just producing
        // one.
        'assert': (evaluator, args, scope) {
          if (args.length != 1) {
            throw const SchemeError('assert takes one expression.');
          }
          if (!evaluator.evaluate(args.single, scope).isTruthy) {
            run.failedAssertion ??= args.single.display;
          }
          return SchemeList.empty;
        },
      };
}

/// What the policy decided about one action, and why.
class PolicyRuling {
  const PolicyRuling._({
    required this.action,
    required this.allowed,
    required this.reason,
    this.allowedSymbols = const [],
    this.deniedSymbols = const [],
  });

  final String action;
  final bool allowed;

  /// Plain sentence, safe to show a user. A guardrail that fires silently
  /// teaches nobody anything.
  final String reason;

  final List<String> allowedSymbols;
  final List<String> deniedSymbols;

  bool get denied => !allowed;
}

class _PolicyRun {
  _PolicyRun(this._known);

  final Set<String> _known;

  String? policyName;
  String? failedAssertion;

  final List<String> allowed = [];
  final List<String> denied = [];

  void record(SchemeValue value, List<String> into, String verb) {
    if (value is! SchemeSymbol) {
      throw SchemeError('$verb-action expects a symbol, got ${value.display}.');
    }
    if (!_known.contains(value.name)) {
      throw SchemeError('$verb-action names an unknown action "${value.name}".');
    }
    if (!into.contains(value.name)) into.add(value.name);
  }

  PolicyRuling verdictOn(String action) {
    final name = policyName ?? 'the policy';

    if (failedAssertion != null) {
      return PolicyRuling._(
        action: action,
        allowed: false,
        reason: 'Policy assertion failed: $failedAssertion',
        allowedSymbols: allowed,
        deniedSymbols: denied,
      );
    }

    // Deny is checked first: a policy that both allows and denies the same
    // action is contradictory, and the safe reading of a contradiction is no.
    if (denied.contains(action)) {
      return PolicyRuling._(
        action: action,
        allowed: false,
        reason: '$action is denied by $name.',
        allowedSymbols: allowed,
        deniedSymbols: denied,
      );
    }

    if (allowed.contains(action)) {
      return PolicyRuling._(
        action: action,
        allowed: true,
        reason: '$action is allowed by $name.',
        allowedSymbols: allowed,
        deniedSymbols: denied,
      );
    }

    return PolicyRuling._(
      action: action,
      allowed: false,
      reason: '$action is not in the allow list; the policy denies by default.',
      allowedSymbols: allowed,
      deniedSymbols: denied,
    );
  }
}
