import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../terminal_ui/griot_scheme.dart';
import '../../terminal_ui/griot_theme.dart';
import '../../terminal_ui/widgets/tty_confirm.dart';
import '../../terminal_ui/widgets/tty_status_bar.dart';
import '../domain/entities/agent.dart';
import 'thinktank_bloc.dart';
import 'widgets/agent_editor_sheet.dart';
import 'widgets/agent_roster_shelf.dart';
import 'widgets/debate_room.dart';
import 'widgets/rules_sheet.dart';

/// The thinktank console: a jazz ensemble, not a chat room. Agents are
/// assembled above, and speak — one after another, each hearing the one
/// before it — below.
class ThinktankPage extends StatelessWidget {
  const ThinktankPage({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = context.scheme;

    return Scaffold(
      body: SafeArea(
        child: BlocConsumer<ThinktankBloc, ThinktankState>(
          listenWhen: (previous, current) => current.failure != previous.failure,
          listener: (context, state) {
            final failure = state.failure;
            if (failure == null) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('${failure.code}: ${failure.message}')),
            );
          },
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
                        AgentRosterShelf(
                          agents: state.agents,
                          busy: state.status == ThinktankStatus.loading,
                          onGenerate: (description) =>
                              bloc.add(RosterGenerateRequested(description)),
                          onAdd: () => _openEditor(context, bloc, null),
                          onEdit: (agent) => _openEditor(context, bloc, agent),
                          onRemove: (agent) async {
                            final confirmed = await showTtyConfirm(
                              context,
                              title: 'REMOVE AGENT',
                              detail: 'REMOVES ${agent.name} FROM THE ROSTER',
                            );
                            if (confirmed) {
                              bloc.add(AgentRemoveRequested(agent.id));
                            }
                          },
                        ),
                        const SizedBox(height: GriotTheme.gap),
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

  Future<void> _openEditor(
    BuildContext context,
    ThinktankBloc bloc,
    Agent? agent,
  ) async {
    final result = await showAgentEditorSheet(context, agent: agent);
    if (result == null) return;
    bloc.add(
      AgentSaveRequested(
        id: agent?.id,
        name: result.name,
        model: result.model,
        prompt: result.prompt,
        role: result.role,
      ),
    );
  }
}
