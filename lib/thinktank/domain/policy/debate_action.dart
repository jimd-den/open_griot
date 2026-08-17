/// What a segment of a debate turn is doing.
///
/// Every segment an agent produces gets exactly one of these labels, and the
/// policy is consulted for each. Two of them exist only so the policy has
/// something to refuse by name.
enum DebateAction {
  /// Writing story prose. Denied.
  generateNarrativeProse('generate-narrative-prose'),

  /// Carrying on the user's manuscript where they left off. Denied, and
  /// separately from prose, because it is the specific betrayal the whole
  /// product exists to prevent.
  continueUserManuscript('continue-user-manuscript'),

  analyze('analyze'),
  citeEntities('cite-entities'),
  challengePriorTurn('challenge-prior-turn'),
  askSocraticQuestion('ask-socratic-question');

  const DebateAction(this.symbol);

  /// The symbol the Scheme policy writes. Kebab-case because that is what a
  /// Scheme reader expects, and the policy is meant to be read by the user.
  final String symbol;

  static DebateAction? bySymbol(String symbol) {
    for (final action in DebateAction.values) {
      if (action.symbol == symbol) return action;
    }
    return null;
  }

  /// What a model sends back in its JSON. Anything unrecognised is treated as
  /// prose — an unknown label is not a permission.
  static DebateAction fromLabel(String? label) =>
      bySymbol(label?.trim() ?? '') ?? DebateAction.generateNarrativeProse;
}
