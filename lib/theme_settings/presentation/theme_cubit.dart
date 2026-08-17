import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../foundation/failure.dart';
import '../../foundation/use_case.dart';
import '../domain/entities/terminal_scheme.dart';
import '../domain/usecases/generate_scheme_from_hue.dart';
import '../domain/usecases/list_preset_schemes.dart';
import '../domain/usecases/read_selected_scheme.dart';
import '../domain/usecases/save_selected_scheme.dart';

enum ThemeStatus { loading, ready, failure }

class ThemeState extends Equatable {
  const ThemeState({
    this.status = ThemeStatus.loading,
    this.current = ListPresetSchemes.famicom,
    this.presets = const [],
    this.previewHue = 260,
    this.failure,
  });

  final ThemeStatus status;

  /// Whichever scheme is currently in force — the one every widget in the
  /// app is, at this moment, drawing itself with.
  final TerminalScheme current;

  final List<TerminalScheme> presets;

  /// Where the hue slider's handle sits. Kept separate from [current].hue
  /// because a preset has no hue at all — this is only ever read while the
  /// custom engine is the thing on screen, and it survives switching to a
  /// preset and back so the slider doesn't jump to a default.
  final double previewHue;

  final Failure? failure;

  ThemeState copyWith({
    ThemeStatus? status,
    TerminalScheme? current,
    List<TerminalScheme>? presets,
    double? previewHue,
    Failure? failure,
    // A persistent banner needs to survive every unrelated state change
    // without every call site remembering to carry it forward — so it does,
    // by default, and only this flag clears it.
    bool clearFailure = false,
  }) =>
      ThemeState(
        status: status ?? this.status,
        current: current ?? this.current,
        presets: presets ?? this.presets,
        previewHue: previewHue ?? this.previewHue,
        failure: clearFailure ? null : (failure ?? this.failure),
      );

  @override
  List<Object?> get props => [status, current, presets, previewHue, failure];
}

/// # Why this is the app's most-watched piece of state
///
/// Almost nothing else in GRIOT is read by widgets that have no other
/// relationship to it — a buffer's text is only read by its own editor. The
/// current scheme is read by literally every screen, because
/// `MaterialApp.theme` itself is built from it. Wherever this cubit sits in
/// the tree, it has to sit above the whole app, not beside one feature.
///
/// # Why a Cubit rather than a Bloc
///
/// The rest of this file only ever answers two questions — "pick this
/// preset" and "generate from this hue" — not a growing vocabulary of
/// distinct requests, so the lighter of the two tools is the honest one
/// here, same reasoning as [CredentialsCubit].
class ThemeCubit extends Cubit<ThemeState> {
  ThemeCubit({
    required this.listPresets,
    required this.readSelectedScheme,
    required this.saveSelectedScheme,
    required this.generateSchemeFromHue,
  }) : super(const ThemeState());

  final ListPresetSchemes listPresets;
  final ReadSelectedScheme readSelectedScheme;
  final SaveSelectedScheme saveSelectedScheme;
  final GenerateSchemeFromHue generateSchemeFromHue;

  Timer? _saveTimer;

  /// Same idiom as the pipeline buffer's autosave: commit once a drag has
  /// actually stopped, not on every pixel it crosses. A hue slider can fire
  /// dozens of updates a second; writing to disk on each one would be
  /// wasted work for a value the user is still in the middle of choosing.
  static const Duration _saveDelay = Duration(milliseconds: 500);

  @override
  Future<void> close() {
    _saveTimer?.cancel();
    return super.close();
  }

  Future<void> load() async {
    final presetsResult = await listPresets(const NoInput());
    final selectedResult = await readSelectedScheme(const NoInput());

    final presets = presetsResult.fold(onOk: (v) => v, onErr: (_) => const <TerminalScheme>[]);

    emit(
      selectedResult.fold(
        onOk: (scheme) => state.copyWith(
          status: ThemeStatus.ready,
          current: scheme,
          presets: presets,
          // A custom scheme remembers where its slider was; a preset has no
          // hue of its own, so the slider is left wherever it last stood —
          // ready to be dragged from there rather than snapping to zero.
          previewHue: scheme.seedHue ?? state.previewHue,
          clearFailure: true,
        ),
        onErr: (failure) => state.copyWith(
          status: ThemeStatus.failure,
          presets: presets,
          failure: failure,
        ),
      ),
    );
  }

  /// Swap to one of the named presets. Takes effect everywhere in the app on
  /// this same frame; the flip is what [GriotScheme.lerp] describes as
  /// deliberately un-animated.
  void selectPreset(TerminalScheme preset) {
    emit(state.copyWith(current: preset, clearFailure: true));
    _persist(preset);
  }

  /// Drives the colour engine live, one call per frame of the drag. The
  /// engine itself is a handful of multiplications — see
  /// [GenerateSchemeFromHue] — so there is nothing to debounce about the
  /// preview itself, only the write to disk that follows it.
  Future<void> generateFromHue(double hue) async {
    final result = await generateSchemeFromHue(hue);

    result.fold(
      onOk: (generated) {
        emit(state.copyWith(current: generated, previewHue: hue, clearFailure: true));

        _saveTimer?.cancel();
        _saveTimer = Timer(_saveDelay, () => _persist(generated));
      },
      onErr: (failure) {
        if (isClosed) return;
        emit(state.copyWith(status: ThemeStatus.failure, failure: failure));
      },
    );
  }

  /// Clears the error banner without touching anything it was reporting on.
  void dismissError() => emit(state.copyWith(clearFailure: true));

  Future<void> _persist(TerminalScheme scheme) async {
    final result = await saveSelectedScheme(scheme);

    result.fold(
      // A failed save does not roll the preview back — the user is still
      // looking at, and can keep using, the scheme they chose. It simply
      // will not have survived if the app is closed before the next
      // successful write.
      onOk: (_) {},
      onErr: (failure) {
        if (isClosed) return;
        emit(state.copyWith(status: ThemeStatus.failure, failure: failure));
      },
    );
  }
}
