import 'package:web/web.dart' as web;

/// La version web est-elle ouverte depuis l'écran d'accueil (et non dans
/// un onglet du navigateur) ?
bool isInstalledWebApp() => web.window.matchMedia('(display-mode: standalone)').matches;

/// iPhone ou iPad (les iPad récents se présentent comme des Mac tactiles).
bool isAppleDevice() {
  final String ua = web.window.navigator.userAgent;
  return ua.contains('iPhone') || ua.contains('iPad') || (ua.contains('Macintosh') && web.window.navigator.maxTouchPoints > 1);
}

/// Affiche une erreur de démarrage par-dessus la page (sinon : page blanche).
void showStartupError(String message) {
  final web.HTMLElement pre = web.document.createElement('pre') as web.HTMLElement;
  pre.textContent = 'Cocon n\'a pas pu démarrer :\n\n$message';
  pre.style.cssText = 'position:fixed;inset:0;z-index:9999;margin:0;padding:24px;background:#fff;color:#900;'
      'white-space:pre-wrap;font:14px sans-serif;overflow:auto';
  web.document.body?.append(pre);
}
