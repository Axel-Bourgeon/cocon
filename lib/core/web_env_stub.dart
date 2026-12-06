/// Appli installée sur l'écran d'accueil (version web) : toujours vrai hors web.
bool isInstalledWebApp() => true;

/// iPhone ou iPad (version web).
bool isAppleDevice() => false;

/// Affiche une erreur de démarrage à la place de l'appli (version web).
void showStartupError(String message) {}
