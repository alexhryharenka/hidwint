<p align="center">
  <img src="docs/screenshots/icon.png" width="128" alt="Icône de Hidwint">
</p>

<h1 align="center">Hidwint</h1>

<p align="center">
  <b>Une petite app de la barre des menus macOS qui corrige automatiquement le texte tapé avec la mauvaise disposition de clavier.</b><br>
  Toute langue avec une disposition de clavier · préréglages pour 14 langues · vos propres règles
</p>

<p align="center">
  <a href="README.md">English</a> · <a href="README.es.md">Español</a> · <a href="README.de.md">Deutsch</a> ·
  <b>Français</b> · <a href="README.ru.md">Русский</a> · <a href="README.be.md">Беларуская</a>
</p>

---

Vous commencez à taper, vous levez les yeux… et l'écran affiche `ghbdtn` au lieu de `привет`.
Hidwint remarque que le mot n'a aucun sens dans la disposition actuelle, le retape dans la bonne
et change le clavier pour vous, afin que la suite de la phrase s'écrive correctement.

Le nom vient de *hid* + *винт* (« hélice » en russe et en biélorusse) : un petit moulinet dans la barre
des menus qui tourne à chaque fois qu'il change votre clavier.

## Captures d'écran

<p align="center">
  <img src="docs/screenshots/panel-dark.png" width="320" alt="Panneau, mode sombre">
  &nbsp;&nbsp;
  <img src="docs/screenshots/panel-light.png" width="320" alt="Panneau, mode clair">
</p>

<p align="center">
  <img src="docs/screenshots/languages-dark.png" width="640" alt="Fenêtre des réglages">
</p>

<p align="center">
  <img src="docs/screenshots/statistics-dark.png" width="640" alt="Statistiques des corrections par sens">
</p>

## Fonctionnalités

| | |
|---|---|
| **Mode automatique** | Après une espace, un mot tapé dans la mauvaise disposition est retapé et la disposition est changée. `ghbdtn␣` → `привет␣`, `руддщ␣` → `hello␣`, `u'nf␣` → `гэта␣`. |
| **Mots courts avant** | Une ou deux lettres ne suffisent pas pour décider, le mot suivant si. Quand `yfxfk` est corrigé en `начал`, les mots courts juste avant sont corrigés aussi s'ils n'ont de sens que dans sa langue : `z ,s yfxfk` → `я бы начал`. Un vrai mot du texte précédent (le `z` polonais dans une phrase polonaise) reste. |
| **Changement en cours de mot** | En option : sans attendre l'espace. Dès que les premières lettres sont à coup sûr dans la mauvaise disposition, elles sont corrigées et la disposition change, et la suite d'un long mot s'écrit correctement : `ghbd` → `прив`, puis `етствую`. Mesuré avec les dictionnaires de ce Mac : aucun faux changement sur des mots courants, vers la 4ᵉ touche. |
| **Double Maj** | Appuyez deux fois sur Maj pour convertir le dernier mot ou le texte sélectionné. Juste après une correction automatique, le double Maj l'**annule** et retient le mot comme exception. |
| **Toute langue** | Les langues viennent des méthodes de saisie activées sur votre Mac. Ajoutez *French* dans les Réglages Système et Hidwint connaît le français. Préréglages pour 14 langues, règles et langues personnalisées dans l'onglet *Languages*. |
| **Langues proches** | Distingue non seulement le latin et le cyrillique, mais aussi **le biélorusse du russe** et **le polonais de l'anglais**, grâce à l'orthographe, aux lettres et aux marqueurs de langue. |
| **Marqueurs du biélorusse** | `ў`, `і`, `дз`, `дж`, `шч`, `аў`… et une liste de mots typiques. macOS n'a pas de correcteur biélorusse : les marqueurs font le travail. |
| **Disposition par app** | Terminal toujours en ABC, la messagerie toujours en biélorusse : la disposition est appliquée quand l'app passe au premier plan. |
| **Jamais dans…** | La correction automatique est désactivée par défaut dans les terminaux, les IDE et les gestionnaires de mots de passe ; un interrupteur ajoute l'app active. |
| **Exceptions** | Les mots à ne jamais corriger. Annuler une correction ajoute le mot automatiquement. Ou sélectionnez un mot dans n'importe quelle app → clic droit → **Services → Add to Hidwint Exceptions**. |
| **Statistiques** | Réglages → Statistics montre dans quel sens le texte a été corrigé : `EN → RU 50%`, `EN → BY 20%`, `BY → PL 10%`. Les corrections annulées ne comptent pas ; seuls des compteurs sont stockés, jamais ce que vous tapez. |
| **Sûr** | Ignore les champs de mot de passe (Secure Input), les URL, les chiffres, les sigles et les identifiants à casse mixte. Le presse-papiers est restauré après la conversion d'une sélection. |
| **Discret** | Pas d'icône dans le Dock, pas de réseau, pas de statistiques. Démarre à l'ouverture de session si vous le souhaitez. |

## Comment il décide

Chaque mot terminé est reconverti en **touches** pressées, puis relu dans chaque disposition
installée, ce qui donne un candidat par langue :

```
touches : g h b d t n
  ABC          → "ghbdtn"   (en)
  Polish Pro   → "ghbdtn"   (pl)
  RussianWin   → "привет"   (ru)
  Belarusian   → "прівет"   (be)
```

Des règles indépendantes notent chaque candidat : le correcteur orthographique du système, les
marqueurs de langue, les lettres absentes de la langue, les mots sans voyelle, les mots courts très
fréquents et la langue des mots précédents. Le meilleur candidat ne l'emporte que s'il dépasse
nettement ce qui a été tapé ; ensuite, une chaîne de vérifications (champ de mot de passe ? URL ?
app exclue ? exception ?) peut opposer son veto.
Détails : **[docs/ARCHITECTURE.md](docs/ARCHITECTURE.md)** (en anglais).

## Télécharger

Récupérez `Hidwint-x.y.z.zip` dans **[Releases](https://github.com/alexhryharenka/hidwint/releases/latest)**, décompressez-le et placez `Hidwint.app`
dans Applications. Chaque version indique ses changements et le SHA-256 du zip ([CHANGELOG](CHANGELOG.md)).

L'app n'est pas encore notarisée par Apple, macOS bloque donc le premier lancement : ouvrez *Réglages Système →
Confidentialité et sécurité* et cliquez sur **Ouvrir quand même**. Accordez ensuite l'accès Accessibilité (voir *Premier lancement*).

### Ou laissez Claude l'installer

Envoyez le lien du dépôt à [Claude Code](https://claude.com/claude-code) :

> Installe Hidwint : https://github.com/alexhryharenka/hidwint

Il vérifie votre Mac, télécharge la version ou compile depuis les sources et vous guide pour l'autorisation,
en suivant [`install-hidwint`](.claude/skills/install-hidwint/SKILL.md).

## Prérequis

- macOS 14 Sonoma ou plus récent, Apple silicon
- Swift 6 (les Command Line Tools suffisent, **pas de projet Xcode**)
- Les dispositions utilisées, ajoutées dans *Réglages Système → Clavier → Méthodes de saisie*

## Compiler et lancer

```bash
scripts/build.sh            # tests + build/Hidwint.app
scripts/install.sh          # compile, copie dans /Applications et lance l'app
```

```bash
scripts/build.sh test       # tests uniquement
scripts/preview-ui.sh       # captures de l'interface dans build/previews
scripts/make-icon.sh        # régénère l'icône à partir du code
scripts/calibrate-midword.sh  # précision du changement en cours de mot sur de vrais dictionnaires
swift format lint --recursive Sources Tests
```

### Premier lancement

Hidwint a besoin de l'accès **Accessibilité** pour voir les frappes et retaper les mots :
*Réglages Système → Confidentialité et sécurité → Accessibilité → Hidwint*. Inutile de redémarrer :
l'app détecte l'autorisation en quelques secondes.

Ouvrir Hidwint depuis le Finder ou Spotlight affiche la fenêtre des réglages, pratique quand
l'encoche de l'écran masque l'icône dans une barre des menus chargée.

## Confidentialité

- Les frappes sont lues par un event tap en **lecture seule** : Hidwint ne retarde jamais votre saisie.
- Seul le mot en cours est gardé en mémoire ; il est effacé au mot suivant, au changement d'app ou au clic.
- Le texte tapé n'est **jamais journalisé ni enregistré**. Seules vos exceptions sont stockées.
- Rien ne quitte votre Mac : il n'y a aucun code réseau.

## Structure du projet

```
Sources/
  HidwintCore/       Swift pur (Foundation seulement) : domaine, détection, correction, cas d'usage
  HidwintPlatform/   adaptateurs macOS : event tap, méthodes de saisie, orthographe, presse-papiers, réglages
  HidwintUI/         vues SwiftUI et view models, logo du moulinet
  Hidwint/           point d'entrée et composition root
Tests/HidwintCoreTests/   tests unitaires du cœur
Resources/           Info.plist, icône
scripts/             compilation, installation, icône, captures
docs/                architecture, captures
```

## Feuille de route

- [x] N'importe quelle langue : méthodes de saisie de macOS, préréglages et langues personnalisées
- [x] Changement en cours de mot, sans attendre l'espace
- [x] Corriger les mots courts avant un mot corrigé (`z ,s` → `я бы`)
- [x] Éditeur de marqueurs dans les réglages
- [x] Lettres polonaises avec ⌥ dans Polish Pro
- [ ] Lettres avec touches mortes (`´` + `a` → `á`)
- [ ] Corriger aussi avec Retour / Tab, pas seulement avec l'espace
- [ ] Marqueurs de phrases (« як справы », « dzień dobry »)
- [ ] `Package.swift` pour SwiftPM

## Licence

[MIT](LICENSE)
