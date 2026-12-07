<p align="center">
  <img src="docs/screenshots/icon.png" width="128" alt="Hidwint-Symbol">
</p>

<h1 align="center">Hidwint</h1>

<p align="center">
  <b>Eine kleine macOS-Menüleisten-App, die Text, der im falschen Tastaturlayout getippt wurde, automatisch korrigiert.</b><br>
  Jede Sprache mit Tastaturlayout · Vorlagen für 14 Sprachen · eigene Regeln
</p>

<p align="center">
  <a href="README.md">English</a> · <a href="README.es.md">Español</a> · <b>Deutsch</b> ·
  <a href="README.fr.md">Français</a> · <a href="README.ru.md">Русский</a> · <a href="README.be.md">Беларуская</a>
</p>

---

Du tippst los, schaust auf – und auf dem Bildschirm steht `ghbdtn` statt `привет`.
Hidwint merkt, dass das Wort im aktuellen Layout keinen Sinn ergibt, tippt es im richtigen Layout
neu und schaltet die Tastatur um, damit der Rest des Satzes stimmt.

Der Name kommt von *hid* + *винт* (russisch/belarussisch für „Propeller“): ein kleines Windrad in der
Menüleiste, das sich jedes Mal dreht, wenn es deine Tastatur umschaltet.

## Bildschirmfotos

<p align="center">
  <img src="docs/screenshots/panel-dark.png" width="320" alt="Menüleisten-Panel, dunkel">
  &nbsp;&nbsp;
  <img src="docs/screenshots/panel-light.png" width="320" alt="Menüleisten-Panel, hell">
</p>

<p align="center">
  <img src="docs/screenshots/languages-dark.png" width="640" alt="Einstellungsfenster">
</p>

<p align="center">
  <img src="docs/screenshots/statistics-dark.png" width="640" alt="Korrekturstatistik nach Richtung">
</p>

## Funktionen

| | |
|---|---|
| **Automatikmodus** | Nach einem Leerzeichen wird ein im falschen Layout getipptes Wort neu geschrieben und das Layout umgeschaltet. `ghbdtn␣` → `привет␣`, `руддщ␣` → `hello␣`, `u'nf␣` → `гэта␣`. |
| **Kurze Wörter davor** | Ein, zwei Buchstaben reichen nicht zur Entscheidung — das folgende Wort schon. Wird `yfxfk` zu `начал` korrigiert, werden die kurzen Wörter direkt davor mitkorrigiert, wenn sie nur in seiner Sprache Sinn ergeben: `z ,s yfxfk` → `я бы начал`. Ein echtes Wort des vorherigen Textes (polnisches `z` in einem polnischen Satz) bleibt. |
| **Wechsel mitten im Wort** | Optional: nicht auf das Leerzeichen warten. Sobald die ersten Buchstaben sicher im falschen Layout sind, werden sie korrigiert und das Layout gewechselt — der Rest eines langen Wortes kommt gleich richtig: `ghbd` → `прив`, dann `етствую`. Gemessen mit den Wörterbüchern dieses Macs: keine Fehlwechsel bei normalen Wörtern, nach etwa 4 Tasten. |
| **Doppel-Shift** | Zweimal Shift wandelt das letzte Wort oder den markierten Text um. Direkt nach einer automatischen Korrektur **macht** Doppel-Shift sie **rückgängig** und merkt sich das Wort als Ausnahme. |
| **Jede Sprache** | Die Sprachen kommen aus den aktiven Eingabequellen deines Macs. Füge *German* in den Systemeinstellungen hinzu – und Hidwint kann Deutsch. Vorlagen für 14 Sprachen, eigene Regeln und eigene Sprachen im Tab *Languages*. |
| **Nahe Sprachen** | Unterscheidet nicht nur Latein und Kyrillisch, sondern auch **Belarussisch und Russisch**, **Polnisch und Englisch** – anhand von Rechtschreibung, Buchstaben und Sprachmarkern. |
| **Belarussische Marker** | `ў`, `і`, `дз`, `дж`, `шч`, `аў`… und eine Liste typischer Wörter. macOS hat keine belarussische Rechtschreibprüfung, deshalb übernehmen das die Marker. |
| **Layout pro App** | Terminal immer in ABC, der Messenger immer auf Belarussisch – das Layout wird gesetzt, sobald die App in den Vordergrund kommt. |
| **Nie in …** | In Terminals, IDEs und Passwortmanagern ist die Autokorrektur standardmäßig aus; ein Schalter fügt die aktuelle App hinzu. |
| **Ausnahmen** | Wörter, die nie korrigiert werden sollen. Das Rückgängigmachen einer Korrektur fügt das Wort automatisch hinzu. Oder ein Wort in einer beliebigen App markieren → Rechtsklick → **Dienste → Add to Hidwint Exceptions**. |
| **Statistik** | Einstellungen → Statistics zeigt, in welche Richtung Text korrigiert wurde: `EN → RU 50%`, `EN → BY 20%`, `BY → PL 10%`. Rückgängig gemachte Korrekturen zählen nicht; gespeichert werden nur Zähler, nie der getippte Text. |
| **Sicher** | Ignoriert Passwortfelder (Secure Input), URLs, Ziffern, Abkürzungen und Bezeichner mit gemischter Schreibung. Die Zwischenablage wird nach dem Umwandeln einer Auswahl wiederhergestellt. |
| **Unauffällig** | Kein Dock-Symbol, kein Netzwerk, keine Analyse. Startet auf Wunsch bei der Anmeldung. |

## Wie entschieden wird

Jedes fertige Wort wird zurück in die gedrückten **Tasten** übersetzt und in jedem installierten
Layout neu gelesen – so entsteht ein Kandidat pro Sprache:

```
Tasten: g h b d t n
  ABC          → "ghbdtn"   (en)
  Polish Pro   → "ghbdtn"   (pl)
  RussianWin   → "привет"   (ru)
  Belarusian   → "прівет"   (be)
```

Unabhängige Regeln bewerten jeden Kandidaten: die Rechtschreibprüfung des Systems, Sprachmarker,
Buchstaben, die es in der Sprache nicht gibt, Wörter ohne Vokale, sehr häufige kurze Wörter und die
Sprache der vorherigen Wörter. Der beste Kandidat gewinnt nur, wenn er das Getippte deutlich
übertrifft; danach kann eine Kette von Prüfungen (Passwortfeld? URL? ausgeschlossene App? Ausnahme?)
ein Veto einlegen.
Details: **[docs/ARCHITECTURE.md](docs/ARCHITECTURE.md)** (auf Englisch).

## Herunterladen

Lade `Hidwint-x.y.z.zip` unter **[Releases](https://github.com/alexhryharenka/hidwint/releases/latest)** herunter, entpacke es und ziehe
`Hidwint.app` in den Programme-Ordner. Jede Version nennt ihre Änderungen und die SHA-256 des Zips ([CHANGELOG](CHANGELOG.md)).

Die App ist noch nicht von Apple notarisiert, daher blockiert macOS den ersten Start: *Systemeinstellungen →
Datenschutz & Sicherheit* öffnen und **Trotzdem öffnen** klicken. Danach Bedienungshilfen erlauben (siehe *Erster Start*).

### Oder Claude installieren lassen

Schick den Link zum Repository an [Claude Code](https://claude.com/claude-code):

> Installiere Hidwint: https://github.com/alexhryharenka/hidwint

Claude prüft deinen Mac, lädt die Version herunter oder baut aus dem Quellcode und führt dich durch die
Berechtigung — nach [`install-hidwint`](.claude/skills/install-hidwint/SKILL.md).

## Voraussetzungen

- macOS 14 Sonoma oder neuer, Apple Silicon
- Swift 6 (die Command Line Tools genügen – **kein Xcode-Projekt**)
- Die benutzten Layouts, hinzugefügt unter *Systemeinstellungen → Tastatur → Eingabequellen*

## Bauen und starten

```bash
scripts/build.sh            # Tests + build/Hidwint.app
scripts/install.sh          # bauen, nach /Applications kopieren, starten
```

```bash
scripts/build.sh test       # nur Tests
scripts/preview-ui.sh       # UI-Bildschirmfotos nach build/previews
scripts/make-icon.sh        # Symbol aus dem Code neu erzeugen
scripts/calibrate-midword.sh  # Genauigkeit des Wechsels mitten im Wort mit echten Wörterbüchern
swift format lint --recursive Sources Tests
```

### Erster Start

Hidwint braucht **Bedienungshilfen**-Zugriff, um Tastendrücke zu sehen und Wörter neu zu tippen:
*Systemeinstellungen → Datenschutz & Sicherheit → Bedienungshilfen → Hidwint*. Ein Neustart ist nicht
nötig – die App erkennt die Berechtigung in wenigen Sekunden.

Wird Hidwint aus dem Finder oder über Spotlight geöffnet, erscheint das Einstellungsfenster – praktisch,
wenn die Kamera-Notch das Symbol in einer vollen Menüleiste verdeckt.

## Datenschutz

- Tastendrücke werden über einen **reinen Lese**-Event-Tap gelesen: Hidwint verzögert nie deine Eingabe.
- Im Speicher liegt nur das aktuelle Wort; es wird beim nächsten Wort, App-Wechsel oder Klick verworfen.
- Getippter Text wird **nie protokolliert oder gespeichert**. Gespeichert werden nur deine Ausnahmen.
- Nichts verlässt deinen Mac: Es gibt keinen Netzwerkcode.

## Projektstruktur

```
Sources/
  HidwintCore/       reines Swift (nur Foundation): Domäne, Erkennung, Korrektur, Use Cases
  HidwintPlatform/   macOS-Adapter: Event Tap, Eingabequellen, Rechtschreibung, Zwischenablage, Einstellungen
  HidwintUI/         SwiftUI-Views und View Models, Windrad-Logo
  Hidwint/           Einstiegspunkt und Composition Root
Tests/HidwintCoreTests/   Unit-Tests des Kerns
Resources/           Info.plist, Symbol
scripts/             Build, Installation, Symbol, Bildschirmfotos
docs/                Architektur, Bildschirmfotos
```

## Roadmap

- [x] Beliebige Sprachen: macOS-Eingabequellen, Vorlagen und eigene Sprachen mit eigenen Regeln
- [x] Wechsel mitten im Wort, ohne auf das Leerzeichen zu warten
- [x] Kurze Wörter vor einem korrigierten Wort mitkorrigieren (`z ,s` → `я бы`)
- [x] Marker-Editor in den Einstellungen
- [x] Polnische Buchstaben über ⌥ in Polish Pro
- [ ] Buchstaben über Tottasten (`´` + `a` → `á`)
- [ ] Korrektur auch bei Return / Tab, nicht nur bei Leerzeichen
- [ ] Phrasen-Marker („як справы“, „dzień dobry“)
- [ ] `Package.swift` für SwiftPM

## Lizenz

[MIT](LICENSE)
