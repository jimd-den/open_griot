import 'package:flutter_test/flutter_test.dart';
import 'package:open_griot/llm_piping/data/models/atom_transcript.dart';

/// # Why these tests matter more than they look
///
/// The parser is the app's only defence against a model that decides to be
/// chatty. Every case here is something a real language model has been known
/// to do, and each one would otherwise reach the user as "the pipeline
/// failed" with no explanation.
void main() {
  group('AtomTranscript.parse', () {
    test('reads a clean JSON array', () {
      final atoms = AtomTranscript.parse(
        '[{"label":"Spaced Repetition Engine","tag":"pedagogy"}]',
      );

      expect(atoms, hasLength(1));
      expect(atoms.single.label, 'Spaced Repetition Engine');
      expect(atoms.single.tag, 'pedagogy');
    });

    test('digs the array out of a code fence and a greeting', () {
      final atoms = AtomTranscript.parse('''
Sure! Here are the atoms I found:

```json
[{"label":"Voxel Shaders","tag":"Graphics"}]
```

Let me know if you would like more.''');

      expect(atoms, hasLength(1));
      // Tags are lowercased on the way in so that grouping by tag later never
      // has to worry about the model's inconsistent capitalisation.
      expect(atoms.single.tag, 'graphics');
    });

    test('keeps rows with a label but no tag, and drops rows with neither', () {
      final atoms = AtomTranscript.parse(
        '[{"label":"Reactive Pipe Operator"},{"tag":"unix"},{"label":"  "}]',
      );

      expect(atoms, hasLength(1));
      expect(atoms.single.tag, 'atom');
    });

    test('returns nothing rather than throwing when the reply is prose', () {
      expect(AtomTranscript.parse('I could not find any concepts.'), isEmpty);
    });

    test('returns nothing when the array is malformed', () {
      expect(AtomTranscript.parse('[{"label": broken]'), isEmpty);
    });
  });
}
