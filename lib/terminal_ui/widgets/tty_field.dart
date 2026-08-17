import 'package:flutter/material.dart';

import '../griot_scheme.dart';
import '../griot_type.dart';

/// A text input stripped back to bare characters on a background.
///
/// # Why it has no visible input box
///
/// Flutter's stock field draws its own underline, label and padding, which
/// would put a second border inside whatever panel already surrounds it. Here
/// the panel *is* the box; the field's only job is to be a place where
/// characters appear, exactly like typing at a shell prompt.
class TtyField extends StatelessWidget {
  const TtyField({
    super.key,
    required this.controller,
    this.hint,
    this.style,
    this.expands = false,
    this.autofocus = false,
    this.obscure = false,
    this.onChanged,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String? hint;
  final TextStyle? style;

  /// When true the field fills whatever height it is given, so that tapping
  /// anywhere in a large panel starts editing — not only the first line.
  final bool expands;

  final bool autofocus;

  /// Used for the API key, so a shoulder-surfer sees dots rather than a
  /// credential that would cost real money to leak.
  final bool obscure;

  /// Reports each keystroke outward. This is the single direction in which
  /// the field and the application state talk: text flows out, never back in,
  /// which is what keeps the cursor from being yanked around mid-word.
  final ValueChanged<String>? onChanged;

  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final effective = style ?? GriotType.buffer(context);

    return TextField(
      controller: controller,
      autofocus: autofocus,
      obscureText: obscure,
      expands: expands,
      maxLines: expands ? null : 1,
      minLines: expands ? null : 1,
      style: effective,
      cursorWidth: 7,
      cursorRadius: Radius.zero,
      cursorColor: context.scheme.danger,
      textAlignVertical: TextAlignVertical.top,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      decoration: InputDecoration(
        isDense: true,
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
        contentPadding: EdgeInsets.zero,
        hintText: hint,
        hintStyle: effective.copyWith(color: context.scheme.inkFaint),
      ),
    );
  }
}
