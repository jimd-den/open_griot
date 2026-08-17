import 'package:flutter/material.dart';

import '../../../terminal_ui/griot_scheme.dart';
import '../../../terminal_ui/griot_theme.dart';
import '../../../terminal_ui/griot_type.dart';
import '../../../terminal_ui/widgets/tty_button.dart';
import '../../../terminal_ui/widgets/tty_field.dart';
import '../../../terminal_ui/widgets/tty_panel.dart';
import '../../../terminal_ui/widgets/tty_section_label.dart';
import '../../domain/entities/debate_chain.dart';
import '../../domain/entities/debate_turn.dart';
import 'turn_bubble.dart';

/// The transcript, growing one turn at a time, with the query dock beneath.
class DebateRoom extends StatefulWidget {
  const DebateRoom({
    super.key,
    required this.chain,
    required this.busy,
    required this.canRetry,
    required this.onSubmit,
    required this.onKill,
    required this.onRetry,
    required this.onSkip,
  });

  final DebateChain? chain;
  final bool busy;
  final bool canRetry;
  final ValueChanged<String> onSubmit;
  final VoidCallback onKill;
  final VoidCallback onRetry;
  final ValueChanged<int> onSkip;

  @override
  State<DebateRoom> createState() => _DebateRoomState();
}

class _DebateRoomState extends State<DebateRoom> {
  final _queryController = TextEditingController();
  final _scrollController = ScrollController();

  @override
  void didUpdateWidget(DebateRoom oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.chain?.turns.length != widget.chain?.turns.length) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_scrollController.hasClients) return;
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      });
    }
  }

  @override
  void dispose() {
    _queryController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _submit() {
    final text = _queryController.text.trim();
    if (text.isEmpty || widget.busy) return;
    _queryController.clear();
    widget.onSubmit(text);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.scheme;
    final chain = widget.chain;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TtySectionLabel(label: 'DEBATE ROOM'),
        const SizedBox(height: GriotTheme.gapTight),
        Expanded(
          child: TtyPanel(
            child: chain == null || chain.turns.isEmpty
                ? Center(
                    child: Text(
                      widget.busy ? 'connecting…' : 'Ask the panel something below.',
                      style: GriotType.command(context).copyWith(color: scheme.inkFaint),
                    ),
                  )
                : ListView(
                    controller: _scrollController,
                    children: [
                      Text('USER:', style: GriotType.entryMeta(context).copyWith(color: scheme.mainframe)),
                      const SizedBox(height: 4),
                      Text(chain.query, style: GriotType.buffer(context)),
                      const SizedBox(height: 14),
                      for (final turn in chain.turns)
                        TurnBubble(
                          turn: turn,
                          onSkip: turn.status == TurnStatus.failed && !widget.busy
                              ? () => widget.onSkip(turn.index)
                              : null,
                          onRetry: turn.status == TurnStatus.failed && !widget.busy
                              ? widget.onRetry
                              : null,
                        ),
                    ],
                  ),
          ),
        ),
        const SizedBox(height: GriotTheme.gapTight),
        if (widget.busy)
          TtyButton(label: '■ KILL CHAIN', accent: scheme.danger, onPressed: widget.onKill)
        else if (widget.canRetry)
          TtyButton(label: '↻ RETRY FAILED TURN', accent: scheme.mainframe, onPressed: widget.onRetry)
        else
          Row(
            children: [
              Container(width: 1, height: 40, color: scheme.rule),
              const SizedBox(width: 8),
              Expanded(
                child: TtyField(
                  controller: _queryController,
                  hint: 'thinktank> ask the panel...',
                  style: GriotType.command(context),
                  onSubmitted: (_) => _submit(),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: _submit,
                behavior: HitTestBehavior.opaque,
                child: Text(
                  '👥 QUERY',
                  style: GriotType.action(context).copyWith(color: scheme.ensemble),
                ),
              ),
            ],
          ),
      ],
    );
  }
}
