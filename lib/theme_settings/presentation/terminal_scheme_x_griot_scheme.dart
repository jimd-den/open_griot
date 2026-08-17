import 'package:flutter/painting.dart';

import '../../terminal_ui/griot_scheme.dart';
import '../domain/entities/terminal_scheme.dart';

/// The one seam where a theme stops being nine plain integers and becomes
/// nine [Color]s a widget can paint with.
///
/// # Why this lives here and not in either of the two files it connects
///
/// [TerminalScheme] cannot know about [Color] — that would pull Flutter into
/// the domain layer, the one thing the domain layer is not allowed to depend
/// on. [GriotScheme] cannot know about [TerminalScheme] either, without
/// tying GRIOT's whole visual system to one particular feature's idea of a
/// theme. The translation belongs to neither side; it belongs to whoever is
/// standing between them wiring one to the other, which is this feature's
/// presentation layer.
extension TerminalSchemeToGriotScheme on TerminalScheme {
  GriotScheme toGriotScheme() => GriotScheme(
        screen: Color(screen),
        surface: Color(surface),
        ink: Color(ink),
        inkBright: Color(inkBright),
        inkDim: Color(inkDim),
        inkFaint: Color(inkFaint),
        rule: Color(rule),
        danger: Color(danger),
        programmable: Color(programmable),
      );
}
