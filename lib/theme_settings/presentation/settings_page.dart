import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../api_credentials/presentation/credentials_cubit.dart';
import '../../terminal_ui/griot_scheme.dart';
import '../../terminal_ui/griot_theme.dart';
import '../../terminal_ui/griot_type.dart';
import '../../terminal_ui/widgets/error_banner.dart';
import '../../terminal_ui/widgets/tty_button.dart';
import '../../terminal_ui/widgets/tty_confirm.dart';
import '../../terminal_ui/widgets/tty_field.dart';
import '../../terminal_ui/widgets/tty_panel.dart';
import '../../terminal_ui/widgets/tty_section_label.dart';
import '../../thinktank/domain/entities/agent.dart';
import '../../thinktank/presentation/thinktank_bloc.dart';
import '../../thinktank/presentation/widgets/agent_editor_sheet.dart';
import '../../thinktank/presentation/widgets/agent_roster_shelf.dart';
import 'theme_cubit.dart';
import 'widgets/hue_engine_slider.dart';
import 'widgets/scheme_swatch_row.dart';

/// The whole of GRIOT's configuration, one screen: colour, the voice every
/// feature speaks with by default, and who sits on the thinktank panel.
///
/// # Why these three live together
///
/// None of them are things you do — they are things you set once and mostly
/// forget about, the same way flipping to a settings app on a phone is a
/// different kind of visit than opening one you use. Splitting them across
/// separate screens would multiply that context switch by three for no
/// reason: nothing here needs its own status bar or its own place in the
/// navigation stack, because nothing here is a task with an end.
class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final _systemPrompt = TextEditingController();

  /// Same latch as the API key panel: the saved value arrives one rebuild
  /// after the screen first draws, and without this every later rebuild
  /// would stomp over whatever the user had begun typing.
  bool _seeded = false;

  @override
  void dispose() {
    _systemPrompt.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.scheme;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        GriotTheme.gutter,
        GriotTheme.gap,
        GriotTheme.gutter,
        GriotTheme.gapWide,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _ColourSchemeSection(scheme: scheme),
          const SizedBox(height: GriotTheme.gapWide),
          _SystemPromptSection(controller: _systemPrompt, onSeeded: () => _seeded = true, seeded: _seeded),
          const SizedBox(height: GriotTheme.gapWide),
          const _AgentRosterSection(),
        ],
      ),
    );
  }
}

class _ColourSchemeSection extends StatelessWidget {
  const _ColourSchemeSection({required this.scheme});

  final GriotScheme scheme;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ThemeCubit, ThemeState>(
      builder: (context, state) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('COLOUR SCHEME', style: GriotType.sectionLabel(context)),
            const SizedBox(height: 6),
            Text(
              state.current.name,
              key: const Key('activeSchemeName'),
              style: GriotType.display(context).copyWith(fontSize: 26),
            ),
            const SizedBox(height: GriotTheme.gap),

            if (state.failure != null)
              ErrorBanner(
                failure: state.failure!,
                onDismiss: () => context.read<ThemeCubit>().dismissError(),
              ),

            Text('PRESETS', style: GriotType.sectionLabel(context)),
            const SizedBox(height: GriotTheme.gap),
            for (final preset in state.presets)
              SchemeSwatchRow(
                preset: preset,
                selected: preset.id == state.current.id,
                onSelect: () => context.read<ThemeCubit>().selectPreset(preset),
              ),

            const SizedBox(height: GriotTheme.gap),
            Text('CUSTOM ENGINE', style: GriotType.sectionLabel(context)),
            const SizedBox(height: 6),
            Text(
              'DRAG TO GENERATE A SCHEME FROM ANY HUE',
              style: GriotType.sectionLabel(context).copyWith(color: scheme.inkFaint),
            ),
            const SizedBox(height: GriotTheme.gap),
            HueEngineSlider(
              hue: state.previewHue,
              onChanged: (hue) => context.read<ThemeCubit>().generateFromHue(hue),
            ),
            const SizedBox(height: GriotTheme.gapTight),
            Text(
              'HUE ${state.previewHue.round().toString().padLeft(3, '0')}°'
              '${state.current.isCustom ? ' — LIVE' : ''}',
              style: GriotType.entryMeta(context).copyWith(
                color: state.current.isCustom ? scheme.programmable : scheme.inkDim,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _SystemPromptSection extends StatelessWidget {
  const _SystemPromptSection({
    required this.controller,
    required this.onSeeded,
    required this.seeded,
  });

  final TextEditingController controller;
  final VoidCallback onSeeded;
  final bool seeded;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<CredentialsCubit, CredentialsState>(
      listenWhen: (previous, current) =>
          current.status == CredentialsStatus.saved &&
          previous.credentials.systemPrompt != current.credentials.systemPrompt,
      listener: (context, state) {
        // The credentials cubit is shared with the API key panel, whose own
        // save also lands here as `saved` — re-seeding keeps this field in
        // step with whatever the other screen just wrote, rather than
        // silently drifting from it.
        controller.text = state.credentials.systemPrompt;
      },
      builder: (context, state) {
        if (!seeded && state.status != CredentialsStatus.loading) {
          controller.text = state.credentials.systemPrompt;
          onSeeded();
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TtySectionLabel(label: 'SYSTEM PROMPT'),
            const SizedBox(height: 6),
            Text(
              'YOUR DEFAULT VOICE. LAID IN FRONT OF WHAT EVERY FEATURE '
              'ALREADY SAYS TO THE MODEL — NEVER IN PLACE OF IT, SO NOTHING '
              'HERE CAN BREAK HOW A REPLY IS READ.',
              style: GriotType.sectionLabel(context).copyWith(
                color: context.scheme.inkFaint,
                height: 1.6,
              ),
            ),
            const SizedBox(height: GriotTheme.gap),
            TtyPanel(
              height: 120,
              child: TtyField(
                controller: controller,
                hint: 'Terse. Skeptical of easy answers. No hedging.',
                expands: true,
                style: GriotType.command(context),
              ),
            ),
            const SizedBox(height: GriotTheme.gapTight),
            TtyButton(
              label: '› SAVE SYSTEM PROMPT',
              accent: context.scheme.programmable,
              onPressed: () => context
                  .read<CredentialsCubit>()
                  .save(systemPrompt: controller.text),
            ),
          ],
        );
      },
    );
  }
}

class _AgentRosterSection extends StatelessWidget {
  const _AgentRosterSection();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ThinktankBloc, ThinktankState>(
      builder: (context, state) {
        final bloc = context.read<ThinktankBloc>();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (state.failure != null)
              ErrorBanner(
                failure: state.failure!,
                onDismiss: () => bloc.add(const FailureDismissed()),
              ),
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
                if (confirmed) bloc.add(AgentRemoveRequested(agent.id));
              },
            ),
          ],
        );
      },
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
