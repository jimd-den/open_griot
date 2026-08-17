import 'package:flutter/widgets.dart';

import '../griot_scheme.dart';

/// A one-pixel horizontal line.
///
/// # Why a whole widget for a line
///
/// This design has no cards, no shadows and no rounded boxes; grouping is
/// communicated entirely by rules. That makes the line a structural element
/// rather than decoration, and structural elements deserve a name so they
/// stay identical everywhere they appear.
class TtyRule extends StatelessWidget {
  const TtyRule({super.key, this.color});

  final Color? color;

  @override
  Widget build(BuildContext context) => Container(
        height: 1,
        width: double.infinity,
        color: color ?? context.scheme.rule,
      );
}
