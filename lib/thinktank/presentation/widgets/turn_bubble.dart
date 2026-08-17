import 'package:flutter/material.dart';

import '../../../terminal_ui/griot_scheme.dart';
import '../../../terminal_ui/griot_type.dart';
import '../../domain/entities/debate_turn.dart';
import '../../domain/policy/turn_redactor.dart';

/// One agent, having spoken once.
///
/// The reply line is the entire feature this screen exists to show: without
/// it these are talking heads, with it they are an ensemble.
class TurnBubble extends StatelessWidget {
  const TurnBubble({
    super.key,
    required this.turn,
    this.onSkip,
    this.onRetry,
  });

  final DebateTurn turn;

  /// Offered only on the one turn that actually failed.
  final VoidCallback? onSkip;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final scheme = context.scheme;
    final accent = switch (turn.status) {
      TurnStatus.failed || TurnStatus.timeout => scheme.danger,
      TurnStatus.skipped => scheme.inkFaint,
      TurnStatus.cancelled => scheme.inkFaint,
      TurnStatus.running => scheme.mainframe,
      TurnStatus.complete => scheme.ensemble,
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(left: BorderSide(color: accent, width: 3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (turn.replyLine != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                turn.replyLine!,
                style: GriotType.entryMeta(context).copyWith(color: accent),
              ),
            ),
          Row(
            children: [
              Expanded(
                child: Text(
                  turn.agentName,
                  style: GriotType.entry(context).copyWith(color: accent),
                ),
              ),
              Text(_statusTag(turn.status), style: GriotType.entryMeta(context).copyWith(color: accent)),
            ],
          ),
          const SizedBox(height: 6),
          _TurnBody(turn: turn),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: Text(
                  turn.status == TurnStatus.running ? 'thinking…' : turn.footer,
                  style: GriotType.entryMeta(context),
                ),
              ),
              if (onRetry != null)
                _InlineAction(label: 'RETRY', color: scheme.mainframe, onTap: onRetry!),
              if (onSkip != null) ...[
                const SizedBox(width: 10),
                _InlineAction(label: 'SKIP TURN ▸', color: scheme.inkDim, onTap: onSkip!),
              ],
            ],
          ),
        ],
      ),
    );
  }

  String _statusTag(TurnStatus status) => switch (status) {
        TurnStatus.running => '',
        TurnStatus.complete => '',
        TurnStatus.failed => 'FAILED',
        TurnStatus.timeout => 'TIMEOUT',
        TurnStatus.skipped => 'SKIPPED',
        TurnStatus.cancelled => 'CANCELLED',
      };
}

class _TurnBody extends StatelessWidget {
  const _TurnBody({required this.turn});

  final DebateTurn turn;

  @override
  Widget build(BuildContext context) {
    final scheme = context.scheme;

    if (turn.status == TurnStatus.failed || turn.status == TurnStatus.timeout) {
      return Text(
        turn.error ?? 'stderr: turn failed',
        style: GriotType.command(context).copyWith(color: scheme.danger),
      );
    }
    if (turn.status == TurnStatus.skipped) {
      return Text(
        'Skipped by the bandleader.',
        style: GriotType.command(context).copyWith(color: scheme.inkFaint),
      );
    }
    if (turn.status == TurnStatus.running) {
      return Text('…', style: GriotType.command(context).copyWith(color: scheme.inkFaint));
    }

    // The redaction marker is rendered in red and inline, exactly as it
    // arrives in `content` — the guardrail firing is itself information, so
    // it is never hidden behind a softer word.
    return RichText(
      text: TextSpan(
        children: _spans(turn.content, GriotType.buffer(context), scheme.danger),
      ),
    );
  }

  List<TextSpan> _spans(String content, TextStyle base, Color markerColor) {
    final marker = TurnRedactor.marker;
    if (!content.contains(marker)) return [TextSpan(text: content, style: base)];

    final parts = content.split(marker);
    final spans = <TextSpan>[];
    for (var i = 0; i < parts.length; i++) {
      if (parts[i].isNotEmpty) spans.add(TextSpan(text: parts[i], style: base));
      if (i < parts.length - 1) {
        spans.add(TextSpan(
          text: marker,
          style: base.copyWith(color: markerColor, fontWeight: FontWeight.w700),
        ));
      }
    }
    return spans;
  }
}

class _InlineAction extends StatelessWidget {
  const _InlineAction({required this.label, required this.color, required this.onTap});

  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Text(
          label,
          style: GriotType.entryMeta(context).copyWith(color: color, fontWeight: FontWeight.w700),
        ),
      );
}
