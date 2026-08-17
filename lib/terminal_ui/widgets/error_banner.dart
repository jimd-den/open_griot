import 'package:flutter/material.dart';

import '../../foundation/failure.dart';
import '../griot_scheme.dart';
import '../griot_theme.dart';
import '../griot_type.dart';

/// A failure, shown until the user says otherwise.
///
/// # Why this replaces a SnackBar
///
/// A SnackBar times itself out. That is the right behaviour for "saved" —
/// nobody needs to keep being told a thing that already finished — and the
/// wrong one for a failure, which is exactly the information a person might
/// still be reading when it vanishes on its own. This stays until [onDismiss]
/// is tapped, or the state it reports on genuinely moves past it.
///
/// # Why the raw detail is a separate, collapsed line
///
/// [Failure.message] is already written to be read at a glance. The full
/// detail behind an unrecognised HTTP status — a verbatim response body —
/// is not; showing it open by default would bury the one sentence that
/// matters under a paragraph nobody asked for. Folding it behind DETAILS
/// keeps both: the short answer up front, the whole truth one tap away.
class ErrorBanner extends StatefulWidget {
  const ErrorBanner({
    super.key,
    required this.failure,
    required this.onDismiss,
    this.onRetry,
  });

  final Failure failure;
  final VoidCallback onDismiss;

  /// Offered only when trying the exact same thing again is plausibly
  /// useful — see [Failure.isTransient]. A RETRY that cannot help is worse
  /// than none: it teaches the user to stop trusting the button.
  final VoidCallback? onRetry;

  @override
  State<ErrorBanner> createState() => _ErrorBannerState();
}

class _ErrorBannerState extends State<ErrorBanner> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final scheme = context.scheme;
    final failure = widget.failure;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: GriotTheme.gap),
      padding: const EdgeInsets.all(GriotTheme.gapTight),
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border.all(color: scheme.danger),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '!! ${failure.code}',
                style: GriotType.sectionLabel(context).copyWith(color: scheme.danger),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  failure.message,
                  style: GriotType.command(context),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              GestureDetector(
                onTap: () => setState(() => _expanded = !_expanded),
                behavior: HitTestBehavior.opaque,
                child: Text(
                  _expanded ? 'DETAILS ▾' : 'DETAILS ▸',
                  style: GriotType.entryMeta(context).copyWith(color: scheme.inkDim),
                ),
              ),
              const Spacer(),
              if (widget.onRetry != null && failure.isTransient) ...[
                GestureDetector(
                  onTap: widget.onRetry,
                  behavior: HitTestBehavior.opaque,
                  child: Text(
                    'RETRY',
                    style: GriotType.entryMeta(context)
                        .copyWith(color: scheme.mainframe, fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(width: 14),
              ],
              GestureDetector(
                onTap: widget.onDismiss,
                behavior: HitTestBehavior.opaque,
                child: Text(
                  'DISMISS',
                  style: GriotType.entryMeta(context).copyWith(color: scheme.inkDim),
                ),
              ),
            ],
          ),
          if (_expanded) ...[
            const SizedBox(height: 6),
            Container(height: 1, color: scheme.rule),
            const SizedBox(height: 6),
            // The raw code and message are all this app ever keeps of a
            // failure — see foundation/failure.dart — so "the whole truth"
            // is, honestly, exactly the two lines already on screen above.
            // What this adds is the type that produced them, for anyone
            // filing a bug report against a specific class of failure.
            SelectableText(
              '${failure.runtimeType}\n${failure.code}: ${failure.message}',
              style: GriotType.entryMeta(context).copyWith(color: scheme.inkFaint),
            ),
          ],
        ],
      ),
    );
  }
}
