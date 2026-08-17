/// Where a beat sits on the dramatic curve.
///
/// The stage is the author's own claim about the beat, never something the
/// model is asked to infer — but it is handed to the interrogator as context,
/// because "what escalates here?" is a different question at a climax than at
/// an inciting incident.
enum BeatStage {
  inciting('INCITING'),
  rising('RISING'),
  climax('CLIMAX'),
  falling('FALLING'),
  resolution('RESOLUTION');

  const BeatStage(this.label);

  /// How the stage prints on a beat card.
  final String label;

  static BeatStage fromName(String? name) {
    for (final stage in BeatStage.values) {
      if (stage.name == name) return stage;
    }
    return BeatStage.rising;
  }

  BeatStage get next =>
      BeatStage.values[(index + 1) % BeatStage.values.length];
}
