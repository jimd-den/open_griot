import 'failure.dart';

/// # Why this file exists
///
/// An operation that talks to the outside world has two possible endings, and
/// both are ordinary. Signalling the bad ending by *throwing* makes it
/// invisible: nothing in a function's signature warns you it might explode.
///
/// A `Result` makes both endings visible in the type. A caller physically
/// cannot read the value without first saying what happens when there isn't
/// one. Mistakes become impossible rather than merely discouraged.
sealed class Result<T> {
  const Result();

  /// Collapse both endings into one answer of the same type.
  ///
  /// This is how screens consume results: "if it worked show this, if it
  /// didn't show that" — with no way to forget the second half.
  R fold<R>({
    required R Function(T value) onOk,
    required R Function(Failure failure) onErr,
  }) =>
      switch (this) {
        Ok<T>(:final value) => onOk(value),
        Err<T>(:final failure) => onErr(failure),
      };

  /// Rework a successful value while carrying any failure through untouched.
  ///
  /// Lets a chain of steps be written as a straight line instead of a stack
  /// of nested "did that work?" checks.
  Result<R> map<R>(R Function(T value) transform) => switch (this) {
        Ok<T>(:final value) => Ok(transform(value)),
        Err<T>(:final failure) => Err(failure),
      };
}

/// The operation finished and produced [value].
final class Ok<T> extends Result<T> {
  const Ok(this.value);
  final T value;
}

/// The operation stopped early. [failure] explains why, in words.
final class Err<T> extends Result<T> {
  const Err(this.failure);
  final Failure failure;
}

// A note on why [fold] and [map] are methods on the class rather than an
// extension: an extension is only visible to files that import the library
// defining it. Putting them here means every holder of a Result can use them,
// with no way to end up with a Result that mysteriously lacks its own verbs.
