import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../api_credentials/presentation/credentials_cubit.dart';
import '../terminal_ui/griot_theme.dart';
import '../theme_settings/presentation/terminal_scheme_x_griot_scheme.dart';
import '../theme_settings/presentation/theme_cubit.dart';
import '../thinktank/presentation/thinktank_bloc.dart';
import 'app_shell.dart';
import 'injection.dart';

/// The application itself: one theme — chosen by the user, not fixed at
/// compile time — and one shell.
///
/// # Why the theme cubit sits here and nowhere lower
///
/// [ThemeData] is built once, by [MaterialApp], for the entire tree beneath
/// it. A cubit that only some inner screen could reach would never be able
/// to change that — by the time its state changed, the theme above it would
/// already be fixed. Reading [ThemeCubit] here, right where [MaterialApp] is
/// built, is what lets a single choice in the settings tab redraw every
/// screen in the app on the same frame.
///
/// # Why credentials and the thinktank roster live here too
///
/// Both are now edited from more than one place: the API key panel and the
/// Settings tab both touch [CredentialsCubit]; the Settings tab's roster
/// section and the pushed thinktank console both touch [ThinktankBloc]. A
/// bloc created fresh at each of those sites would be two disconnected
/// copies of the same state — saving a model in one would not be visible in
/// the other until the app restarted. Provided once here, every screen that
/// reads them is looking at the same object.
class GriotApp extends StatelessWidget {
  const GriotApp({super.key});

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
        providers: [
          BlocProvider(
            create: (_) => ThemeCubit(
              listPresets: sl(),
              readSelectedScheme: sl(),
              saveSelectedScheme: sl(),
              generateSchemeFromHue: sl(),
            )..load(),
          ),
          BlocProvider(
            create: (_) => CredentialsCubit(
              readCredentials: sl(),
              saveCredentials: sl(),
              listAvailableModels: sl(),
            )..load(),
          ),
          BlocProvider(
            create: (_) => ThinktankBloc(
              listAgents: sl(),
              saveAgent: sl(),
              removeAgent: sl(),
              generateRoster: sl(),
              runDebateChain: sl(),
              readCredentials: sl(),
              policy: sl(),
            )..add(const ThinktankOpened()),
          ),
        ],
        child: BlocConsumer<ThemeCubit, ThemeState>(
          // The status bar and the gesture-navigation bar are drawn by the
          // operating system, not by Flutter's widget tree — no `Theme`
          // above them can reach in and recolour them. This is the one spot
          // that has to reach past Flutter, by hand, every time the scheme
          // changes, to keep the phone's own chrome from being the one
          // rectangle on screen that didn't get the memo.
          listener: (context, themeState) {
            final scheme = themeState.current.toGriotScheme();

            SystemChrome.setSystemUIOverlayStyle(
              SystemUiOverlayStyle(
                statusBarColor: Colors.transparent,
                statusBarIconBrightness: Brightness.light,
                systemNavigationBarColor: scheme.screen,
                systemNavigationBarIconBrightness: Brightness.light,
              ),
            );
          },
          builder: (context, themeState) => MaterialApp(
            title: 'GRIOT',
            debugShowCheckedModeBanner: false,
            theme: GriotTheme.build(themeState.current.toGriotScheme()),
            home: const AppShell(),
          ),
        ),
      );
}
