import 'package:equatable/equatable.dart';

/// # Why this file exists
///
/// Things go wrong: the network is down, the key is wrong, the disk refuses.
/// If each layer invented its own way of saying so, the screen would have to
/// understand databases and HTTP status codes just to show a message.
///
/// A `Failure` is the app's shared vocabulary for bad news. Deep layers
/// translate their private disasters into one of these, and everything above
/// only ever deals with a short label and a human sentence.
sealed class Failure extends Equatable {
  const Failure(this.message);

  /// A sentence fit to print on a terminal line, for the person holding
  /// the phone — never a stack trace.
  final String message;

  /// The short uppercase tag shown in the status monitor, e.g. `NET`.
  String get code;

  /// Would trying the exact same thing again plausibly work?
  ///
  /// A dropped connection or a slow answer is often a moment's bad luck; a
  /// rejected key or a malformed reply will fail again identically. This is
  /// what tells an error banner whether offering RETRY is honest or just
  /// theatre.
  bool get isTransient => false;

  @override
  List<Object?> get props => [code, message];
}

/// The device could not reach OpenRouter, or OpenRouter refused to answer.
final class NetworkFailure extends Failure {
  const NetworkFailure(super.message);

  @override
  String get code => 'NET';

  @override
  bool get isTransient => true;
}

/// No key has been entered yet, or the one on file was rejected.
final class CredentialFailure extends Failure {
  const CredentialFailure(super.message);

  @override
  String get code => 'AUTH';
}

/// Reading from or writing to this device's own storage failed.
final class StorageFailure extends Failure {
  const StorageFailure(super.message);

  @override
  String get code => 'DISK';
}

/// The model replied, but not in a shape the pipeline could make sense of.
/// This is expected often enough to deserve its own name: language models
/// are persuasive, not obedient.
final class ParseFailure extends Failure {
  const ParseFailure(super.message);

  @override
  String get code => 'PARSE';
}

/// The other side took too long. Distinct from [NetworkFailure] because the
/// user's options differ: a timeout is worth retrying as-is, a network error
/// usually is not.
final class TimeoutFailure extends Failure {
  const TimeoutFailure(super.message);

  @override
  String get code => 'TIME';

  @override
  bool get isTransient => true;
}
