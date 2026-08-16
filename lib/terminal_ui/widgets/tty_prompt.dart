import 'package:flutter/material.dart';

import '../griot_palette.dart';
import '../griot_type.dart';
import 'tty_button.dart';
import 'tty_field.dart';

/// Asks for a single line of text, the way a shell asks for an argument.
///
/// # Why a prompt instead of a form screen
///
/// Naming a folder does not deserve a page transition. A prompt keeps the
/// user's place: the index stays visible behind, the answer costs one line of
/// typing, and cancelling returns them to exactly where they were standing.
Future<String?> showTtyPrompt(
  BuildContext context, {
  required String title,
  required String hint,
  String confirmLabel = 'CONFIRM',
  Color accent = GriotPalette.inkBright,
}) {
  final controller = TextEditingController();

  return showDialog<String>(
    context: context,
    // Tapping outside is the cancel gesture, so no explicit cancel button is
    // needed cluttering the line.
    barrierColor: const Color(0xCC000000),
    builder: (dialogContext) {
      void submit() {
        final value = controller.text.trim();
        // Refusing empty input here means every layer beneath can assume a
        // name exists, rather than each re-checking.
        if (value.isEmpty) return;
        Navigator.of(dialogContext).pop(value);
      }

      return Dialog(
        backgroundColor: GriotPalette.surface,
        shape: const RoundedRectangleBorder(
          side: BorderSide(color: GriotPalette.rule),
          borderRadius: BorderRadius.zero,
        ),
        insetPadding: const EdgeInsets.symmetric(horizontal: 24),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: GriotType.sectionLabel),
              const SizedBox(height: 14),
              Row(
                children: [
                  // The shell prompt character, so the field reads as a
                  // command line rather than a form input.
                  Text(
                    '> ',
                    style: GriotType.command.copyWith(
                      color: GriotPalette.danger,
                    ),
                  ),
                  Expanded(
                    child: TtyField(
                      controller: controller,
                      hint: hint,
                      autofocus: true,
                      style: GriotType.command,
                      onSubmitted: (_) => submit(),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Container(height: 1, color: GriotPalette.rule),
              const SizedBox(height: 18),
              TtyButton(
                label: confirmLabel,
                accent: accent,
                onPressed: submit,
              ),
            ],
          ),
        ),
      );
    },
  );
}
