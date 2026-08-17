import 'package:flutter/material.dart';

import '../../../terminal_ui/griot_scheme.dart';
import '../../../terminal_ui/griot_theme.dart';
import '../../../terminal_ui/griot_type.dart';
import '../../../terminal_ui/widgets/tty_field.dart';

/// The bottom dock: one line of text, and three verbs. Every critical action
/// on this screen lives here, in the bottom third — a thumb never has to
/// travel.
class QueryDock extends StatefulWidget {
  const QueryDock({
    super.key,
    required this.busy,
    required this.onAskMainframe,
    required this.onQueryThinktank,
    required this.onLinkEntity,
    this.onKill,
  });

  final bool busy;
  final ValueChanged<String> onAskMainframe;

  /// Opens the thinktank console. Unlike ASK MAINFRAME, this hands off to a
  /// whole other screen rather than running here, so the typed query is not
  /// consumed — the console has its own dock to type into.
  final VoidCallback onQueryThinktank;

  final VoidCallback onLinkEntity;

  /// Only offered while [busy] — the solo mainframe chain in flight.
  final VoidCallback? onKill;

  @override
  State<QueryDock> createState() => _QueryDockState();
}

class _QueryDockState extends State<QueryDock> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String? _take() {
    final text = _controller.text.trim();
    if (text.isEmpty) return null;
    _controller.clear();
    return text;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.scheme;

    return Container(
      padding: const EdgeInsets.all(GriotTheme.gapTight),
      decoration: BoxDecoration(color: scheme.surface, border: Border(top: BorderSide(color: scheme.rule))),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('query> ', style: GriotType.command(context).copyWith(color: scheme.mainframe)),
              Expanded(
                child: TtyField(
                  controller: _controller,
                  hint: 'Query mainframe or activate thinktank...',
                  style: GriotType.command(context),
                ),
              ),
            ],
          ),
          const SizedBox(height: GriotTheme.gapTight),
          if (widget.busy)
            _DockAction(label: '■ KILL', color: scheme.danger, onTap: widget.onKill ?? () {})
          else
            Row(
              children: [
                Expanded(
                  child: _DockAction(
                    label: '⚡ ASK MAINFRAME',
                    color: scheme.mainframe,
                    onTap: () {
                      final query = _take();
                      if (query != null) widget.onAskMainframe(query);
                    },
                  ),
                ),
                const SizedBox(width: GriotTheme.gapTight),
                Expanded(
                  child: _DockAction(
                    label: '👥 QUERY THINKTANK',
                    color: scheme.ensemble,
                    onTap: widget.onQueryThinktank,
                  ),
                ),
                const SizedBox(width: GriotTheme.gapTight),
                _DockAction(label: '+ LINK', color: scheme.inkDim, onTap: widget.onLinkEntity),
              ],
            ),
        ],
      ),
    );
  }
}

class _DockAction extends StatelessWidget {
  const _DockAction({required this.label, required this.color, required this.onTap});

  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(border: Border.all(color: color)),
          alignment: Alignment.center,
          child: Text(
            label,
            style: GriotType.action(context).copyWith(color: color, fontSize: 9.5),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      );
}
