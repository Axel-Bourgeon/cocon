import 'package:web/web.dart' as web;

/// La version web est-elle ouverte depuis l'écran d'accueil (et non dans
/// un onglet du navigateur) ?
bool isInstalledWebApp() => web.window.matchMedia('(display-mode: standalone)').matches;

/// iPhone ou iPad (les iPad récents se présentent comme des Mac tactiles).
bool isAppleDevice() {
  final String ua = web.window.navigator.userAgent;
  return ua.contains('iPhone') || ua.contains('iPad') || (ua.contains('Macintosh') && web.window.navigator.maxTouchPoints > 1);
}
