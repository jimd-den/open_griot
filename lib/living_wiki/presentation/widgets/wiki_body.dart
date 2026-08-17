import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../../foundation/wiki_link_syntax.dart';
import '../../../terminal_ui/griot_scheme.dart';
import '../../../terminal_ui/griot_type.dart';

/// An article's body, with every `[[LINK]]` rendered as a tappable span.
///
/// # Why every link is the same colour
///
/// The mockup distinguishes a resolved link from an unresolved one — green
/// against red. Doing that honestly means knowing, for every link in the
/// body, whether an entity already exists for it, which means a lookup per
/// link before the first frame draws. That lookup is not wired up yet, so
/// this renders every link the same way rather than guessing green when it
/// might be red. The distinction can still be *felt*: tapping an existing
/// entity opens instantly, tapping a new one visibly thinks for a moment
/// before opening — the oracle only runs on the second case.
class WikiBody extends StatelessWidget {
  const WikiBody({super.key, required this.body, required this.onLinkTapped});

  final String body;
  final ValueChanged<String> onLinkTapped;

  @override
  Widget build(BuildContext context) {
    final scheme = context.scheme;
    final base = GriotType.buffer(context);
    final spans = findLinkSpans(body);

    if (spans.isEmpty) {
      return SelectableText(body.isEmpty ? 'This page has nothing written yet.' : body, style: base);
    }

    final children = <InlineSpan>[];
    var cursor = 0;

    for (final span in spans) {
      if (span.start > cursor) {
        children.add(TextSpan(text: body.substring(cursor, span.start), style: base));
      }
      children.add(
        TextSpan(
          text: '[[${span.label}]]',
          style: base.copyWith(color: scheme.resolved, fontWeight: FontWeight.w700),
          recognizer: TapGestureRecognizer()..onTap = () => onLinkTapped(span.label),
        ),
      );
      cursor = span.end;
    }
    if (cursor < body.length) {
      children.add(TextSpan(text: body.substring(cursor), style: base));
    }

    return SelectableText.rich(TextSpan(children: children));
  }
}
