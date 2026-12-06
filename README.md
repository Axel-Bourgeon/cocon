# Cocon

Appli pour un couple : petits jeux solo et à deux, outils, et un espace partagé (messages, notes, agenda de bébé, valise maternité, contractions, mot du jour, mots en croix…). Les prénoms, dates et modules se configurent au premier lancement.

Chaque couple utilise **son propre projet Firebase** (gratuit) : voir le **[guide d'installation](GUIDE.md)**.

- **Android** : https://github.com/Axel-Bourgeon/cocon/releases/latest/download/cocon.apk
- **iPhone / navigateur** : https://axel-bourgeon.github.io/cocon/ (à ajouter à l'écran d'accueil)

## Technique

- Flutter (Dart), Material 3. Pas de Flutter en local : chaque push sur `main` compile l'APK (release `build-N`) et publie la version web sur GitHub Pages (`.github/workflows/build.yml`).
- Les dossiers `android/` et `web/` sont générés en CI (`flutter create`) puis adaptés par `scripts/patch_android.py` et `scripts/patch_web.py`. Icônes : `scripts/icon/make_icons.py`.
- Firebase : configuration lue au premier lancement depuis `google-services.json` (`lib/couple/firebase_setup.dart`), puis transmise à l'autre téléphone par une invitation (QR code / lien `https://axel-bourgeon.github.io/cocon/#COCON1:…`). Connexion anonyme, données dans `/couples/{code}`, règles dans `firebase/firestore.rules`. Offre Spark : pas de Cloud Functions, donc notifications par écoute directe + tâche Android toutes les ~15 min ; aucune notification dans la version web.
- Identifiant Android : `com.axelbourgeon.cocon` (ne plus changer). Signature : secrets `RELEASE_KEYSTORE_B64` / `RELEASE_KEYSTORE_PASSWORD`, empreinte contrôlée en CI (`scripts/signing_sha256.txt`).
- Listes de mots du « Mot du jour » : dérivées de Lexique 3.83 (CC BY-SA 4.0), voir `assets/words/SOURCE.md`.
