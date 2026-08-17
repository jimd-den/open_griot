import 'package:flutter/material.dart';

import '../griot_scheme.dart';
import '../griot_type.dart';
import 'tty_button.dart';

/// A yes/no gate for something that cannot be taken back.
///
/// # Why [detail] is required
///
/// "Are you sure?" is a question nobody can answer, because it does not say
/// what will happen. Every caller has to supply the consequence in plain words
/// — `DELETES 2 FOLDERS AND 7 BUFFERS` — so the dialog cannot be used to
/// obtain consent for something the writer was not told about.
Future<bool> showTtyConfirm(
  BuildContext context, {
  required String title,
  required String detail,
  String confirmLabel = 'DELETE',
  String cancelLabel = 'CANCEL',
}) async {
  final scheme = context.scheme;

  final answer = await showDialog<bool>(
    context: context,
    barrierColor: const Color(0xCC000000),
    builder: (dialogContext) => Dialog(
      backgroundColor: scheme.surface,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: scheme.danger),
        borderRadius: BorderRadius.zero,
      ),
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: GriotType.sectionLabel(dialogContext)
                  .copyWith(color: scheme.danger),
            ),
            const SizedBox(height: 14),
            Text(detail, style: GriotType.command(dialogContext)),
            const SizedBox(height: 6),
            Text(
              'THIS CANNOT BE UNDONE.',
              style: GriotType.sectionLabel(dialogContext)
                  .copyWith(color: scheme.inkFaint),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: TtyButton(
                    label: cancelLabel,
                    accent: scheme.inkDim,
                    onPressed: () => Navigator.of(dialogContext).pop(false),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TtyButton(
                    label: confirmLabel,
                    accent: scheme.danger,
                    onPressed: () => Navigator.of(dialogContext).pop(true),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );

  // Dismissing by tapping outside is a "no", not an absence of an answer.
  return answer ?? false;
}
