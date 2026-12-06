import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/settings.dart';
import 'core/web_env.dart';
import 'couple/firebase_setup.dart';
import 'couple/notifier.dart';
import 'home/home_page.dart';
import 'home/welcome_page.dart';

void main() {
  runZonedGuarded(_start, (Object e, StackTrace s) {
    debugPrint('Cocon : erreur $e $s');
    if (!_started) showStartupError('$e $s');
  });
}

bool _started = false;

Future<void> _start() async {
  WidgetsFlutterBinding.ensureInitialized();
  debugPrint('Cocon : démarrage');
  final AppSettings settings = await AppSettings.load();
  debugPrint('Cocon : réglages lus');
  await FirebaseSetup.load();
  // Version web ouverte par un lien d'invitation (QR code scanné avec
  // l'appareil photo) : l'invitation est dans l'adresse, après le #.
  String fragment = Uri.base.fragment;
  try {
    fragment = Uri.decodeComponent(fragment);
  } catch (_) {}
  final String? invite = fragment.contains(Invite.prefix) ? fragment : null;
  runApp(CoconApp(settings, invite: invite));
  _started = true;
  debugPrint('Cocon : appli lancée');
  // Alertes du couple (sans effet tant que les téléphones ne sont pas
  // reliés). Une erreur réseau ne doit pas empêcher l'appli de démarrer.
  CoupleNotifier.start(settings).catchError((Object _) {});
}

class CoconApp extends StatelessWidget {
  const CoconApp(this.settings, {super.key, this.invite});

  final AppSettings settings;
  final String? invite;

  ThemeData _theme(Brightness brightness) {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: Color(settings.seedColor),
        brightness: brightness,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: settings,
      builder: (BuildContext context, Widget? child) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'Cocon',
          theme: _theme(Brightness.light),
          darkTheme: _theme(Brightness.dark),
          themeMode: settings.themeMode,
          locale: const Locale('fr', 'FR'),
          supportedLocales: const <Locale>[Locale('fr', 'FR')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          onGenerateRoute: (RouteSettings _) => MaterialPageRoute<void>(
            builder: (_) => _Root(settings: settings, invite: invite),
          ),
          // L'adresse web peut contenir une invitation : on l'ignore comme route.
          onGenerateInitialRoutes: (String _) => <Route<dynamic>>[
            MaterialPageRoute<void>(builder: (_) => _Root(settings: settings, invite: invite)),
          ],
        );
      },
    );
  }
}

class _Root extends StatelessWidget {
  const _Root({required this.settings, this.invite});

  final AppSettings settings;
  final String? invite;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: settings,
      builder: (BuildContext context, Widget? child) => settings.setupDone
          ? HomePage(settings: settings)
          : WelcomePage(settings: settings, invite: invite),
    );
  }
}
