import 'package:flutter/material.dart';

import '../terminal_ui/widgets/tty_tab_bar.dart';
import 'griot_routes.dart';

/// The one screen that never goes away: a top-level tab strip choosing
/// between the notebook, the living wiki, and the settings that change how
/// it looks.
///
/// # Why this exists, when every other screen in GRIOT is pushed and popped
///
/// Everywhere else, moving to a new screen means leaving the old one — the
/// API key panel, the buffer workbench, all sit on top of something and hand
/// it back on the way out. The wiki and settings are different: they are
/// siblings of the notebook, not a detour from it, the same way a terminal
/// multiplexer's pane list sits above whatever you are actually doing rather
/// than being one more thing you do.
///
/// # Why every tab stays mounted
///
/// [IndexedStack] keeps the workspace, wiki and settings screens alive
/// together underneath whichever one is currently shown, rather than
/// rebuilding whichever was hidden. Their blocs — the folder index's, the
/// wiki's, the theme engine's — keep running exactly where they were, so
/// glancing at another tab never re-reads the folder list from disk for no
/// reason, and never interrupts a chain that is mid-debate.
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _tabIndex = 0;

  static const _labels = ['WORKSPACE', 'WIKI', 'SETTINGS'];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            TtyTabBar(
              labels: _labels,
              selectedIndex: _tabIndex,
              onSelected: (index) => setState(() => _tabIndex = index),
            ),
            Expanded(
              child: IndexedStack(
                index: _tabIndex,
                children: [
                  GriotRoutes.workspace(),
                  GriotRoutes.livingWiki(),
                  GriotRoutes.settings(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
