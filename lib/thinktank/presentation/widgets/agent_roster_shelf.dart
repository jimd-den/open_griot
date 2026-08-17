import 'package:flutter/material.dart';

import '../../../terminal_ui/griot_scheme.dart';
import '../../../terminal_ui/griot_theme.dart';
import '../../../terminal_ui/griot_type.dart';
import '../../../terminal_ui/widgets/tty_button.dart';
import '../../../terminal_ui/widgets/tty_field.dart';
import '../../../terminal_ui/widgets/tty_panel.dart';
import '../../../terminal_ui/widgets/tty_rule.dart';
import '../../../terminal_ui/widgets/tty_section_label.dart';
import '../../domain/entities/agent.dart';

/// The roster: a generator that turns a sentence into a panel, and the
/// panel itself as a scrollable shelf of cards.
class AgentRosterShelf extends StatefulWidget {
  const AgentRosterShelf({
    super.key,
    required this.agents,
    required this.busy,
    required this.onGenerate,
    required this.onAdd,
    required this.onEdit,
    required this.onRemove,
  });

  final List<Agent> agents;
  final bool busy;
  final ValueChanged<String> onGenerate;
  final VoidCallback onAdd;
  final ValueChanged<Agent> onEdit;
  final ValueChanged<Agent> onRemove;

  @override
  State<AgentRosterShelf> createState() => _AgentRosterShelfState();
}

class _AgentRosterShelfState extends State<AgentRosterShelf> {
  final _descriptionController = TextEditingController();

  @override
  void dispose() {
    _descriptionController.dispose();
    super.dispose();
  }

  void _generate() {
    final text = _descriptionController.text.trim();
    if (text.isEmpty) return;
    widget.onGenerate(text);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.scheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TtySectionLabel(
          label: 'THINKTANK CREATOR',
          actionLabel: 'ADD AGENT',
          actionColor: scheme.ensemble,
          onAction: widget.onAdd,
        ),
        const SizedBox(height: GriotTheme.gapTight),
        TtyPanel(
          borderColor: scheme.ensemble,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TtyField(
                controller: _descriptionController,
                hint: 'a skeptical engineer, a creative historian, and a '
                    'pragmatic safety officer...',
                expands: false,
                onSubmitted: (_) => _generate(),
              ),
              const SizedBox(height: GriotTheme.gapTight),
              TtyButton(
                label: widget.busy ? 'GENERATING…' : '⚡ GENERATE AGENT ROSTER',
                accent: scheme.ensemble,
                enabled: !widget.busy,
                onPressed: _generate,
              ),
            ],
          ),
        ),
        const SizedBox(height: GriotTheme.gap),
        TtySectionLabel(label: 'ROSTER · ${widget.agents.length}'),
        const SizedBox(height: GriotTheme.gapTight),
        if (widget.agents.isEmpty)
          Text(
            'No agents yet. Describe a panel above, or add one by hand.',
            style: GriotType.command(context).copyWith(color: scheme.inkFaint),
          )
        else
          SizedBox(
            height: 108,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: widget.agents.length,
              separatorBuilder: (_, _) => const SizedBox(width: GriotTheme.gapTight),
              itemBuilder: (context, index) => _AgentCard(
                agent: widget.agents[index],
                onTap: () => widget.onEdit(widget.agents[index]),
                onRemove: () => widget.onRemove(widget.agents[index]),
              ),
            ),
          ),
      ],
    );
  }
}

class _AgentCard extends StatelessWidget {
  const _AgentCard({
    required this.agent,
    required this.onTap,
    required this.onRemove,
  });

  final Agent agent;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final scheme = context.scheme;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: 172,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: scheme.surface,
          border: Border.all(
            color: agent.isSynthesizer ? scheme.highlight : scheme.rule,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    agent.name,
                    style: GriotType.entry(context).copyWith(color: scheme.ensemble),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                GestureDetector(
                  onTap: onRemove,
                  behavior: HitTestBehavior.opaque,
                  child: Text(
                    '✕',
                    style: GriotType.entryMeta(context).copyWith(color: scheme.danger),
                  ),
                ),
              ],
            ),
            Text(
              agent.role.label,
              style: GriotType.entryMeta(context),
            ),
            const SizedBox(height: 4),
            const TtyRule(),
            const SizedBox(height: 4),
            Expanded(
              child: Text(
                agent.promptPreview,
                style: GriotType.command(context).copyWith(fontSize: 9.5),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
