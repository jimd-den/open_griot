import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app/griot_app.dart';
import 'app/injection.dart';

/// The very first instruction the device runs.
///
/// # Why the app is wired before it is shown
///
/// Storage has to be opened before anything can be read from it. Doing that
/// here — and waiting for it — means every screen that follows can assume the
/// notebook is available, instead of each one defending against a device that
/// is not ready yet.
Future<void> main() async {
  // Required before touching anything platform-side from outside a widget.
  WidgetsFlutterBinding.ensureInitialized();

  // The phone's own status bar is made to disappear into the app's black, so
  // the terminal reads as the whole machine rather than a window inside one.
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Color(0xFF050505),
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  await configureDependencies();

  runApp(const GriotApp());
}
