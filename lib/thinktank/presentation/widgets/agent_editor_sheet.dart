import 'package:flutter/material.dart';

import '../../../terminal_ui/griot_scheme.dart';
import '../../../terminal_ui/griot_theme.dart';
import '../../../terminal_ui/griot_type.dart';
import '../../../terminal_ui/widgets/tty_button.dart';
import '../../../terminal_ui/widgets/tty_field.dart';
import '../../../terminal_ui/widgets/tty_section_label.dart';
import '../../domain/entities/agent.dart';

/// What comes back when the sheet is dismissed with a save.
class AgentEditorResult {
  const AgentEditorResult({
    required this.name,
    required this.model,
    required this.prompt,
    required this.role,
  });

  final String name;
  final String model;
  final String prompt;
  final AgentRole role;
}

/// Edits an existing agent, or `agent: null` to create one from scratch.
///
/// Every field a generated agent has stays editable here — the generator
/// proposes, this is where the user actually decides.
Future<AgentEditorResult?> showAgentEditorSheet(
  BuildContext context, {
  Agent? agent,
  String defaultModel = '',
}) {
  final nameController = TextEditingController(text: agent?.name ?? '');
  final modelController =
      TextEditingController(text: agent?.model ?? defaultModel);
  final promptController = TextEditingController(text: agent?.prompt ?? '');
  var role = agent?.role ?? AgentRole.panelist;

  return showModalBottomSheet<AgentEditorResult>(
    context: context,
    backgroundColor: context.scheme.surface,
    isScrollControlled: true,
    shape: RoundedRectangleBorder(
      side: BorderSide(color: context.scheme.rule),
      borderRadius: BorderRadius.zero,
    ),
    builder: (sheetContext) => StatefulBuilder(
      builder: (sheetContext, setSheetState) {
        final scheme = sheetContext.scheme;

        return Padding(
          padding: EdgeInsets.only(
            left: GriotTheme.gutter,
            right: GriotTheme.gutter,
            top: GriotTheme.gap,
            bottom: MediaQuery.of(sheetContext).viewInsets.bottom + GriotTheme.gap,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TtySectionLabel(
                label: agent == null ? 'NEW AGENT' : 'EDIT AGENT',
              ),
              const SizedBox(height: GriotTheme.gap),
              Text('NAME', style: GriotType.entryMeta(sheetContext)),
              TtyField(controller: nameController, hint: 'ENGINEER_ALPHA'),
              const SizedBox(height: GriotTheme.gap),
              Text('MODEL', style: GriotType.entryMeta(sheetContext)),
              TtyField(
                controller: modelController,
                hint: 'openai/gpt-4o',
                style: GriotType.command(sheetContext),
              ),
              const SizedBox(height: GriotTheme.gap),
              Text('SYSTEM PROMPT', style: GriotType.entryMeta(sheetContext)),
              SizedBox(
                height: 100,
                child: TtyField(
                  controller: promptController,
                  hint: 'You are a skeptical systems engineer...',
                  expands: true,
                  style: GriotType.command(sheetContext),
                ),
              ),
              const SizedBox(height: GriotTheme.gap),
              Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setSheetState(
                        () => role = AgentRole.panelist,
                      ),
                      behavior: HitTestBehavior.opaque,
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: role == AgentRole.panelist
                                ? scheme.ensemble
                                : scheme.rule,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          'PANELIST',
                          style: GriotType.action(sheetContext).copyWith(
                            color: role == AgentRole.panelist
                                ? scheme.ensemble
                                : scheme.inkDim,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: GriotTheme.gapTight),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setSheetState(
                        () => role = AgentRole.synthesizer,
                      ),
                      behavior: HitTestBehavior.opaque,
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: role == AgentRole.synthesizer
                                ? scheme.highlight
                                : scheme.rule,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          'SYNTHESIZER',
                          style: GriotType.action(sheetContext).copyWith(
                            color: role == AgentRole.synthesizer
                                ? scheme.highlight
                                : scheme.inkDim,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: GriotTheme.gap),
              TtyButton(
                label: 'SAVE',
                accent: scheme.ensemble,
                onPressed: () {
                  if (nameController.text.trim().isEmpty ||
                      modelController.text.trim().isEmpty ||
                      promptController.text.trim().isEmpty) {
                    return;
                  }
                  Navigator.of(sheetContext).pop(
                    AgentEditorResult(
                      name: nameController.text,
                      model: modelController.text,
                      prompt: promptController.text,
                      role: role,
                    ),
                  );
                },
              ),
            ],
          ),
        );
      },
    ),
  );
}
