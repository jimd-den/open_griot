import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../terminal_ui/griot_scheme.dart';
import '../../terminal_ui/griot_theme.dart';
import '../../terminal_ui/griot_type.dart';
import '../../terminal_ui/widgets/error_banner.dart';
import '../../terminal_ui/widgets/tty_button.dart';
import '../../terminal_ui/widgets/tty_field.dart';
import '../../terminal_ui/widgets/tty_panel.dart';
import '../../terminal_ui/widgets/tty_section_label.dart';
import '../../terminal_ui/widgets/tty_status_bar.dart';
import 'credentials_cubit.dart';
import 'widgets/model_picker.dart';

/// Where the user pastes their OpenRouter key and picks a model.
class CredentialsPage extends StatefulWidget {
  const CredentialsPage({super.key});

  @override
  State<CredentialsPage> createState() => _CredentialsPageState();
}

class _CredentialsPageState extends State<CredentialsPage> {
  final _apiKey = TextEditingController();
  final _modelId = TextEditingController();

  /// Whether the saved key has already been copied into the fields.
  ///
  /// # Why this guard exists
  ///
  /// The stored values arrive asynchronously, one rebuild after the screen
  /// first draws. Without a latch, every later rebuild would overwrite the
  /// fields again — erasing whatever the user had begun typing.
  bool _seeded = false;

  @override
  void initState() {
    super.initState();
    // The catalogue is public and cheap, and "recent" only means something
    // if it is actually current — so this refreshes it on every visit
    // rather than trusting whatever was fetched last time.
    context.read<CredentialsCubit>().loadModels();
  }

  @override
  void dispose() {
    _apiKey.dispose();
    _modelId.dispose();
    super.dispose();
  }

  void _save() {
    context.read<CredentialsCubit>().save(
          apiKey: _apiKey.text,
          modelId: _modelId.text,
        );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: BlocConsumer<CredentialsCubit, CredentialsState>(
          // Edge-triggered on purpose: `status` now belongs to a cubit shared
          // across the whole app, so it can already read `saved` the moment
          // this screen mounts — from a save made the last time it was open.
          // Without the `previous` half of this check, the very next
          // unrelated emission (the model catalogue finishing its fetch)
          // would read `saved` as still true and pop a screen the user just
          // opened.
          listenWhen: (previous, current) =>
              current.status == CredentialsStatus.saved &&
              previous.status != CredentialsStatus.saved,
          listener: (context, state) {
            // Saving is the only reason to be on this screen, so completing
            // it means leaving. Anything else would strand the user on a
            // finished form.
            Navigator.of(context).pop();
          },
          builder: (context, state) {
            if (!_seeded && state.status != CredentialsStatus.loading) {
              _apiKey.text = state.credentials.apiKey;
              _modelId.text = state.credentials.modelId;
              _seeded = true;
            }

            return Column(
              children: [
                TtyStatusBar(
                  location: 'API_KEY',
                  stateLabel: 'CONDUIT',
                  stateValue:
                      state.credentials.isUsable ? 'ARMED' : 'UNARMED',
                  live: !state.credentials.isUsable,
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(GriotTheme.gutter),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TtySectionLabel(
                          label: 'OPENROUTER CREDENTIAL',
                          actionLabel: 'BACK',
                          actionColor: context.scheme.inkDim,
                          onAction: () => Navigator.of(context).pop(),
                        ),
                        const SizedBox(height: GriotTheme.gapWide),

                        if (state.failure != null)
                          ErrorBanner(
                            failure: state.failure!,
                            onDismiss: () =>
                                context.read<CredentialsCubit>().dismissError(),
                          ),
                        if (state.modelsFailure != null)
                          ErrorBanner(
                            failure: state.modelsFailure!,
                            onDismiss: () =>
                                context.read<CredentialsCubit>().dismissModelsError(),
                            onRetry: () =>
                                context.read<CredentialsCubit>().loadModels(),
                          ),

                        const _FieldLabel('API KEY'),
                        TtyPanel(
                          child: TtyField(
                            controller: _apiKey,
                            hint: 'sk-or-v1-...',
                            // Hidden by default: the key is worth money, and
                            // this screen may well be opened in public.
                            obscure: true,
                            style: GriotType.command(context),
                          ),
                        ),
                        const SizedBox(height: GriotTheme.gapWide),

                        const _FieldLabel('MODEL ID'),
                        TtyPanel(
                          child: TtyField(
                            controller: _modelId,
                            hint: 'google/gemini-2.0-flash-001',
                            style: GriotType.command(context),
                          ),
                        ),
                        const SizedBox(height: GriotTheme.gapTight),
                        Text(
                          'PICK FROM THE CATALOGUE BELOW, OR TYPE ANY MODEL '
                          'ID FROM OPENROUTER.AI/MODELS',
                          style: GriotType.sectionLabel(context)
                              .copyWith(color: context.scheme.inkFaint),
                        ),
                        const SizedBox(height: GriotTheme.gapWide),

                        ModelPicker(
                          state: state,
                          selectedId: _modelId.text,
                          onSelected: (id) => setState(() => _modelId.text = id),
                          onRefresh: () =>
                              context.read<CredentialsCubit>().loadModels(),
                        ),
                        const SizedBox(height: GriotTheme.gap),

                        TtyButton(
                          label: '› SAVE CREDENTIAL',
                          accent: context.scheme.programmable,
                          onPressed: _save,
                        ),

                        const SizedBox(height: GriotTheme.gapWide),
                        Text(
                          'THE KEY IS STORED ON THIS DEVICE ONLY AND IS SENT '
                          'NOWHERE EXCEPT TO OPENROUTER.',
                          style: GriotType.sectionLabel(context)
                              .copyWith(color: context.scheme.inkFaint, height: 2),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: GriotTheme.gapTight),
        child: Text(text, style: GriotType.sectionLabel(context)),
      );
}
