# Plan de travail : nouvelle apparence de MarkEdit

Statut : **réalisé** sur la branche `apparence`, en attente du test d'ensemble. Rien n'est envoyé sur GitHub.

Compiler la version à utiliser (après `yarn build` dans `CoreEditor`) :
`xcodebuild build -project MarkEdit.xcodeproj -scheme MarkEditMac -configuration Release -destination 'platform=macOS' -derivedDataPath build/dd`

La configuration Debug s'arrête au lancement avec la signature locale (écriture refusée dans le conteneur partagé) : utiliser la configuration Release.

À contrôler lors du test : apparition des barres au survol, rendu de la transparence selon le fond, plein écran, onglets et fusion de fenêtres, thème sombre, « Réduire la transparence », Coup d'œil, gros document.

## 1. Objectif

Donner à MarkEdit l'expérience visuelle de Plain Text Editor, pour un usage personnel, sans retirer de fonctions Markdown. Les changements restent isolés pour pouvoir continuer à récupérer les nouveautés du projet d'origine.

## 2. Décisions validées

| Sujet | Décision |
|---|---|
| Destination | Usage personnel, compilation locale |
| Périmètre | Apparence seule |
| Barre de titre | Masquée, visible au survol du haut (boutons, titre, barre d'outils) |
| Onglets | Se masquent et réapparaissent avec la barre de titre |
| Pied de page | Barre discrète visible au survol du bas : mots, caractères, ligne/colonne |
| Plein écran | Même comportement de survol, fond opaque |
| Transparence | Fenêtre floutée, interrupteur et deux curseurs de 0 à 100 % (transparence, flou) ; opaque en plein écran ou avec « Réduire la transparence » |
| Marges | Longueur de ligne maximale centrée (aucune, 56, 64, 72, 80 ; 64 par défaut) et marge minimale réglable |
| Texte | Thème sobre clair et sombre : texte uni, titres en gras sans grossissement, symboles et liens estompés, aucun fond coloré. Thèmes existants conservés |
| Police | Système à chasse fixe, taille 15, modifiable |
| Réglages | Section « Apparence », effet immédiat, nouvelle apparence activée par défaut |
| Langue | Interface entièrement traduite en français |
| Mises à jour | Système intégré désactivé ; synchronisation avec le projet d'origine à la demande |
| Identité | Nom et icône MarkEdit, identifiant propre à cette version |
| Déroulement | Un seul bloc, puis un test d'ensemble |
| Git | Branche dédiée, envoyée vers le fork après validation du test |

## 3. Valeurs proposées par défaut (à confirmer)

- Numéros de ligne et surlignage de la ligne active **désactivés** (réglages existants, activables).
- Pastille ligne/colonne actuelle remplacée par le pied de page ; un clic sur la position ouvre toujours « Aller à la ligne ».
- Compteur de caractères espaces comprises. Avec une sélection, les compteurs portent sur la sélection.
- Apparition et disparition des barres en fondu, avec un court délai avant disparition. Elles restent visibles tant qu'un de leurs menus ou panneaux est ouvert.
- La page garde sa mise en place quand les barres apparaissent : elles se superposent au texte sans le déplacer.
- Aperçu Coup d'œil (Quick Look) inchangé.

## 4. Travaux

Tous les chemins sont relatifs à la racine du dépôt.

### 4.1 Préparation
- Créer la branche `apparence`.
- Prérequis : Xcode 27.2 (présent), Node 22.12 ou plus et Yarn 4.18.1. L'installation des dépendances télécharge des paquets.
- Compiler l'original comme point de référence :
  `cd CoreEditor && corepack enable && yarn install && yarn build && yarn test`, puis `xcodebuild build -project MarkEdit.xcodeproj -scheme MarkEditMac -destination 'platform=macOS'`.
- Identifiant : celui de `Build.xcconfig` (`app.cyan.markedit-dev`), ajustable via `Local.xcconfig`.

### 4.2 Mises à jour
- Désactiver par défaut la vérification (`MarkEditMac/Sources/Updater/AppUpdater.swift`, réglage `updater.completely-disabled` dans `AppPreferences.swift`) et masquer les commandes associées.

### 4.3 Réglages
- Nouvelles préférences dans `MarkEditMac/Sources/Main/AppPreferences.swift`.
- Nouvel onglet « Apparence » (`Sources/Settings/SettingTabs.swift` et nouvelle vue SwiftUI).
- Transmission à l'éditeur web : `CoreEditor/src/config.ts`, `bridge/web/config.ts`, `modules/config/index.ts`, puis régénération du pont Swift par `yarn build`.

### 4.4 Marges, police et thème (éditeur web)
- Largeur maximale centrée et marge minimale (`CoreEditor/src/styling/builder.ts`, `styling/config.ts`) ; vérifier la gouttière, le surlignage de ligne, le mode machine à écrire.
- Thèmes sobres clair et sombre dans `CoreEditor/src/styling/themes/`.
- Valeurs par défaut de police et de taille.

### 4.5 Fond translucide et flouté
- Fenêtre non opaque avec effet de flou sur l'arrière-plan ; fonds de l'éditeur et de la gouttière transparents (`EditorViewController+UI.swift`, `SharedUI/MaterialView.swift`, `CoreEditor` pour les couleurs).
- Curseur d'intensité, retour au fond opaque en plein écran et avec « Réduire la transparence ».

### 4.6 Barre de titre et onglets
- Détection du survol et fondu de la zone de titre, de la barre d'outils et des onglets (`Sources/Editor/EditorWindow.swift`, `EditorViewController+UI.swift`).
- Texte sous la zone masquée : revoir les marges de sécurité hautes.

### 4.7 Pied de page
- Remplacer `Sources/Editor/Views/EditorStatusView.swift` par une barre au survol.
- Alimenter les compteurs à partir du module de statistiques existant, sans ralentir la frappe.

### 4.8 Traduction française
- Ajouter le français aux catalogues (`Localizable.xcstrings`, `Main.xcstrings`, `AppShortcuts.xcstrings`, Quick Look) : plus de 490 clés, pluriels compris.
- Déclarer la langue dans le projet Xcode et repérer les textes non localisables (par exemple « Ln, Col »).

## 5. Vérification avant votre test

- Tests web (`yarn test`) et tests Xcode.
- Contrôle visuel en clair et en sombre, sur fond d'écran contrasté.
- Fenêtre étroite et large, plein écran, plusieurs onglets, fusion de fenêtres.
- Survol des deux barres, menus de la barre d'outils, panneau Rechercher, « Aller à la ligne ».
- « Réduire la transparence », gros document, interface en français sans texte tronqué.
- Désactivation de chaque option : retour à une apparence proche de l'original.

Ensuite : votre test d'ensemble, corrections, puis envoi de la branche vers votre fork.

## 6. Risques

| Risque | Parade |
|---|---|
| Rendre la barre de titre transparente casse « Fusionner toutes les fenêtres » (commentaire dans `EditorWindow.swift`) | Agir sur l'opacité de la zone, tester la fusion |
| MarkEdit manipule des vues internes de macOS, fragiles d'une version à l'autre | Isoler le code et prévoir un repli vers la barre visible |
| Transparence du corps de fenêtre : faisabilité déduite de la lecture du code, non essayée | La prototyper en premier, vous signaler tout écart de rendu |
| Conflits lors des synchronisations avec le projet d'origine | Placer le nouveau code dans des fichiers séparés |
| Gros bloc : défauts découverts tardivement | Compiler et contrôler après chaque chantier, même si votre test est unique |
| Rendu de référence non observé (fenêtre vide, capture non reçue) | Fournir une capture avant le réglage final des couleurs et marges |
