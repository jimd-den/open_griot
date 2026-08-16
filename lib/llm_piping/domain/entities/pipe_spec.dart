import 'package:equatable/equatable.dart';

/// The command the user is about to run, expressed the way a shell would:
/// `src:note.buf | @gemini:extract-atoms | eval:scheme-env`.
///
/// # Why the app shows you a command it does not literally execute
///
/// The three tokens are not decoration. Each one names a real part of the
/// journey the text takes — where it comes from, what transforms it, where
/// the result lands — and the app genuinely performs all three.
///
/// Writing it as a pipeline rather than hiding it behind a button teaches the
/// user the shape of what is happening, and makes the next idea obvious: if
/// the middle stage can be swapped, so can the others.
class PipeSpec extends Equatable {
  const PipeSpec({
    required this.sourceToken,
    required this.transformToken,
    required this.sinkToken,
  });

  /// Where the text comes from — the buffer on screen.
  final String sourceToken;

  /// Which model does the work, and what it is being asked for.
  final String transformToken;

  /// Where the atoms go once they exist.
  final String sinkToken;

  /// Builds the standard three-stage extraction pipe.
  ///
  /// The tokens are assembled in the domain, not in the widget, because they
  /// describe the operation itself. The screen's job is only to draw them.
  factory PipeSpec.extraction({
    required String bufferName,
    required String modelHandle,
  }) =>
      PipeSpec(
        sourceToken: 'src:${_asFilename(bufferName)}',
        transformToken: '$modelHandle:extract-atoms',
        sinkToken: 'eval:scheme-env',
      );

  /// Buffer titles are human sentences; pipe tokens are filenames. This makes
  /// one look like the other so the command line stays believable.
  static String _asFilename(String title) {
    final slug = title
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');

    return '${slug.isEmpty ? 'untitled' : slug}.buf';
  }

  List<String> get tokens => [sourceToken, transformToken, sinkToken];

  /// The whole command on one line, for the stdout monitor.
  String get commandLine => tokens.join(' | ');

  @override
  List<Object?> get props => tokens;
}
