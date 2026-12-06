# Cocon — guide d'installation

Cocon est une appli pour deux : petits jeux, outils et un espace partagé (messages, notes, agenda de bébé, mot du jour, mots en croix…).

Vos données partagées sont rangées dans **votre propre projet Firebase**, sur votre compte Google : personne d'autre n'y a accès. Firebase est gratuit pour cet usage (offre « Spark », aucune carte bancaire demandée).

**Qui fait quoi ?**
- **Une seule personne** crée le projet Firebase (étapes 1 à 5, environ 15 minutes, plus simple sur un ordinateur).
- Chacun installe l'appli (étape 6).
- Celle ou celui qui a créé le projet relie les téléphones (étape 7) ; l'autre n'a qu'à scanner un QR code.

---

## 1. Créer le projet Firebase

1. Va sur **https://console.firebase.google.com** et connecte-toi avec ton compte Google.
2. Clique sur **« Créer un projet »** (parfois « Commencer par configurer un projet Firebase »).
3. Donne-lui un nom, par exemple `Cocon`, accepte les conditions et clique sur **Continuer**.
4. Si on te propose **Gemini** ou **Google Analytics** : refuse ou désactive, ils ne servent pas.
5. Clique sur **Créer le projet**, attends quelques secondes, puis **Continuer**.

## 2. Activer la connexion « Anonyme »

Cocon ne demande ni e-mail ni mot de passe : chaque téléphone se connecte de façon anonyme.

1. Dans le menu de gauche, ouvre **Créer** (ou *Build*) → **Authentication**, puis clique sur **Commencer**.
2. Dans l'onglet **Méthode de connexion**, choisis **Anonyme**.
3. Active l'interrupteur et clique sur **Enregistrer**.
4. Vérifie : la ligne **Anonyme** doit apparaître comme **Activé**. Sans ça, l'appli affiche une erreur à l'étape 7.

## 3. Créer la base de données Firestore

1. Dans le menu de gauche : **Créer** → **Firestore Database**, puis **Créer une base de données**.
2. Si on te demande une édition, choisis **Standard**. Laisse l'identifiant `(default)`.
3. Emplacement : choisis **Europe**, par exemple `eur3 (europe)` ou `europe-west9 (Paris)`. *Ce choix est définitif.*
4. Choisis **Démarrer en mode production**, puis **Créer**.

## 4. Coller les règles de sécurité

Ces règles font que seuls vos deux téléphones peuvent lire et écrire vos données.

1. Dans Firestore Database, ouvre l'onglet **Règles**.
2. **Efface tout** le texte présent et colle à la place le texte ci-dessous (bouton « copier » en haut à droite du cadre) :

```
rules_version = '2';

// Espace du couple : /couples/{code}, avec ses sous-collections (alertes,
// agenda bébé, notes). Le code (10 caractères aléatoires) n'est connu que des
// deux téléphones ; la liste des espaces n'est jamais lisible.
service cloud.firestore {
  match /databases/{database}/documents {
    function signedIn() {
      return request.auth != null;
    }

    function isMember(code) {
      return signedIn()
        && request.auth.uid in get(/databases/$(database)/documents/couples/$(code)).data.members;
    }

    match /couples/{code} {
      allow get: if signedIn() && request.auth.uid in resource.data.members;
      allow list: if false;

      // Création : on en est le seul membre.
      allow create: if signedIn()
        && request.resource.data.members == [request.auth.uid]
        && code.size() == 10;

      // Un membre peut tout modifier ; quelqu'un qui connaît le code peut
      // seulement s'ajouter à la liste des membres (rejoindre l'espace).
      allow update: if signedIn() && (
        request.auth.uid in resource.data.members
        || (
          request.resource.data.diff(resource.data).affectedKeys().hasOnly(['members'])
          && request.resource.data.members.hasAll(resource.data.members)
          && request.resource.data.members.size() == resource.data.members.size() + 1
          && request.auth.uid in request.resource.data.members
          && resource.data.members.size() < 6
        )
      );
      allow delete: if false;

      match /{document=**} {
        allow read, write: if isMember(code);
      }
    }
  }
}
```

3. Clique sur **Publier**.

## 5. Déclarer l'appli et télécharger le fichier de configuration

Même si l'un de vous a un iPhone, c'est bien une appli **Android** qu'il faut déclarer ici : la version iPhone utilise la même configuration.

1. En haut à gauche, clique sur la **roue dentée** → **Paramètres du projet**.
2. En bas de l'onglet **Général**, section **Vos applications**, clique sur l'icône **Android**.
3. **Nom du package Android** : `com.axelbourgeon.cocon` (exactement). Surnom : `Cocon`. Laisse le champ SHA-1 vide.
4. Clique sur **Enregistrer l'application**.
5. Clique sur **Télécharger google-services.json**. Garde ce fichier : c'est lui qu'on donnera à l'appli.
6. Les étapes suivantes proposées par Firebase (SDK, Gradle…) ne servent pas : clique sur **Suivant** jusqu'à **Accéder à la console**.

> Le fichier est sur un ordinateur ? Envoie-le par mail à toi-même pour l'ouvrir sur le téléphone, ou ouvre-le avec le Bloc-notes, copie tout son texte et colle-le dans l'appli (« ou coller le contenu du fichier »).

## 6. Installer Cocon sur chaque téléphone

**Android**
1. Sur le téléphone, ouvre ce lien : **https://github.com/Axel-Bourgeon/cocon/releases/latest/download/cocon.apk**
2. Ouvre le fichier téléchargé. Android demande d'autoriser l'installation depuis le navigateur (« sources inconnues ») : accepte, puis **Installer**.
3. Pour mettre à jour plus tard : rouvre le même lien et réinstalle par-dessus (rien n'est perdu).

**iPhone** (version web)
1. Ouvre **https://axel-bourgeon.github.io/cocon/** dans **Safari**.
2. Touche le bouton **Partager** (carré avec une flèche vers le haut), puis **Sur l'écran d'accueil** → **Ajouter**.
3. Ouvre ensuite Cocon **depuis son icône** sur l'écran d'accueil (pas depuis Safari).
4. Les mises à jour sont automatiques.

> Sur iPhone, Cocon ne peut pas envoyer de notification quand il est fermé : les nouveaux messages et les « à toi de jouer » apparaissent (tuiles qui clignotent) à l'ouverture. La photo « au hasard » des jeux et le jeu Devine-tête ne sont pas disponibles.

## 7. Relier vos deux téléphones

**Sur le téléphone de la personne qui a créé le projet Firebase :**
1. Ouvre Cocon → **Je commence**.
2. Indique vos prénoms, puis (facultatif) la date de début de votre histoire et la situation côté bébé.
3. Choisis les modules à afficher (modifiable ensuite dans les Réglages).
4. Touche **Importer google-services.json** et choisis le fichier téléchargé à l'étape 5.
5. Un **QR code** s'affiche.

**Sur l'autre téléphone :**
- **Android** : ouvre Cocon → **J'ai reçu une invitation** → **Scanner le QR code**.
- **iPhone** : vise le QR code avec l'**appareil photo** et touche le lien proposé. Safari ouvre Cocon : suis les indications (ajout à l'écran d'accueil, copie de l'invitation), puis dans Cocon ouvert depuis l'écran d'accueil choisis **J'ai reçu une invitation** et colle-la.

Pas possible de scanner ? Touche **Copier l'invitation** sous le QR code et envoie-la par message : l'autre la colle dans le champ « Invitation ».

Le QR code reste disponible dans **Réglages → Notre espace** (pour un téléphone changé ou réinstallé).

---

## En cas de problème

| Message de l'appli | Que faire |
|---|---|
| L'authentification Firebase n'est pas activée, ou « Connexion à Firebase impossible (unknown) » | Refaire l'étape 2 : sans le clic sur **Commencer** puis l'activation d'**Anonyme**, rien ne marche. |
| La base Firestore n'existe pas encore | Refaire l'étape 3. |
| Firebase refuse l'accès | Les règles ne sont pas publiées : refaire l'étape 4. |
| Ce n'est pas un fichier google-services.json | Le fichier choisi n'est pas le bon : refaire l'étape 5. |
| Firebase ne répond pas | Vérifier la connexion internet, puis réessayer. |

**Bon à savoir**
- Les prénoms, la date « ensemble depuis » et les infos bébé sont partagés : les modifier sur un téléphone les modifie sur l'autre.
- Les modules affichés sont propres à chaque téléphone.
- L'offre gratuite de Firebase (50 000 lectures et 20 000 écritures par jour) suffit largement pour deux personnes.
