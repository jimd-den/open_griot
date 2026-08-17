import 'package:flutter/widgets.dart';

import '../griot_scheme.dart';

/// A bordered region with a fixed height and its own scrollbar.
///
/// # Why panels are capped in height
///
/// A terminal is a window onto something longer than itself. If a note simply
/// grew the page, the screen would become an ordinary scrolling document and
/// the surrounding controls would drift out of reach.
///
/// Fixing the height keeps every station of the pipeline visible at once —
/// source, pipe, output — so the user can see the whole machine while
/// operating any one part of it.
class TtyPanel extends StatelessWidget {
  const TtyPanel({
    super.key,
    required this.child,
    this.height,
    this.borderColor,
    this.padding = const EdgeInsets.all(12),
  });

  final Widget child;
  final double? height;
  final Color? borderColor;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Container(
        height: height,
        width: double.infinity,
        padding: padding,
        decoration: BoxDecoration(
          color: context.scheme.surface,
          border: Border.all(color: borderColor ?? context.scheme.rule),
        ),
        child: child,
      );
}
