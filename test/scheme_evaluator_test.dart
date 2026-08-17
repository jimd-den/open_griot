import 'package:flutter_test/flutter_test.dart';
import 'package:open_griot/foundation/scheme/scheme_evaluator.dart';
import 'package:open_griot/foundation/scheme/scheme_reader.dart';
import 'package:open_griot/foundation/scheme/scheme_value.dart';

/// The interpreter the no-ghostwriting policy runs on.
///
/// These are the cases the policy actually leans on — recursion over an
/// association list, quoted symbols, `cond` — plus the failure modes that must
/// throw rather than quietly return something wrong.
void main() {
  String run(String source) {
    final evaluator = SchemeEvaluator();
    final scope = evaluator.globalScope();
    return evaluator
        .evaluateAll(SchemeReader.readAll(source), scope)
        .display;
  }

  group('reading', () {
    test('parses nested forms', () {
      expect(SchemeReader.read('(a (b c) d)').display, '(a (b c) d)');
    });

    test("expands 'x into (quote x)", () {
      expect(SchemeReader.read("'foo").display, '(quote foo)');
      expect(SchemeReader.read("'()").display, '(quote ())');
    });

    test('ignores comments and extra whitespace', () {
      expect(
        SchemeReader.read('''
          ; a comment
          (+ 1   ; trailing
             2)
        ''').display,
        '(+ 1 2)',
      );
    });

    test('refuses an unbalanced form rather than guessing', () {
      expect(() => SchemeReader.read('(a b'), throwsA(isA<SchemeError>()));
      expect(() => SchemeReader.read('a)'), throwsA(isA<SchemeError>()));
    });
  });

  group('evaluation', () {
    test('self-evaluating atoms', () {
      expect(run('42'), '42');
      expect(run('"hello"'), '"hello"');
      expect(run('#t'), '#t');
    });

    test('quote returns the form unevaluated', () {
      expect(run("'interrogator"), 'interrogator');
      expect(run("'(1 2 3)"), '(1 2 3)');
    });

    test('if only evaluates the branch it takes', () {
      // The untaken branch references an unbound name. If `if` evaluated both,
      // this would throw instead of answering.
      expect(run('(if #t 1 undefined-name)'), '1');
      expect(run('(if #f undefined-name 2)'), '2');
    });

    test('define and call a procedure', () {
      expect(run('(define (double x) (* x 2)) (double 21)'), '42');
    });

    test('closures capture their defining scope', () {
      expect(
        run('''
          (define (adder n) (lambda (x) (+ x n)))
          (define add5 (adder 5))
          (add5 10)
        '''),
        '15',
      );
    });

    test('recursion over a list', () {
      expect(
        run('''
          (define (length-of xs)
            (if (null? xs) 0 (+ 1 (length-of (cdr xs)))))
          (length-of '(a b c d))
        '''),
        '4',
      );
    });

    test('cond falls through to else', () {
      expect(run("(cond (#f 'no) (#f 'also-no) (else 'yes))"), 'yes');
    });

    test('let binds in parallel, not sequentially', () {
      expect(
        run('''
          (define x 1)
          (let ((x 2) (y x)) y)
        '''),
        // y sees the *outer* x, because let is parallel. A let* would say 2.
        '1',
      );
    });

    test('and / or short-circuit and return the deciding value', () {
      expect(run("(and #t 'last)"), 'last');
      expect(run('(and #f undefined-name)'), '#f');
      expect(run("(or #f 'first)"), 'first');
    });

    test('everything except #f is true', () {
      expect(run("(if '() 'truthy 'falsy)"), 'truthy');
      expect(run("(if 0 'truthy 'falsy)"), 'truthy');
    });

    test('the association-list walk the policy prelude uses', () {
      expect(
        run('''
          (define (field key state)
            (cond ((null? state) '())
                  ((eq? (car (car state)) key) (car (cdr (car state))))
                  (else (field key (cdr state)))))
          (field 'action '((role interrogator) (action ask-sensory-question)))
        '''),
        'ask-sensory-question',
      );
    });
  });

  group('failures are loud', () {
    test('unbound name', () {
      expect(() => run('nope'), throwsA(isA<SchemeError>()));
    });

    test('calling a non-procedure', () {
      expect(() => run('(42 1)'), throwsA(isA<SchemeError>()));
    });

    test('wrong argument count', () {
      expect(
        () => run('(define (one x) x) (one 1 2)'),
        throwsA(isA<SchemeError>()),
      );
    });

    test('car of an empty list', () {
      expect(() => run("(car '())"), throwsA(isA<SchemeError>()));
    });
  });
}
