import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../terminal_ui/griot_scheme.dart';
import '../../terminal_ui/griot_theme.dart';
import '../../terminal_ui/griot_type.dart';
import '../../terminal_ui/widgets/error_banner.dart';
import '../../terminal_ui/widgets/tty_status_bar.dart';
import 'thinktank_bloc.dart';
import 'widgets/debate_room.dart';
import 'widgets/rules_sheet.dart';

/// The thinktank console: a jazz ensemble, not a chat room. Agents speak —
/// one after another, each hearing the one before it. The roster itself is
/// configured in Settings now, not here — this screen is only ever the
/// debate room and the policy it runs under.
class ThinktankPage extends StatelessWidget {
  const ThinktankPage({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = context.scheme;

    return Scaffold(
      body: SafeArea(
        child: BlocBuilder<ThinktankBloc, ThinktankState>(
          builder: (context, state) {
            final bloc = context.read<ThinktankBloc>();

            return Column(
              children: [
                TtyStatusBar(
                  location: 'THINKTANK',
                  stateLabel: 'AGENTS',
                  stateValue: '${state.agents.length}',
                  live: state.isRunning,
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(GriotTheme.gutter),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (state.failure != null)
                          ErrorBanner(
                            failure: state.failure!,
                            onDismiss: () =>
                                bloc.add(const FailureDismissed()),
                          ),
                        if (state.agents.isEmpty)
                          Padding(
                            padding: const EdgeInsets.only(bottom: GriotTheme.gap),
                            child: Text(
                              'No agents yet. Assemble a panel in '
                              'SETTINGS ▸ AGENT ROSTER.',
                              style: GriotType.command(context)
                                  .copyWith(color: scheme.inkFaint),
                            ),
                          ),
                        Expanded(
                          child: DebateRoom(
                            chain: state.activeChain,
                            busy: state.isRunning,
                            canRetry: state.canRetry,
                            onSubmit: (query) => bloc.add(QuerySubmitted(query)),
                            onKill: () => bloc.add(const ChainKillRequested()),
                            onRetry: () => bloc.add(const ChainRetryRequested()),
                            onSkip: (index) => bloc.add(TurnSkipRequested(index)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: () => bloc.add(const RulesSheetToggled()),
                  behavior: HitTestBehavior.opaque,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    color: scheme.surface,
                    alignment: Alignment.center,
                    child: Text(
                      state.rulesVisible ? '▾ HIDE M10 POLICY' : '▸ WHAT MAY THIS PANEL DO?',
                      style: TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 10,
                        letterSpacing: 1.4,
                        color: scheme.programmable,
                      ),
                    ),
                  ),
                ),
                if (state.rulesVisible) RulesSheet(rulings: bloc.rulesSheet),
              ],
            );
          },
        ),
      ),
    );
  }
}
