import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_griot/app/griot_app.dart';
import 'package:open_griot/app/injection.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// # Why one test drives the real app instead of a mock of it
///
/// Every other test here checks a single rule in isolation. This one boots the
/// genuine article — real widgets, real blocs, real repositories, real
/// storage — and walks through it the way a person would.
///
/// It is the only test that can catch the mistakes that live *between* the
/// layers: a screen wired to the wrong event, a folder saved but never read
/// back, a count that stops at zero. Those are invisible to unit tests, by
/// definition.
void main() {
  setUp(() async {
    // A blank device for every test. The app reads real preferences; only the
    // disk beneath them is a stand-in.
    SharedPreferences.setMockInitialValues({});
    await sl.reset();
    await configureDependencies();
  });

  testWidgets('opens on an empty index and invites the first folder',
      (tester) async {
    await tester.pumpWidget(const GriotApp());
    await tester.pumpAndSettle();

    expect(find.text('GRIOT'), findsOneWidget);
    expect(find.text('PROGRAMMABLE UNIX WORKSPACE'), findsOneWidget);
    expect(find.text('INDEX: 00 FOLDERS'), findsOneWidget);
    expect(find.text('NO FOLDERS.\nPRESS + TO CREATE ONE.'), findsOneWidget);
  });

  testWidgets('creates a folder, and the index counts it', (tester) async {
    await tester.pumpWidget(const GriotApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('+'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'voxel core');
    await tester.tap(find.text('CREATE FOLDER'));
    await tester.pumpAndSettle();

    // The name was normalised on its way through the use case: upper case,
    // spaces turned to underscores, slashes added only for display.
    expect(find.text('/VOXEL_CORE/'), findsOneWidget);
    expect(find.text('00 BUFFERS'), findsOneWidget);
    expect(find.text('INDEX: 01 FOLDERS'), findsOneWidget);
  });

  testWidgets('walks down into a folder, makes a buffer, and pipes it',
      (tester) async {
    await tester.pumpWidget(const GriotApp());
    await tester.pumpAndSettle();

    // --- create a folder ---
    await tester.tap(find.text('+'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'pedagogy');
    await tester.tap(find.text('CREATE FOLDER'));
    await tester.pumpAndSettle();

    // --- step into it ---
    await tester.tap(find.text('/PEDAGOGY/'));
    await tester.pumpAndSettle();
    expect(find.text('02 / DIRECTORY'), findsOneWidget);
    expect(find.text('NO BUFFERS.\nPRESS + TO START ONE.'), findsOneWidget);

    // --- create a buffer ---
    await tester.tap(find.text('+'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'spaced repetition');
    await tester.tap(find.text('CREATE BUFFER'));
    await tester.pumpAndSettle();
    expect(find.text('spaced repetition'), findsOneWidget);
    expect(find.text('INDEX: 01 BUFFERS'), findsOneWidget);

    // --- open the workbench ---
    await tester.tap(find.text('spaced repetition'));
    await tester.pumpAndSettle();
    expect(find.text('01:SOURCE'), findsOneWidget);
    expect(find.text('NOTE SOURCE BUFFER'), findsOneWidget);
    expect(find.text('[IMPORT ARTIFACT]'), findsOneWidget);

    // --- write something, and let the autosave timer elapse ---
    await tester.enterText(
      find.byType(TextField),
      'The spaced repetition engine schedules reviews.',
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    // --- the pipe stage knows there is no key, and refuses to run ---
    await tester.tap(find.text('02:API PIPE'));
    await tester.pumpAndSettle();
    expect(find.text('CONDUIT RACK'), findsOneWidget);
    expect(find.text('src:spaced_repetition.buf'), findsOneWidget);
    // The vendor shown is derived from the default model id, which exists
    // even before a key does — the rack describes the pipe as configured, and
    // the missing key is reported separately on its own line.
    expect(find.text('@google:extract-atoms'), findsOneWidget);
    expect(find.text('NO API KEY. TAP [SWAP API] TO ADD ONE.'), findsOneWidget);

    // --- back out; the listing shows the buffer grew ---
    await tester.tap(find.text('‹ BACK'));
    await tester.pumpAndSettle();
    expect(find.text('47 B'), findsOneWidget);
  });

  testWidgets('a saved key arms the conduit and names the vendor',
      (tester) async {
    await tester.pumpWidget(const GriotApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('[API KEY]'));
    await tester.pumpAndSettle();
    expect(find.text('OPENROUTER CREDENTIAL'), findsOneWidget);
    expect(find.text('UNARMED'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'sk-or-v1-test');
    await tester.tap(find.text('› SAVE CREDENTIAL'));
    await tester.pumpAndSettle();

    // Saving closes the panel and returns to the index.
    expect(find.text('GRIOT'), findsOneWidget);

    // Reopening proves it survived the round trip to storage.
    await tester.tap(find.text('[API KEY]'));
    await tester.pumpAndSettle();
    expect(find.text('ARMED'), findsOneWidget);
  });
}
