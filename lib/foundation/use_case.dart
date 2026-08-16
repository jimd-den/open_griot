import 'result.dart';

/// # Why this file exists
///
/// A use case is one thing the app can *do*, named after the doing:
/// "create folder", "run extraction pipeline". It is the smallest unit of
/// product behaviour, and it is deliberately ignorant of both the screen that
/// triggers it and the machinery that carries it out.
///
/// Giving them all the same shape means the list of files in the `usecases`
/// folders reads as a plain-English inventory of everything this app is
/// capable of. Nothing hides in a helper.
abstract interface class UseCase<Output, Input> {
  Future<Result<Output>> call(Input input);
}

/// Some actions need no information to get going — "list the folders" is
/// complete as a sentence. Rather than invent an empty parameter object for
/// each of them, they all share this one.
final class NoInput {
  const NoInput();
}
