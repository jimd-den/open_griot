import 'package:flutter/material.dart';

import '../terminal_ui/griot_theme.dart';
import 'griot_routes.dart';

/// The application itself: one theme, one starting screen.
///
/// # Why there is so little here
///
/// A root widget that grows is a sign that decisions are collecting in the
/// wrong place. Everything this one could be tempted to hold — how things are
/// built, where they go, what they look like — already has a home of its own,
/// so what remains is genuinely just: apply the theme, open the index.
class GriotApp extends StatelessWidget {
  const GriotApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'GRIOT',
        debugShowCheckedModeBanner: false,
        theme: GriotTheme.build(),
        home: GriotRoutes.workspace(),
      );
}
