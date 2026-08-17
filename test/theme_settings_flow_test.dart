import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_griot/app/griot_app.dart';
import 'package:open_griot/app/injection.dart';
import 'package:open_griot/terminal_ui/griot_scheme.dart';
import 'package:open_griot/theme_settings/presentation/widgets/hue_engine_slider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// # Why this drives the real app rather than the cubit alone
///
/// The cubit tells you a scheme changed. It cannot tell you whether that
/// change actually reached the pixels — whether [MaterialApp.theme] was
/// really rebuilt, whether a folder row painted with the new colour, whether
/// switching tabs and coming back kept the choice. Only booting the genuine
/// widget tree can answer those, the same reasoning as `workspace_flow_test`.
void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await sl.reset();
    await configureDependencies();
  });

  testWidgets('opens on the workspace tab with FAMICOM active by default',
      (tester) async {
    await tester.pumpWidget(const GriotApp());
    await tester.pumpAndSettle();

    expect(find.text('GRIOT'), findsOneWidget);
    expect(find.text('SETTINGS'), findsOneWidget);

    await tester.tap(find.text('SETTINGS'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('activeSchemeName')), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(const Key('activeSchemeName'))).data,
      'FAMICOM',
    );
    expect(find.text('[ACTIVE]'), findsOneWidget);
  });

  testWidgets('choosing a preset repaints the whole app, live, on the spot',
      (tester) async {
    await tester.pumpWidget(const GriotApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('SETTINGS'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('DRACULA'));
    await tester.pumpAndSettle();

    expect(
      tester.widget<Text>(find.byKey(const Key('activeSchemeName'))).data,
      'DRACULA',
    );
    // Still exactly one row marked active — the mark moved, it didn't
    // multiply.
    expect(find.text('[ACTIVE]'), findsOneWidget);

    // Ask the live tree what colour it is actually theming with, not what
    // the cubit's state object says — proving the choice reached
    // MaterialApp.theme and not just the settings screen's own state.
    final scheme = GriotScheme.of(
      tester.element(find.byKey(const Key('activeSchemeName'))),
    );
    expect(scheme.screen, const Color(0xFF191A21)); // Dracula's background.

    // Switching tabs and back keeps both the notebook and the theme exactly
    // as they were — proving AppShell's IndexedStack kept both alive rather
    // than rebuilding either from scratch.
    await tester.tap(find.text('WORKSPACE'));
    await tester.pumpAndSettle();
    expect(find.text('GRIOT'), findsOneWidget);

    await tester.tap(find.text('SETTINGS'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<Text>(find.byKey(const Key('activeSchemeName'))).data,
      'DRACULA',
    );
  });

  testWidgets('a chosen scheme survives closing and reopening the app',
      (tester) async {
    await tester.pumpWidget(const GriotApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('SETTINGS'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('NORD'));
    await tester.pumpAndSettle();

    // A fresh widget tree, same underlying storage — the closest a widget
    // test can come to actually quitting and relaunching the app.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(const GriotApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('SETTINGS'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<Text>(find.byKey(const Key('activeSchemeName'))).data,
      'NORD',
    );
  });

  testWidgets('dragging the hue engine generates and marks a CUSTOM scheme',
      (tester) async {
    await tester.pumpWidget(const GriotApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('SETTINGS'));
    await tester.pumpAndSettle();

    // The preset catalogue pushes the slider below the test surface's fold;
    // a real phone scrolls to it the same way a finger would.
    await tester.ensureVisible(find.byType(HueEngineSlider));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(HueEngineSlider), const Offset(40, 0));
    await tester.pumpAndSettle();

    expect(
      tester.widget<Text>(find.byKey(const Key('activeSchemeName'))).data,
      'CUSTOM',
    );
    expect(find.textContaining('LIVE'), findsOneWidget);
  });
}
