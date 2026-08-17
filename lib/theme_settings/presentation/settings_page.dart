import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../terminal_ui/griot_scheme.dart';
import '../../terminal_ui/griot_theme.dart';
import '../../terminal_ui/griot_type.dart';
import 'theme_cubit.dart';
import 'widgets/hue_engine_slider.dart';
import 'widgets/scheme_swatch_row.dart';

/// The whole colour-theme system, one screen: a catalogue of named presets,
/// and beneath it the same engine those presets are built from, opened up
/// for the user to drive directly.
///
/// # Why the presets and the engine share a screen
///
/// A preset is not a different *kind* of thing from a custom scheme — it is
/// just a hue someone already tried and gave a name to. Showing them
/// together, with the generator sitting right below the catalogue it partly
/// produced, is what makes that legible: picking MATRIX and then nudging the
/// slider afterwards is not switching modes, it is continuing the same
/// choice.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ThemeCubit, ThemeState>(
      builder: (context, state) {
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
              Text('COLOUR SCHEME', style: GriotType.sectionLabel(context)),
              const SizedBox(height: 6),
              Text(
                state.current.name,
                key: const Key('activeSchemeName'),
                style: GriotType.display(context).copyWith(fontSize: 26),
              ),
              const SizedBox(height: GriotTheme.gapWide),

              Text('PRESETS', style: GriotType.sectionLabel(context)),
              const SizedBox(height: GriotTheme.gap),
              for (final preset in state.presets)
                SchemeSwatchRow(
                  preset: preset,
                  selected: preset.id == state.current.id,
                  onSelect: () =>
                      context.read<ThemeCubit>().selectPreset(preset),
                ),

              const SizedBox(height: GriotTheme.gap),
              Text('CUSTOM ENGINE', style: GriotType.sectionLabel(context)),
              const SizedBox(height: 6),
              Text(
                'DRAG TO GENERATE A SCHEME FROM ANY HUE',
                style: GriotType.sectionLabel(context)
                    .copyWith(color: scheme.inkFaint),
              ),
              const SizedBox(height: GriotTheme.gap),
              HueEngineSlider(
                hue: state.previewHue,
                onChanged: (hue) =>
                    context.read<ThemeCubit>().generateFromHue(hue),
              ),
              const SizedBox(height: GriotTheme.gapTight),
              Text(
                'HUE ${state.previewHue.round().toString().padLeft(3, '0')}°'
                '${state.current.isCustom ? ' — LIVE' : ''}',
                style: GriotType.entryMeta(context).copyWith(
                  color: state.current.isCustom
                      ? scheme.programmable
                      : scheme.inkDim,
                ),
              ),

              if (state.failure != null) ...[
                const SizedBox(height: GriotTheme.gap),
                Text(
                  '!! ${state.failure!.code}: ${state.failure!.message}',
                  style: GriotType.command(context)
                      .copyWith(color: scheme.danger),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
