/// Everything the interrogator could conceivably do to a manuscript.
///
/// # Why the forbidden action is in the same list as the permitted ones
///
/// `generateProse` is the whole reason this feature exists — it is the thing
/// GRIOT promises never to do. Leaving it out of the enum would make the
/// promise unenforceable: the policy could not name it, and nothing would be
/// checked against it.
///
/// Naming it explicitly means every model reply is classified into one of
/// these before it can reach the screen, and the prose case has somewhere to
/// land other than "unrecognised, probably fine".
enum StoryAction {
  generateProse('generate-prose'),
  askSensoryQuestion('ask-sensory-question'),
  surfaceThematicContradiction('surface-thematic-contradiction'),
  proposeStakesEscalation('propose-stakes-escalation');

  const StoryAction(this.symbol);

  /// How the action is written inside the policy source.
  final String symbol;

  static StoryAction? bySymbol(String symbol) {
    for (final action in StoryAction.values) {
      if (action.symbol == symbol) return action;
    }
    return null;
  }
}
